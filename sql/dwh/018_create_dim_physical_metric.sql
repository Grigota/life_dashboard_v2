-- One row per physical metric (steps, weight, gym) with its tracked period.
-- The marts need both ends of the period, and neither can be taken from the facts alone:
--   tracked_from: the lookup's tracked_from (gym: 2026-03-01), otherwise the first record.
--                 A gym month with no sessions at the start must still count as zero.
--   tracked_to:   the day before the export (the export day is incomplete).
CREATE TABLE IF NOT EXISTS dwh.dim_physical_metric (
    physical_metric_id  SERIAL PRIMARY KEY,
    metric              TEXT NOT NULL UNIQUE CHECK (metric IN ('steps', 'weight', 'gym')),
    tracked_from        DATE NOT NULL,
    tracked_to          DATE NOT NULL,
    CHECK (tracked_to >= tracked_from)
);

-- Upsert on the natural key: the period moves forward with every new export.
INSERT INTO dwh.dim_physical_metric (metric, tracked_from, tracked_to)
SELECT
    m.metric,
    COALESCE(l.tracked_from, m.first_date),
    e.export_date - 1
FROM (
    SELECT 'steps' AS metric, MIN(step_date) AS first_date FROM stg.steps
    UNION ALL
    SELECT 'weight', MIN(weigh_in_date) FROM stg.body_weight
    UNION ALL
    SELECT 'gym', MIN(session_date) FROM stg.gym_sessions
) m
LEFT JOIN (
    SELECT metric, MIN(tracked_from) AS tracked_from
    FROM stg.health_source_lookup
    WHERE is_used
    GROUP BY metric
) l USING (metric)
CROSS JOIN stg.health_export e
ON CONFLICT (metric) DO UPDATE
SET tracked_from = EXCLUDED.tracked_from,
    tracked_to   = EXCLUDED.tracked_to;
-- No export staged yet -> stg.health_export is empty -> nothing is inserted.

-- Check: expect 3 rows, all tracked_to = the day before the export
-- SELECT * FROM dwh.dim_physical_metric ORDER BY physical_metric_id;
