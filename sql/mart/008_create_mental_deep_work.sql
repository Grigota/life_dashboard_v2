-- Grain: one row = one month. Every metric is that month's own value (no trailing window),
-- and *_change = this month's value minus the previous month's value.
--
-- Tracked period: from the first day with data to the last day of the latest month with
-- data. Every date in that period without a session is a zero day, derived here from
-- dwh.dim_date (zero days are not stored). A monthly file is only added once its month
-- is complete, so days without study at the end of a month count as zero.
-- The first month can be partial (tracking starts mid-month): averages divide by the
-- days actually tracked in that month (tracked_days).
--
-- Metrics (all categories count as deep work):
--   deep_work_hours_per_week = month hours / (tracked_days / 7)
--   active_days_per_week     = month active days / (tracked_days / 7)
--   hours_per_active_day     = month hours / month active days (ratio of sums)

-- Columns changed (window_days -> tracked_days), and CREATE OR REPLACE cannot rename or
-- drop view columns, so the view is dropped first. CASCADE also drops mart.public_kpis,
-- which is recreated by 011_create_public_kpis.sql.
DROP VIEW IF EXISTS mart.mental_deep_work CASCADE;

CREATE VIEW mart.mental_deep_work AS
WITH bounds AS (
    SELECT
        MIN(date_key)                                                           AS first_day,
        (DATE_TRUNC('month', MAX(date_key)) + INTERVAL '1 month - 1 day')::date AS last_day
    FROM dwh.fact_deep_work
),
days AS (
    SELECT d.date_key, d.month_start, COALESCE(SUM(f.minutes), 0) AS minutes
    FROM dwh.dim_date d
    CROSS JOIN bounds b
    LEFT JOIN dwh.fact_deep_work f ON f.date_key = d.date_key
    WHERE d.date_key BETWEEN b.first_day AND b.last_day
    GROUP BY d.date_key, d.month_start
),
monthly AS (
    SELECT
        month_start                         AS month,
        COUNT(*)                            AS tracked_days,
        SUM(minutes)                        AS minutes,
        COUNT(*) FILTER (WHERE minutes > 0) AS active_days
    FROM days
    GROUP BY month_start
),
metrics AS (
    SELECT
        month,
        tracked_days,
        ROUND(minutes / 60.0 / (tracked_days / 7.0), 2)           AS deep_work_hours_per_week,
        ROUND(active_days / (tracked_days / 7.0), 2)              AS active_days_per_week,
        ROUND(minutes / 60.0 / NULLIF(active_days, 0), 2)         AS hours_per_active_day
    FROM monthly
)
SELECT
    month,
    tracked_days,
    deep_work_hours_per_week,
    ROUND(deep_work_hours_per_week - LAG(deep_work_hours_per_week) OVER (ORDER BY month), 2) AS deep_work_change,
    active_days_per_week,
    ROUND(active_days_per_week - LAG(active_days_per_week) OVER (ORDER BY month), 2)         AS active_days_change,
    hours_per_active_day,
    ROUND(hours_per_active_day - LAG(hours_per_active_day) OVER (ORDER BY month), 2)         AS hours_per_active_day_change
FROM metrics;
