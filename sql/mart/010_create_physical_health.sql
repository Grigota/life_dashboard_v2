-- Grain: one row = one month. Months run from the earliest tracked_from to the latest
-- tracked_to in dwh.dim_physical_metric; each metric is filled only inside its own period.
-- Every metric is that month's own value (no trailing window), and
-- *_change = this month's value minus last month's value (NULL if either is missing).
--
--   steps_per_day          = month steps / month days with step records
--                            (days without any record are not tracked, not zero)
--   gym_sessions_per_month = month sessions / (month tracked days / (365.25 / 12))
--                            Days without a session are zero. Normalised by the days
--                            actually tracked, so the latest month (partial until the next
--                            export) and 28- vs 31-day months stay comparable.
--   weight_kg              = average of the month's daily averages (each day counts once,
--                            however many weigh-ins it has)

-- Columns changed (window columns removed), and CREATE OR REPLACE cannot drop view columns,
-- so the view is dropped first. CASCADE also drops mart.public_kpis, which is recreated
-- by 011_create_public_kpis.sql.
DROP VIEW IF EXISTS mart.physical_health CASCADE;

CREATE VIEW mart.physical_health AS
WITH periods AS (
    SELECT metric, tracked_from, tracked_to
    FROM dwh.dim_physical_metric
),
months AS (
    SELECT DISTINCT d.month_start AS month
    FROM dwh.dim_date d
    WHERE d.date_key BETWEEN (SELECT MIN(tracked_from) FROM periods)
                         AND (SELECT MAX(tracked_to)   FROM periods)
),
steps_monthly AS (
    SELECT d.month_start AS month, COUNT(*) AS step_days, SUM(f.steps) AS steps
    FROM dwh.fact_daily_steps f
    JOIN dwh.dim_date d ON d.date_key = f.date_key
    JOIN periods p
        ON p.metric = 'steps' AND f.date_key BETWEEN p.tracked_from AND p.tracked_to
    GROUP BY d.month_start
),
gym_days AS (
    -- Every calendar day inside the gym period is tracked, with or without a session.
    SELECT d.month_start AS month, COUNT(*) AS tracked_days
    FROM dwh.dim_date d
    JOIN periods p
        ON p.metric = 'gym' AND d.date_key BETWEEN p.tracked_from AND p.tracked_to
    GROUP BY d.month_start
),
gym_sessions AS (
    SELECT d.month_start AS month, COUNT(*) AS sessions
    FROM dwh.fact_gym_sessions f
    JOIN dwh.dim_date d ON d.date_key = f.date_key
    JOIN periods p
        ON p.metric = 'gym' AND f.date_key BETWEEN p.tracked_from AND p.tracked_to
    GROUP BY d.month_start
),
weight_daily AS (
    SELECT f.date_key, AVG(f.weight_kg) AS weight_kg
    FROM dwh.fact_body_weight f
    JOIN periods p
        ON p.metric = 'weight' AND f.date_key BETWEEN p.tracked_from AND p.tracked_to
    GROUP BY f.date_key
),
weight_monthly AS (
    SELECT d.month_start AS month, COUNT(*) AS weigh_in_days, AVG(w.weight_kg) AS weight_kg
    FROM weight_daily w
    JOIN dwh.dim_date d ON d.date_key = w.date_key
    GROUP BY d.month_start
),
grid AS (
    SELECT
        m.month,
        COALESCE(s.step_days, 0) AS steps_days,
        COALESCE(s.steps, 0)     AS steps,
        gd.tracked_days          AS gym_tracked_days,   -- NULL outside the gym period
        CASE WHEN gd.tracked_days IS NOT NULL
             THEN COALESCE(gs.sessions, 0) END AS gym_sessions,
        w.weigh_in_days,
        w.weight_kg
    FROM months m
    LEFT JOIN steps_monthly  s  USING (month)
    LEFT JOIN gym_days       gd USING (month)
    LEFT JOIN gym_sessions   gs USING (month)
    LEFT JOIN weight_monthly w  USING (month)
),
metrics AS (
    SELECT
        month,
        steps_days,
        ROUND(steps / NULLIF(steps_days, 0), 0) AS steps_per_day,
        gym_tracked_days,
        gym_sessions,
        CASE WHEN gym_tracked_days IS NOT NULL
             THEN ROUND(gym_sessions / (gym_tracked_days / (365.25 / 12)), 2)
        END                                     AS gym_sessions_per_month,
        weigh_in_days,
        ROUND(weight_kg, 2)                     AS weight_kg
    FROM grid
)
SELECT
    month,
    steps_days,
    steps_per_day,
    steps_per_day - LAG(steps_per_day) OVER (ORDER BY month)                             AS steps_per_day_change,
    gym_tracked_days,
    gym_sessions,
    gym_sessions_per_month,
    ROUND(gym_sessions_per_month - LAG(gym_sessions_per_month) OVER (ORDER BY month), 2) AS gym_sessions_change,
    weigh_in_days,
    weight_kg,
    ROUND(weight_kg - LAG(weight_kg) OVER (ORDER BY month), 2)                           AS weight_change
FROM metrics;
