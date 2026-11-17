from unittest.mock import Mock, patch

import pytest
import requests

from src.ingestion.ingestion_fx_rates import fetch_rates

SECRET = "SECRET123"
URL_WITH_KEY = f"https://api.exchangerate.host/historical?access_key={SECRET}&date=2026-10-30"


@pytest.fixture(autouse=True)
def fake_key(monkeypatch):
    monkeypatch.setenv("FX_API_KEY", SECRET)


@patch("src.ingestion.ingestion_fx_rates.requests.get")
def test_network_error_does_not_leak_key(mock_get):
    mock_get.side_effect = requests.ConnectionError(f"Max retries exceeded with url: {URL_WITH_KEY}")
    with pytest.raises(ValueError) as err:
        fetch_rates("2026-10-30")
    assert SECRET not in str(err.value)
    assert "ConnectionError" in str(err.value)


@patch("src.ingestion.ingestion_fx_rates.requests.get")
def test_timeout_is_set(mock_get):
    mock_get.return_value = Mock(status_code=200, json=lambda: {"success": True, "quotes": {}})
    fetch_rates("2026-10-30")
    assert mock_get.call_args.kwargs["timeout"] == 30


@patch("src.ingestion.ingestion_fx_rates.requests.get")
def test_http_error_is_reported(mock_get):
    mock_get.return_value = Mock(status_code=500)
    with pytest.raises(ValueError, match="HTTP 500"):
        fetch_rates("2026-10-30")


def test_missing_key_is_reported(monkeypatch):
    monkeypatch.delenv("FX_API_KEY")
    with pytest.raises(ValueError, match="FX_API_KEY is not set"):
        fetch_rates("2026-10-30")