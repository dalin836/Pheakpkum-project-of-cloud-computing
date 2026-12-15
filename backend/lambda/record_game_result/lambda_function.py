"""Record an authenticated Matching Words game result in DynamoDB."""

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
