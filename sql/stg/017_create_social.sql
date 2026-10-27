-- Grain: one row = one social interaction (as written in the source file).
CREATE TABLE stg.social (
    social_id        SERIAL PRIMARY KEY,
    raw_social_id    INTEGER NOT NULL REFERENCES raw.social(social_id) ON DELETE CASCADE,
    interaction_date DATE NOT NULL,
    raw_category     TEXT NOT NULL,
    clean_category   TEXT NOT NULL,
    source_file      TEXT NOT NULL,
    file_run_id      INTEGER NOT NULL REFERENCES ctl.pipeline_runs(run_id),
    loaded_at        TIMESTAMP NOT NULL DEFAULT NOW()
);
