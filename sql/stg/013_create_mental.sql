-- Grain: one row = one study session (as written in the source file).
CREATE TABLE stg.mental (
    mental_id      SERIAL PRIMARY KEY,
    raw_mental_id  INTEGER NOT NULL REFERENCES raw.mental(mental_id) ON DELETE CASCADE,
    study_date     DATE NOT NULL,
    amount         NUMERIC NOT NULL,   -- minutes
    raw_category   TEXT NOT NULL,
    clean_category TEXT NOT NULL,
    source_file    TEXT NOT NULL,
    file_run_id    INTEGER NOT NULL REFERENCES ctl.pipeline_runs(run_id),
    loaded_at      TIMESTAMP NOT NULL DEFAULT NOW()
);
