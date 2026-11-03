-- Grain: one row = one social interaction (as written in the source file).
CREATE TABLE IF NOT EXISTS stg.social (
    social_id        SERIAL PRIMARY KEY,
    raw_social_id    INTEGER NOT NULL,
    interaction_date DATE NOT NULL,
    raw_category     TEXT NOT NULL,
    clean_category   TEXT NOT NULL,
    source_file      TEXT NOT NULL,
    file_run_id      INTEGER NOT NULL REFERENCES ctl.pipeline_runs(run_id),
    loaded_at        TIMESTAMP NOT NULL DEFAULT NOW()
);
