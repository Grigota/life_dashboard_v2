-- RAW layer for the mental pillar (deep work). Mirrors the source CSV as received:
-- day, amount (minutes), category. Month/year come from source_file later, in STG.
-- One row = one study session as written in the source file (not a daily total).
CREATE TABLE IF NOT EXISTS raw.mental (
	mental_id   SERIAL PRIMARY KEY,
	day         SMALLINT  NOT NULL,
	amount      NUMERIC   NOT NULL,
	category    TEXT      NOT NULL,
	source_file TEXT      NOT NULL,
	loaded_at   TIMESTAMP NOT NULL,
	file_run_id INTEGER   NOT NULL
);

-- Drop-then-add: safe to rerun (no ADD CONSTRAINT IF NOT EXISTS in Postgres).
ALTER TABLE raw.mental
    DROP CONSTRAINT IF EXISTS fk_raw_mental_run;
ALTER TABLE raw.mental
    ADD CONSTRAINT fk_raw_mental_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);
