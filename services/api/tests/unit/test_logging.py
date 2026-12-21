import json
import logging

from app.core.logging import JsonFormatter


def test_json_formatter_emits_structured_context() -> None:
    record = logging.LogRecord(
        name="app.test",
        level=logging.INFO,
        pathname=__file__,
        lineno=12,
        msg="Request completed",
        args=(),
        exc_info=None,
    )
    record.request_id = "request-123"

    output = json.loads(JsonFormatter().format(record))

    assert output["level"] == "INFO"
    assert output["logger"] == "app.test"
    assert output["message"] == "Request completed"
    assert output["request_id"] == "request-123"
