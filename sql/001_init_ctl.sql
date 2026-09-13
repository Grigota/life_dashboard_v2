CREATE SCHEMA ctl;

CREATE TABLE ctl.pipeline_runs (
	run_id SERIAL PRIMARY KEY,
	source_type TEXT NOT NULL,
	source_name TEXT NOT NULL,
	file_hash TEXT,
	status TEXT NOT NULL,
	started_at TIMESTAMP NOT NULL,
	finished_at TIMESTAMP,
	error_message TEXT
);