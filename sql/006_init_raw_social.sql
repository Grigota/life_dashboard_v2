-- RAW layer for the social pillar. Mirrors the source CSV as received: day, category.
-- One row = one social interaction (in person or a phone call), as written in the source file.
-- Month/year come from source_file later, in STG.
CREATE TABLE IF NOT EXISTS raw.social (
	social_id   SERIAL PRIMARY KEY,
	day         SMALLINT  NOT NULL,
	category    TEXT      NOT NULL,
	source_file TEXT      NOT NULL,
	loaded_at   TIMESTAMP NOT NULL,
	file_run_id INTEGER   NOT NULL
);

-- Drop-then-add: safe to rerun (no ADD CONSTRAINT IF NOT EXISTS in Postgres).
ALTER TABLE raw.social
    DROP CONSTRAINT IF EXISTS fk_raw_social_run;
ALTER TABLE raw.social
    ADD CONSTRAINT fk_raw_social_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);
