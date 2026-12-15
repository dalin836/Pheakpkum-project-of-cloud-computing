"""Process a Matching Words GameCompleted EventBridge event for Team 5.

The function is a proposed integration. It expects an EventBridge event from
the FastAPI producer and writes to a PostgreSQL game_results table that must
be created separately. No AWS or database connection is made at import time.
"""

from __future__ import annotations

import json
import logging
import os
from datetime import datetime
from typing import Any
from uuid import UUID

logger = logging.getLogger()
logger.setLevel(logging.INFO)


class InvalidEvent(ValueError):
    """Raised when an event does not match the GameCompleted contract."""


class ProcessingConfigurationError(RuntimeError):
    """Raised when required deployment configuration is missing or invalid."""


def _required_integer(detail: dict[str, Any], name: str, minimum: int = 0) -> int:
    value = detail.get(name)
    if isinstance(value, bool) or not isinstance(value, int) or value < minimum:
        raise InvalidEvent(f"{name} must be an integer greater than or equal to {minimum}")
    return value


def _parse_timestamp(value: Any) -> datetime:
    if not isinstance(value, str):
        raise InvalidEvent("occurred_at must be an ISO 8601 timestamp")
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as exc:
        raise InvalidEvent("occurred_at must be an ISO 8601 timestamp") from exc
    if parsed.tzinfo is None:
        raise InvalidEvent("occurred_at must include a timezone")
    return parsed


def validate_event(event: Any) -> dict[str, Any]:
    """Validate an EventBridge envelope and return normalized result fields."""
    if not isinstance(event, dict):
        raise InvalidEvent("event must be a JSON object")
    if event.get("detail-type") != "GameCompleted":
        raise InvalidEvent("detail-type must be GameCompleted")
    if event.get("source") != "matching-words.backend":
        raise InvalidEvent("source must be matching-words.backend")

    detail = event.get("detail")
    if not isinstance(detail, dict):
        raise InvalidEvent("detail must be a JSON object")
    schema_version = detail.get("schema_version")
    if (
        isinstance(schema_version, bool)
        or not isinstance(schema_version, int)
        or schema_version != 1
    ):
        raise InvalidEvent("schema_version must be 1")

    event_id = detail.get("event_id")
    try:
        normalized_event_id = str(UUID(event_id)) if isinstance(event_id, str) else None
    except ValueError as exc:
        raise InvalidEvent("event_id must be a UUID string") from exc
    if normalized_event_id is None:
        raise InvalidEvent("event_id must be a UUID string")

    player_id = _required_integer(detail, "player_id", minimum=1)
    level_id = _required_integer(detail, "level_id", minimum=1)
    score = _required_integer(detail, "score")
    elapsed = _required_integer(detail, "time_spent_seconds")
    matched = _required_integer(detail, "words_matched")
    total = _required_integer(detail, "total_words", minimum=1)
    if matched > total:
        raise InvalidEvent("words_matched cannot exceed total_words")

    is_completed = detail.get("is_completed")
    is_target_reached = detail.get("is_target_reached")
    if not isinstance(is_completed, bool):
        raise InvalidEvent("is_completed must be a boolean")
    if not isinstance(is_target_reached, bool):
        raise InvalidEvent("is_target_reached must be a boolean")

    stars = _required_integer(detail, "stars_earned")
    if stars > 3:
        raise InvalidEvent("stars_earned must be between 0 and 3")
    xp = _required_integer(detail, "xp_earned")

    occurred_at = _parse_timestamp(detail.get("occurred_at"))
    return {
        "event_id": normalized_event_id,
        "player_id": player_id,
        "level_id": level_id,
        "score": score,
        "time_spent_seconds": elapsed,
        "words_matched": matched,
        "total_words": total,
        "is_completed": is_completed,
        "is_target_reached": is_target_reached,
        "stars_earned": stars,
        "xp_earned": xp,
        "occurred_at": occurred_at,
    }


def _load_database_secret() -> dict[str, Any]:
    secret_arn = os.environ.get("DB_SECRET_ARN")
    if not secret_arn:
        raise ProcessingConfigurationError("DB_SECRET_ARN is not configured")

    import boto3

    response = boto3.client("secretsmanager").get_secret_value(SecretId=secret_arn)
    secret_string = response.get("SecretString")
    if not secret_string:
        raise ProcessingConfigurationError("Database secret has no SecretString")
    try:
        secret = json.loads(secret_string)
    except json.JSONDecodeError as exc:
        raise ProcessingConfigurationError("Database secret must contain JSON") from exc
    if not isinstance(secret, dict):
        raise ProcessingConfigurationError("Database secret must be a JSON object")

    required = ("host", "username", "password", "dbname")
    if any(not secret.get(key) for key in required):
        raise ProcessingConfigurationError(
            "Database secret must contain host, username, password, and dbname"
        )
    return secret


def persist_result(result: dict[str, Any]) -> bool:
    """Insert once; return False when this event ID has already been stored."""
    secret = _load_database_secret()
    try:
        import psycopg
    except ImportError as exc:
        raise ProcessingConfigurationError(
            "psycopg must be packaged with the Lambda deployment"
        ) from exc

    with psycopg.connect(
        host=secret["host"],
        port=int(secret.get("port", 5432)),
        dbname=secret["dbname"],
        user=secret["username"],
        password=secret["password"],
        sslmode=secret.get("sslmode", "require"),
        connect_timeout=5,
    ) as connection:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                INSERT INTO game_results (
                    event_id, player_id, level_id, score, time_spent_seconds,
                    words_matched, total_words, is_completed, is_target_reached,
                    stars_earned, xp_earned, occurred_at
                ) VALUES (
                    %(event_id)s, %(player_id)s, %(level_id)s, %(score)s,
                    %(time_spent_seconds)s, %(words_matched)s, %(total_words)s,
                    %(is_completed)s, %(is_target_reached)s, %(stars_earned)s,
                    %(xp_earned)s, %(occurred_at)s
                )
                ON CONFLICT (event_id) DO NOTHING
                RETURNING event_id
                """,
                result,
            )
            return cursor.fetchone() is not None


def lambda_handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    """AWS Lambda entry point for the EventBridge GameCompleted target."""
    request_id = getattr(context, "aws_request_id", "unknown")
    try:
        result = validate_event(event)
    except InvalidEvent:
        logger.exception(
            "Rejected invalid GameCompleted event",
            extra={"request_id": request_id},
        )
        # Raising lets the EventBridge target retry policy and DLQ capture it.
        raise

    try:
        inserted = persist_result(result)
    except Exception:
        logger.exception(
            "GameCompleted processing failed",
            extra={"request_id": request_id, "event_id": result["event_id"]},
        )
        # Transient failures must reach EventBridge's retry/DLQ mechanism.
        raise

    status = "processed" if inserted else "duplicate"
    logger.info(
        "GameCompleted event handled",
        extra={
            "request_id": request_id,
            "event_id": result["event_id"],
            "player_id": result["player_id"],
            "status": status,
        },
    )
    return {"status": status, "event_id": result["event_id"]}
