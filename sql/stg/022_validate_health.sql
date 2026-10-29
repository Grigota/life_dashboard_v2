-- Validation of the whole Health export. Returns one row per violation; empty = clean.
-- Row-level checks show at most 5 examples each, so the error message stays readable.
-- NOTE: no blank lines inside this query (DBeaver would split it).
-- 1. Exactly one export row
(SELECT 'expected one export, found ' || COUNT(*) AS violation
 FROM raw.health_export
 HAVING COUNT(*) <> 1)
-- 2. Every record and workout source is listed in the lookup (used or not)
UNION ALL
(SELECT 'unknown source for ' || r.record_type || ': ' || r.source_name
 FROM (SELECT DISTINCT record_type, source_name FROM raw.health_records) r
 LEFT JOIN stg.health_source_lookup l
     ON l.source_type = r.record_type AND l.source_name = r.source_name
 WHERE l.source_type IS NULL)
UNION ALL
(SELECT 'unknown source for ' || w.activity_type || ': ' || w.source_name
 FROM (SELECT DISTINCT activity_type, source_name FROM raw.health_workouts) w
 LEFT JOIN stg.health_source_lookup l
     ON l.source_type = w.activity_type AND l.source_name = w.source_name
 WHERE l.source_type IS NULL)
-- 3. Date format: 'YYYY-MM-DD HH:MM:SS +HHMM'
UNION ALL
(SELECT 'bad export date format: ' || export_date
 FROM raw.health_export
 WHERE export_date !~ '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2} [+-]\d{4}$')
UNION ALL
(SELECT 'bad date format in record ' || health_record_id || ': ' || start_date
 FROM raw.health_records
 WHERE start_date !~ '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2} [+-]\d{4}$'
 LIMIT 5)
UNION ALL
(SELECT 'bad date format in workout ' || health_workout_id || ': ' || start_date
 FROM raw.health_workouts
 WHERE start_date !~ '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2} [+-]\d{4}$'
 LIMIT 5)
-- 4. Values of used sources
UNION ALL
(SELECT 'unexpected unit for ' || l.metric || ': ' || r.unit
 FROM raw.health_records r
 JOIN stg.health_source_lookup l
     ON l.source_type = r.record_type AND l.source_name = r.source_name
 WHERE l.is_used
   AND ((l.metric = 'steps' AND r.unit <> 'count') OR (l.metric = 'weight' AND r.unit <> 'kg'))
 LIMIT 5)
UNION ALL
(SELECT 'negative step count in record ' || r.health_record_id || ': ' || r.value
 FROM raw.health_records r
 JOIN stg.health_source_lookup l
     ON l.source_type = r.record_type AND l.source_name = r.source_name
 WHERE l.is_used AND l.metric = 'steps' AND r.value < 0
 LIMIT 5)
UNION ALL
(SELECT 'implausible weight in record ' || r.health_record_id || ': ' || r.value || ' kg'
 FROM raw.health_records r
 JOIN stg.health_source_lookup l
     ON l.source_type = r.record_type AND l.source_name = r.source_name
 WHERE l.is_used AND l.metric = 'weight' AND r.value NOT BETWEEN 30 AND 250
 LIMIT 5)
UNION ALL
(SELECT 'invalid gym duration in workout ' || w.health_workout_id || ': '
        || COALESCE(w.duration::text, 'NULL') || ' ' || COALESCE(w.duration_unit, '')
 FROM raw.health_workouts w
 JOIN stg.health_source_lookup l
     ON l.source_type = w.activity_type AND l.source_name = w.source_name
 WHERE l.is_used
   AND (w.duration IS NULL OR w.duration <= 0 OR w.duration_unit IS DISTINCT FROM 'min')
 LIMIT 5);
