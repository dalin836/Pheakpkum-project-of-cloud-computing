# Event Driven Lambda Plan — Matching Words

## Our app and the problem

Matching Words is a Flutter Khmer vocabulary game with a FastAPI backend. The API provides levels and words; the Flutter game tracks a player's score, matched words, remaining time, completion state, stars, and XP. The client already has a `submitResult` call intended for `POST /game/results`, but the backend route and persistent result storage are not implemented yet.

We want completed game sessions to be saved reliably so that a player can return to their progress and later compare scores on a leaderboard. This is a good first event-driven feature because it starts from a clear user action, creates a useful record, and can grow to trigger other work without making the game screen responsible for every side effect.

## Events we found in our app

An event is a fact that something meaningful has happened. A producer reports that fact; a consumer reacts to it. The producer does not need to know every consumer. For example, after a game session is recorded, separate consumers could update a leaderboard or grant an achievement.

| Event | Producer / trigger | Possible reaction | Priority |
| --- | --- | --- | --- |
| `UserRegistered` | Auth API after a new account is created | Create a default profile and onboarding state | Later |
| `GameSessionStarted` | API after issuing a level session | Record session start and the exact board/version used | Later; useful for trustworthy scoring |
| `GameSessionCompleted` | Flutter app submits a finished or timed-out session | Validate and save result; calculate rewards; make it available to stats/leaderboard consumers | **First** |
| `ProfileUpdated` | Auth/profile API after profile changes | Refresh a search index or audit record | Later |
| `LevelPublished` | An authoring tool publishes a level | Clear level caches and notify clients | Later, once authoring exists |

These are proposed events, not all existing backend capabilities. At present, the level endpoints are implemented, and the client has a result submission method, but a result route, session issuance, and durable game-result storage still need to be built.

## First event: `GameSessionCompleted`

### Trigger and purpose

The event occurs when a player finishes all pairs or the timer reaches zero, then confirms/sends the result. The authenticated API endpoint accepts the submission and invokes the Lambda synchronously through API Gateway. The Lambda validates the submitted values, derives stars and XP on the server, and writes one result record. A successful write is the point at which we consider the event handled.

The client should send a unique `session_id` generated when a game starts. The API Gateway JWT authorizer supplies the authenticated user's ID as `sub`; the function must use that identity rather than trusting a user ID in the request body. A repeated submission with the same user and session ID must not create a second reward. The first version returns a conflict for a duplicate so the API can map it to a clear response or look up and return the existing result.

### Example event payload

This is the normalized input the API passes to the Lambda after authenticating the request:

```json
{
  "requestContext": {
    "authorizer": { "jwt": { "claims": { "sub": "user-123" } } }
  },
  "body": "{\"session_id\":\"01JEXAMPLESESSION\",\"level_id\":2,\"score\":700,\"words_matched\":7,\"total_words\":7,\"time_spent_seconds\":42,\"completed\":true}"
}
```

The client sends gameplay facts needed to record the result. It does not send `stars_earned` or `xp_earned`; those are derived by the Lambda so a modified client cannot choose its reward. `completed` indicates whether all pairs were cleared, and can be false for a timeout or early exit. A later version should issue a server-side game session containing the board and validate each match or a signed summary. The current app creates boards and calculates score on the client, so validating ranges alone does not prevent a determined player from fabricating a plausible score.

### Processing steps

1. API Gateway verifies the bearer token and forwards the authenticated subject in authorizer claims.
2. Lambda parses the body and validates required fields, numeric ranges, and relationships such as `words_matched <= total_words`.
3. Lambda derives stars from the matched-word percentage (0 below 50%, 1 at 50%, 2 at 70%, 3 at 90%) and XP as `(score // 10) + (words_matched * 5)`, matching the current client formula.
4. Lambda writes a result keyed by `(user_id, session_id)` with a conditional insert. A retry cannot create another record or award the same result twice.
5. Lambda responds with the saved result. Later, a DynamoDB Stream or EventBridge event can fan out to leaderboard and achievement consumers without adding that work to the request handler.

### Data and failure behavior

Use a DynamoDB table named by `RESULTS_TABLE`, with partition key `user_id` (string) and sort key `session_id` (string). Store level ID, score, matched/total words, elapsed seconds, completion flag, derived stars and XP, and a UTC creation timestamp. Do not store an access token or other credentials. Give the Lambda role only `dynamodb:PutItem` on this table and standard log-writing permissions.

Malformed or out-of-range submissions return HTTP 400 and are not stored. Missing authorizer identity returns 401. A duplicate session returns 409. DynamoDB or unexpected failures return 500; API Gateway/Lambda retries are safe because the write is conditional. The API should not tell the client that the result succeeded until the write has succeeded. Logs should include a request ID and outcome, but avoid logging tokens or full personal data.

### Architecture

![Game completion event flow](images/game-session-completed.svg)

The Flutter client submits a result to the authenticated API. API Gateway invokes the function; the function validates and saves to DynamoDB. A saved result can later emit an event for independent leaderboard or achievement consumers.

### Delivery plan

1. Add a server-issued `session_id` when the game starts and include it in `submitResult`.
2. Configure an API Gateway JWT authorizer and route `POST /api/v1/game/results` to this Lambda.
3. Create the DynamoDB table and scoped execution role; configure `RESULTS_TABLE`.
4. Deploy the handler and have the FastAPI service proxy the request, or route the authenticated client directly to API Gateway. Choose one public API path and keep its authentication contract consistent.
5. Once saving works, publish `GameSessionCompleted` to EventBridge or consume the DynamoDB stream for leaderboard and achievement updates. Keep those consumers independent from result acceptance.

## Function code

Starter implementation for `lambda/record_game_result/lambda_function.py`:

```python
import json
import os
from datetime import datetime, timezone
import boto3
from botocore.exceptions import ClientError


_table = boto3.resource("dynamodb").Table(os.environ["RESULTS_TABLE"])


class InvalidSubmission(ValueError):
    pass


def _response(status_code: int, body: dict) -> dict:
    return {
        "statusCode": status_code,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body),
    }


def _parse_event(event: dict) -> tuple[str, dict]:
    try:
        user_id = event["requestContext"]["authorizer"]["jwt"]["claims"]["sub"]
    except (KeyError, TypeError):
        raise PermissionError("Authenticated user identity is missing")

    raw_body = event.get("body") or "{}"
    try:
        body = json.loads(raw_body) if isinstance(raw_body, str) else raw_body
    except json.JSONDecodeError as exc:
        raise InvalidSubmission("Body must be valid JSON") from exc
    if not isinstance(body, dict):
        raise InvalidSubmission("Body must be a JSON object")
    return str(user_id), body


def _integer(body: dict, key: str, minimum: int, maximum: int) -> int:
    value = body.get(key)
    if isinstance(value, bool) or not isinstance(value, int):
        raise InvalidSubmission(f"{key} must be an integer")
    if not minimum <= value <= maximum:
        raise InvalidSubmission(f"{key} is outside the allowed range")
    return value


def _make_item(user_id: str, body: dict) -> dict:
    session_id = body.get("session_id")
    if not isinstance(session_id, str) or not 1 <= len(session_id) <= 80:
        raise InvalidSubmission(
            "session_id must be a non-empty string of at most 80 characters"
        )

    level_id = _integer(body, "level_id", 1, 10000)
    score = _integer(body, "score", 0, 100000)
    total = _integer(body, "total_words", 1, 100)
    matched = _integer(body, "words_matched", 0, total)
    elapsed = _integer(body, "time_spent_seconds", 0, 86400)
    completed = body.get("completed")
    if not isinstance(completed, bool):
        raise InvalidSubmission("completed must be a boolean")

    ratio = matched / total
    stars = 3 if ratio >= 0.9 else 2 if ratio >= 0.7 else 1 if ratio >= 0.5 else 0
    xp = (score // 10) + (matched * 5)
    return {
        "user_id": user_id,
        "session_id": session_id,
        "level_id": level_id,
        "score": score,
        "words_matched": matched,
        "total_words": total,
        "time_spent_seconds": elapsed,
        "completed": completed,
        "stars_earned": stars,
        "xp_earned": xp,
        "created_at": datetime.now(timezone.utc).isoformat(),
    }


def lambda_handler(event, context):
    try:
        user_id, body = _parse_event(event)
        item = _make_item(user_id, body)
    except PermissionError as exc:
        return _response(401, {"error": str(exc)})
    except InvalidSubmission as exc:
        return _response(400, {"error": str(exc)})

    try:
        _table.put_item(
            Item=item,
            ConditionExpression=(
                "attribute_not_exists(user_id) AND attribute_not_exists(session_id)"
            ),
        )
    except ClientError as exc:
        code = exc.response.get("Error", {}).get("Code")
        if code == "ConditionalCheckFailedException":
            return _response(409, {"error": "This game session was already submitted"})
        print(
            json.dumps(
                {
                    "level": "error",
                    "request_id": getattr(context, "aws_request_id", None),
                    "error_code": code,
                }
            )
        )
        return _response(500, {"error": "Could not save game result"})

    return _response(201, item)
```

The handler is a starting point, not a deployed endpoint: the team still needs to package `boto3` as appropriate for its runtime, provision AWS resources, connect authentication, and decide whether FastAPI or API Gateway owns the public route. A later server-issued session is required before treating the submitted score as cheat-resistant.
