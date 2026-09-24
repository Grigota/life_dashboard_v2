CREATE TABLE stg.snapshots (
    snapshot_id       SERIAL PRIMARY KEY,
    raw_snapshot_id    INTEGER NOT NULL REFERENCES raw.snapshots(snapshot_id) ON DELETE CASCADE,
    snapshot_date      DATE NOT NULL,
    amount             NUMERIC NOT NULL,
    raw_category       TEXT NOT NULL,
    clean_category     TEXT NOT NULL,
    currency           TEXT NOT NULL,
    source_file        TEXT NOT NULL,
    file_run_id        INTEGER NOT NULL,
    loaded_at          TIMESTAMP NOT NULL DEFAULT NOW()
);