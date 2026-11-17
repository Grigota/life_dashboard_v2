from unittest.mock import patch

from src.staging.staging_transactions import needs_processing


@patch("src.staging.staging_transactions.get_last_staged_run_id")
def test_needs_processing_true_when_never_staged(mock_get_run_id):
    mock_get_run_id.return_value = None
    assert needs_processing(engine=None, filename="x.csv", current_raw_run_id=42) is True


@patch("src.staging.staging_transactions.get_last_staged_run_id")
def test_needs_processing_false_when_run_id_unchanged(mock_get_run_id):
    mock_get_run_id.return_value = "42"
    assert needs_processing(engine=None, filename="x.csv", current_raw_run_id=42) is False


@patch("src.staging.staging_transactions.get_last_staged_run_id")
def test_needs_processing_true_when_run_id_changed(mock_get_run_id):
    mock_get_run_id.return_value = "41"
    assert needs_processing(engine=None, filename="x.csv", current_raw_run_id=42) is True