-- RAW layer for the physical pillar: the Apple Health export (export.xml).
-- The export holds the whole history every time, so a new export replaces all RAW rows
-- (full-history file pattern, unlike the monthly CSVs).
-- Dates are kept as text exactly as written (e.g. '2026-10-28 06:57:25 +0500'), so the
-- local date and offset are not changed by a timestamp conversion. STG parses them.

-- One row per loaded export: when the export was made (the export day itself is partial).
CREATE TABLE IF NOT EXISTS raw.health_export (
	health_export_id SERIAL PRIMARY KEY,
	export_date      TEXT      NOT NULL,
	source_file      TEXT      NOT NULL,
	loaded_at        TIMESTAMP NOT NULL,
	file_run_id      INTEGER   NOT NULL REFERENCES ctl.pipeline_runs (run_id)
);

-- One row = one Health <Record> of a type we use (steps, body mass), from any source app.
CREATE TABLE IF NOT EXISTS raw.health_records (
	health_record_id SERIAL PRIMARY KEY,
	record_type      TEXT      NOT NULL,   -- e.g. HKQuantityTypeIdentifierStepCount
	source_name      TEXT      NOT NULL,   -- app or device that wrote the record
	unit             TEXT      NOT NULL,
	value            NUMERIC   NOT NULL,
	start_date       TEXT      NOT NULL,
	end_date         TEXT      NOT NULL,
	creation_date    TEXT,
	source_file      TEXT      NOT NULL,
	loaded_at        TIMESTAMP NOT NULL,
	file_run_id      INTEGER   NOT NULL REFERENCES ctl.pipeline_runs (run_id)
);

-- One row = one Health <Workout>, all activity types.
CREATE TABLE IF NOT EXISTS raw.health_workouts (
	health_workout_id SERIAL PRIMARY KEY,
	activity_type     TEXT      NOT NULL,   -- e.g. HKWorkoutActivityTypeTraditionalStrengthTraining
	source_name       TEXT      NOT NULL,
	duration          NUMERIC,
	duration_unit     TEXT,
	start_date        TEXT      NOT NULL,
	end_date          TEXT      NOT NULL,
	creation_date     TEXT,
	source_file       TEXT      NOT NULL,
	loaded_at         TIMESTAMP NOT NULL,
	file_run_id       INTEGER   NOT NULL REFERENCES ctl.pipeline_runs (run_id)
);
