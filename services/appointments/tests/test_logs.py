import json
import logging

from app.logs import JsonFormatter


def test_log_en_json():
    record = logging.LogRecord("appointments", logging.INFO, __file__, 1, "request", None, None)
    record.fields = {"path": "/services", "status": 200}
    entry = json.loads(JsonFormatter("appointments").format(record))
    assert entry["service"] == "appointments"
    assert entry["level"] == "INFO"
    assert entry["status"] == 200
