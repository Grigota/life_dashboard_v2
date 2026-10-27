-- RAW layer for the social pillar. Mirrors the source CSV as received: day, category.
-- One row = one social interaction (in person or a phone call), as written in the source file.
-- Month/year come from source_file later, in STG.
CREATE TABLE raw.social (
	social_id   SERIAL PRIMARY KEY,
	day         SMALLINT  NOT NULL,
	category    TEXT      NOT NULL,
	source_file TEXT      NOT NULL,
	loaded_at   TIMESTAMP NOT NULL,
	file_run_id INTEGER   NOT NULL
);

ALTER TABLE raw.social
    ADD CONSTRAINT fk_raw_social_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);
