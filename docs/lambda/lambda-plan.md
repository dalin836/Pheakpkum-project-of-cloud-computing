# Lambda Plan

- **Team:** Team 5
- **Project name:** Matching Words
- **Team repository URL:** https://github.com/dalin836/Pheakpkum-project-of-cloud-computing.git
- **Lab session date:** Not recorded; report prepared 15 December 2026
- **Members present:** Attendance not confirmed. Team roster: KAING SOPHEA, DOUEUNG SREYPY, ENG DALIN, RA SOCHEATEY, and VICHETH SOKHSEDTHA.
- **Report written by:** ENG DALIN (team leader)

---

## 1. Our app and where Lambda fits

Matching Words is a Flutter Khmer vocabulary game backed by a FastAPI service; players match word tiles, finish levels, and can submit game results. The backend currently handles result submissions in memory, and the active game screen does not yet submit its result. After that flow is connected, Lambda can handle result persistence and follow-up progress or leaderboard updates outside the interactive game request.

## 2. Event inventory

These are proposed events based on the app's game, account, and progress workflows. The repository does not currently publish AWS events, so each item is marked **Later** until its producer and AWS integration are implemented.

| # | When ___ happens (the event) | Event source (service and event type) | Function name | Then ___ (what the function does) | Result goes to | Now / Later |
|---|---|---|---|---|---|---|
| 1 | The authenticated backend accepts a completed or timed-out game result | Amazon EventBridge; source `matching-words.backend`, detail-type `GameCompleted` | `team5-process-game-completed` | Validate the event and save the result once using its stable event ID | PostgreSQL `game_results` table (proposed) | Later |
| 2 | A stored game result says the player cleared every word pair | Amazon EventBridge; `GameCompleted` with `detail.is_completed = true` | `team5-update-level-progress` | Update the player's durable completed-level progress | PostgreSQL player-progress table (proposed) | Later |
| 3 | A new player registration is accepted | Amazon EventBridge; source `matching-words.backend`, detail-type `PlayerRegistered` | `team5-initialize-player-profile` | Create the player's default durable profile and learning preferences | PostgreSQL player/profile tables (proposed) | Later |
| 4 | A stored result beats the player's previous best score | Amazon EventBridge; detail-type `NewHighScore`, derived from a committed result | `team5-update-leaderboard` | Update the leaderboard projection for the new best score | PostgreSQL leaderboard projection (proposed) | Later |

The app has no S3 upload workflow, so there is no honest S3-triggered **Now** event to list. `GameCompleted` is the first design because the app already has a result request model and API route, while its event publisher, persistent result table, and AWS resources remain to be built.

## 3. The first function we will build

| Item | Our answer |
|---|---|
| Function name | `team5-process-game-completed` |
| User story it serves | As a learner, I want my finished or timed-out game result saved so that my game statistics and future leaderboard position reflect my progress. |
| Trigger | EventBridge rule matching source `matching-words.backend` and detail-type `GameCompleted`; prefix filter: not applicable; suffix filter: not applicable. |
| What it reads from the event | The EventBridge envelope and `detail`: schema version, stable event UUID, authenticated player ID, level ID, score, elapsed seconds, matched/total words, completion and target flags, earned stars/XP, and server acceptance time. |
| What it does, step by step | 1. Validate the EventBridge envelope, event type, schema version, UUID, and field types/ranges. 2. Load the PostgreSQL connection secret from Secrets Manager and connect using TLS. 3. Insert one result row; treat an existing event UUID as a duplicate and do not insert it again. |
| What it writes, and where | One row in the proposed PostgreSQL `game_results` table, keyed by `event_id`; duplicate deliveries make no second row. |
| Runtime | Python 3.12 |
| Execution role | `LabRole` for the course deployment, with access limited to the required database secret, network connection, and CloudWatch logging; configure only the permissions the lab environment requires. |
| Memory and timeout | 512 MB, 15 seconds; sufficient for a short secret lookup, database connection, and single-row insert, with time for normal network latency. |
| What it writes to CloudWatch Logs | `GameCompleted event handled` for success, with outcome/request metadata supplied by the handler; a duplicate is reported with status `duplicate`. |
| What happens if it fails | The handler raises processing failures so Lambda can retry them. Configure a bounded retry policy and an SQS on-failure destination; EventBridge target-delivery failures have a separate retry/DLQ configuration. |

The handler code is in `lambda/team5-process-game-completed/lambda_function.py`. It expects a backend-created `event_id` and authenticated `player_id`; it does not trust a player identity supplied directly by the game client. The event publisher, PostgreSQL table, secret, and AWS deployment are not yet present, so the handler is currently a local prototype rather than a running AWS integration.

### Loop check

- Does it write into the bucket that triggers it? **No.** This function is triggered by EventBridge, not by an S3 bucket.
- The database insert does not publish another `GameCompleted` event. The EventBridge rule should match only the backend's `GameCompleted` event, so the function's own database write cannot start it again.

## 4. Event flow

![Event flow for the first function](images/01-event-flow.png)

Player finishes or times out → Flutter submits a result → FastAPI authenticates and validates it → EventBridge routes `GameCompleted` → `team5-process-game-completed` validates and stores it → PostgreSQL `game_results`.

The database and AWS services in this flow are proposed integrations, not currently deployed resources.

## 5. Test plan

| # | What we do | What we expect to see |
|---|---|---|
| 1 | Publish a valid `GameCompleted` event with a new UUID | One row with that `event_id` in `game_results` and a success log. |
| 2 | Publish the same logical event again with the same `event_id` | The handler reports `duplicate`; the table still has exactly one row for that ID. |
| 3 | Publish an event with a missing score or an invalid envelope | Validation fails before any database insert; the failed event is surfaced through the configured failure handling. |
| 4 | Make the database unavailable during a valid event | The handler raises the processing error, retries are attempted, and an exhausted event reaches the SQS on-failure destination. |

## 6. Evidence

The local Lambda handler and contract tests exist, but no AWS function, EventBridge trigger, PostgreSQL table, or CloudWatch run has been deployed for this report. Therefore there are no AWS console or CloudWatch screenshots yet. The local tests are in `lambda/team5-process-game-completed/test_lambda_function.py`.

## 7. Who did what

The team site shows these team roles. Attendance and each member's specific contribution to this report/session were not provided, so confirm the final column with the team before sending.

| Member | Part of the work today |
|---|---|
| KAING SOPHEA | Frontend role shown on team site; Week 10 contribution to confirm |
| DOUEUNG SREYPY | Backend role shown on team site; Week 10 contribution to confirm |
| ENG DALIN | Quality and documents; team leader and report writer |
| RA SOCHEATEY | Infrastructure role shown on team site; Week 10 contribution to confirm |
| VICHETH SOKHSEDTHA | Frontend role shown on team site; Week 10 contribution to confirm |

## 8. Questions

1. **Why is the work of your first function better done by Lambda than by the code on your EC2 web server?**  
   Saving a result is short background work and does not need to keep a server process running while no results arrive. Lambda can process bursts independently of the web server and lets result storage be extended with separate consumers later. FastAPI still authenticates and accepts the submission; Lambda handles the proposed asynchronous persistence.

2. **Choose one event from your table that would not suit Lambda, or that you marked Later. Why not, or what is missing?**  
   `PlayerRegistered` is marked Later because registration currently stores users in an in-memory dictionary and the backend does not publish EventBridge events. A durable player table and a reliable publisher must exist before a profile-initialization function can work. The registration API should still respond directly to the user rather than making its basic success depend on unrelated background setup.

3. **Fifty users upload a file in the same minute. What does Lambda do, and what would your EC2 web server have to do to handle the same work itself?**  
   Matching Words does not currently accept file uploads; for a burst of fifty `GameCompleted` events, Lambda can run concurrent invocations, subject to concurrency quotas and database capacity. The PostgreSQL connection limit could become the bottleneck, so concurrency limits or a connection proxy may be needed. An EC2 server would need enough worker capacity, connection management, and scaling configuration to absorb the same burst while continuing to serve normal API requests.

---

## Before the leader sends

- [ ] Confirm the lab date, attendance, and each member's actual contribution.
- [ ] Review the proposed integrations and function names as a team.
- [ ] Ensure the event flow image appears in the course Workspace tab.
- [ ] Merge the report and code into the team repository before the leader presses Send.
- [ ] Delete any temporary lab resources and name any retained AWS resources using the course naming rules.
