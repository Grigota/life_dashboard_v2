import os

import pytest
from sqlalchemy import text
from sqlalchemy.exc import OperationalError
from src.db import get_engine


@pytest.fixture
def db_conn():
    """
    A connection inside a transaction that is always rolled back.
    Tests can TRUNCATE and INSERT freely: Postgres undoes it all at the end,
    so the real data in the database is never changed.
    Skips the test if the database is not reachable (fails instead in CI).
    """
    try:
        conn = get_engine().connect()
    except OperationalError:
        # GitHub Actions sets CI=true. There the database must exist,
        # so a missing one is a failure, not a quiet skip.
        if os.getenv("CI"):
            pytest.fail("PostgreSQL not reachable (required in CI)")
        pytest.skip("PostgreSQL not reachable")
    trans = conn.begin()
    try:
        yield conn
    finally:
        trans.rollback()
        conn.close()
