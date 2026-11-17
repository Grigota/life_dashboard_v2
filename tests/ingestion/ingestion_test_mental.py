from unittest.mock import patch

import pytest

from src.ingestion.ingestion_mental import needs_processing, read_and_validate


@patch("src.ingestion.ingestion_mental.get_last_successful_hash")
def test_needs_processing_true_when_never_loaded(mock_get_hash):
    mock_get_hash.return_value = None
    assert needs_processing(engine=None, filename="x.csv", current_hash="abc") is True


@patch("src.ingestion.ingestion_mental.get_last_successful_hash")
def test_needs_processing_false_when_hash_unchanged(mock_get_hash):
    mock_get_hash.return_value = "abc"
    assert needs_processing(engine=None, filename="x.csv", current_hash="abc") is False


def test_read_and_validate_normalises_column_names(tmp_path):
    f = tmp_path / "mental_2029-01.csv"
    f.write_text(" Day ,AMOUNT,Category\n1,30,DE\n")
    df = read_and_validate(str(f))
    assert list(df.columns) == ["amount", "category", "day"]


def test_read_and_validate_rejects_missing_column(tmp_path):
    f = tmp_path / "mental_2029-01.csv"
    f.write_text("day,amount\n1,30\n")
    with pytest.raises(ValueError, match="Missing required columns"):
        read_and_validate(str(f))
