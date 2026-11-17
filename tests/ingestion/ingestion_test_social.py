from unittest.mock import patch

import pytest

from src.ingestion.ingestion_social import needs_processing, read_and_validate


@patch("src.ingestion.ingestion_social.get_last_successful_hash")
def test_needs_processing_true_when_never_loaded(mock_get_hash):
    mock_get_hash.return_value = None
    assert needs_processing(engine=None, filename="x.csv", current_hash="abc") is True


@patch("src.ingestion.ingestion_social.get_last_successful_hash")
def test_needs_processing_false_when_hash_unchanged(mock_get_hash):
    mock_get_hash.return_value = "abc"
    assert needs_processing(engine=None, filename="x.csv", current_hash="abc") is False


def test_read_and_validate_strips_header_spaces(tmp_path):
    # The real source header has a trailing space: "day,category "
    f = tmp_path / "social_2029-01.csv"
    f.write_text("day,category \n2,Family\n11,Friends\n")
    df = read_and_validate(str(f))
    assert list(df.columns) == ["category", "day"]
    assert len(df) == 2


def test_read_and_validate_rejects_missing_column(tmp_path):
    f = tmp_path / "social_2029-01.csv"
    f.write_text("day\n2\n")
    with pytest.raises(ValueError, match="Missing required columns"):
        read_and_validate(str(f))
