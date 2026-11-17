import hashlib
from unittest.mock import patch

from src.ingestion.ingestion_transactions import get_file_hash, needs_processing


def test_get_file_hash_matches_known_content(tmp_path):
    filepath = tmp_path / "sample.csv"
    filepath.write_text("day,amount,category\n1,100,Wage\n")

    expected = hashlib.sha256(filepath.read_bytes()).hexdigest()
    assert get_file_hash(str(filepath)) == expected


def test_get_file_hash_differs_for_different_content(tmp_path):
    file_a = tmp_path / "a.csv"
    file_b = tmp_path / "b.csv"
    file_a.write_text("day,amount,category\n1,100,Wage\n")
    file_b.write_text("day,amount,category\n2,200,Wage\n")

    assert get_file_hash(str(file_a)) != get_file_hash(str(file_b))


@patch("src.ingestion.ingestion_transactions.get_last_successful_hash")
def test_needs_processing_true_when_never_loaded(mock_get_hash):
    mock_get_hash.return_value = None
    assert needs_processing(engine=None, filename="x.csv", current_hash="abc123") is True


@patch("src.ingestion.ingestion_transactions.get_last_successful_hash")
def test_needs_processing_false_when_hash_unchanged(mock_get_hash):
    mock_get_hash.return_value = "abc123"
    assert needs_processing(engine=None, filename="x.csv", current_hash="abc123") is False


@patch("src.ingestion.ingestion_transactions.get_last_successful_hash")
def test_needs_processing_true_when_hash_changed(mock_get_hash):
    mock_get_hash.return_value = "old_hash"
    assert needs_processing(engine=None, filename="x.csv", current_hash="new_hash") is True