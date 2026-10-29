-- Full refresh of the STG health tables from RAW (the export holds the whole history).
-- Runs only after 022_validate_health.sql returned no violations.
-- Kept: used sources only, dates on or after tracked_from, and days before the export day.
DELETE FROM stg.steps;
DELETE FROM stg.body_weight;
DELETE FROM stg.gym_sessions;
DELETE FROM stg.health_export;

INSERT INTO stg.health_export (raw_health_export_id, export_date, file_run_id)
SELECT health_export_id, SUBSTRING(export_date FROM 1 FOR 10)::date, :file_run_id
FROM raw.health_export;

INSERT INTO stg.steps (raw_health_record_id, step_date, steps, source_name, file_run_id)
SELECT r.health_record_id, d.local_date, r.value, r.source_name, :file_run_id
FROM raw.health_records r
CROSS JOIN LATERAL (SELECT SUBSTRING(r.start_date FROM 1 FOR 10)::date AS local_date) d
JOIN stg.health_source_lookup l
    ON l.source_type = r.record_type AND l.source_name = r.source_name
CROSS JOIN stg.health_export e
WHERE l.metric = 'steps' AND l.is_used
  AND d.local_date < e.export_date
  AND (l.tracked_from IS NULL OR d.local_date >= l.tracked_from);

INSERT INTO stg.body_weight (raw_health_record_id, weigh_in_date, measured_at, weight_kg, source_name, file_run_id)
SELECT r.health_record_id, d.local_date, SUBSTRING(r.start_date FROM 1 FOR 19)::timestamp,
       r.value, r.source_name, :file_run_id
FROM raw.health_records r
CROSS JOIN LATERAL (SELECT SUBSTRING(r.start_date FROM 1 FOR 10)::date AS local_date) d
JOIN stg.health_source_lookup l
    ON l.source_type = r.record_type AND l.source_name = r.source_name
CROSS JOIN stg.health_export e
WHERE l.metric = 'weight' AND l.is_used
  AND d.local_date < e.export_date
  AND (l.tracked_from IS NULL OR d.local_date >= l.tracked_from);

INSERT INTO stg.gym_sessions (raw_health_workout_id, session_date, duration_minutes, source_name, file_run_id)
SELECT w.health_workout_id, d.local_date, w.duration, w.source_name, :file_run_id
FROM raw.health_workouts w
CROSS JOIN LATERAL (SELECT SUBSTRING(w.start_date FROM 1 FOR 10)::date AS local_date) d
JOIN stg.health_source_lookup l
    ON l.source_type = w.activity_type AND l.source_name = w.source_name
CROSS JOIN stg.health_export e
WHERE l.metric = 'gym' AND l.is_used
  AND d.local_date < e.export_date
  AND (l.tracked_from IS NULL OR d.local_date >= l.tracked_from);
