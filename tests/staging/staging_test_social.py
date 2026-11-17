from unittest.mock import patch

from src.staging.staging_social import needs_processing


@patch("src.staging.staging_social.get_last_staged_run_id")
def test_needs_processing_true_when_never_staged(mock_get_run_id):
    mock_get_run_id.return_value = None
    assert needs_processing(engine=None, filename="x.csv", current_raw_run_id=7) is True


@patch("src.staging.staging_social.get_last_staged_run_id")
def test_needs_processing_false_when_run_id_unchanged(mock_get_run_id):
    mock_get_run_id.return_value = "7"
    assert needs_processing(engine=None, filename="x.csv", current_raw_run_id=7) is False


@patch("src.staging.staging_social.get_last_staged_run_id")
def test_needs_processing_true_when_run_id_changed(mock_get_run_id):
    mock_get_run_id.return_value = "6"
    assert needs_processing(engine=None, filename="x.csv", current_raw_run_id=7) is True
