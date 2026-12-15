"""Local contract tests for the proposed Team 5 GameCompleted Lambda handler."""

import unittest
from unittest.mock import patch

import lambda_function


def valid_event():
    return {
        "version": "0",
        "id": "b53d35d8-8d12-4f3a-9da1-e62772da78be",
        "detail-type": "GameCompleted",
        "source": "matching-words.backend",
        "time": "2026-12-14T10:30:00Z",
        "detail": {
            "schema_version": 1,
            "event_id": "3ac84103-2fe3-48d6-8cac-88f42ee3d4ab",
            "player_id": 12,
            "level_id": 1,
            "score": 850,
            "time_spent_seconds": 45,
            "words_matched": 6,
            "total_words": 6,
            "is_completed": True,
            "is_target_reached": True,
            "stars_earned": 3,
            "xp_earned": 115,
            "occurred_at": "2026-12-14T10:30:00Z",
        },
    }


class GameCompletedHandlerTests(unittest.TestCase):
    def test_valid_event_is_persisted(self):
        with patch.object(lambda_function, "persist_result", return_value=True) as save:
            result = lambda_function.lambda_handler(valid_event(), None)

        self.assertEqual(result["status"], "processed")
        self.assertEqual(result["event_id"], "3ac84103-2fe3-48d6-8cac-88f42ee3d4ab")
        save.assert_called_once()

    def test_missing_player_id_is_rejected_before_persistence(self):
        event = valid_event()
        del event["detail"]["player_id"]
        with patch.object(lambda_function, "persist_result") as save:
            with self.assertRaises(lambda_function.InvalidEvent):
                lambda_function.lambda_handler(event, None)
        save.assert_not_called()

    def test_missing_score_is_rejected_before_persistence(self):
        event = valid_event()
        del event["detail"]["score"]
        with patch.object(lambda_function, "persist_result") as save:
            with self.assertRaises(lambda_function.InvalidEvent):
                lambda_function.lambda_handler(event, None)
        save.assert_not_called()

    def test_invalid_event_envelope_is_rejected(self):
        with self.assertRaises(lambda_function.InvalidEvent):
            lambda_function.lambda_handler({"detail": {}}, None)

    def test_duplicate_event_is_acknowledged_without_second_insert(self):
        with patch.object(lambda_function, "persist_result", return_value=False) as save:
            result = lambda_function.lambda_handler(valid_event(), None)

        self.assertEqual(result["status"], "duplicate")
        save.assert_called_once()

    def test_processing_failure_propagates_for_retry(self):
        with patch.object(
            lambda_function,
            "persist_result",
            side_effect=RuntimeError("database unavailable"),
        ):
            with self.assertRaisesRegex(RuntimeError, "database unavailable"):
                lambda_function.lambda_handler(valid_event(), None)


if __name__ == "__main__":
    unittest.main()
