-- STG tables for the Apple Health export. Only used sources, from tracked_from on,
-- and only days before the export day (the export day itself is incomplete).
-- Dates are the local date as written in the source ('2026-10-28 06:57:25 +0500' -> 2026-10-28).

-- One row: the export date of the loaded export.
CREATE TABLE stg.health_export (
    health_export_id     SERIAL PRIMARY KEY,
    raw_health_export_id INTEGER NOT NULL REFERENCES raw.health_export (health_export_id) ON DELETE CASCADE,
    export_date          DATE    NOT NULL,
    file_run_id          INTEGER NOT NULL REFERENCES ctl.pipeline_runs (run_id),
    loaded_at            TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Grain: one row = one step record (Health stores steps in short time intervals).
CREATE TABLE stg.steps (
    steps_id             SERIAL PRIMARY KEY,
    raw_health_record_id INTEGER NOT NULL REFERENCES raw.health_records (health_record_id) ON DELETE CASCADE,
    step_date            DATE    NOT NULL,   -- local date the interval starts on
    steps                NUMERIC NOT NULL,
    source_name          TEXT    NOT NULL,
    file_run_id          INTEGER NOT NULL REFERENCES ctl.pipeline_runs (run_id),
    loaded_at            TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Grain: one row = one weigh-in.
CREATE TABLE stg.body_weight (
    weight_id            SERIAL PRIMARY KEY,
    raw_health_record_id INTEGER   NOT NULL REFERENCES raw.health_records (health_record_id) ON DELETE CASCADE,
    weigh_in_date        DATE      NOT NULL,
    measured_at          TIMESTAMP NOT NULL,   -- local time as written, offset dropped
    weight_kg            NUMERIC   NOT NULL,
    source_name          TEXT      NOT NULL,
    file_run_id          INTEGER   NOT NULL REFERENCES ctl.pipeline_runs (run_id),
    loaded_at            TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Grain: one row = one gym session.
CREATE TABLE stg.gym_sessions (
    gym_session_id        SERIAL PRIMARY KEY,
    raw_health_workout_id INTEGER NOT NULL REFERENCES raw.health_workouts (health_workout_id) ON DELETE CASCADE,
    session_date          DATE    NOT NULL,
    duration_minutes      NUMERIC NOT NULL,
    source_name           TEXT    NOT NULL,
    file_run_id           INTEGER NOT NULL REFERENCES ctl.pipeline_runs (run_id),
    loaded_at             TIMESTAMP NOT NULL DEFAULT NOW()
);
