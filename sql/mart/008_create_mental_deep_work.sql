-- Grain: one row = one month. Every metric is measured over the trailing 12 months
-- ending in that month (like the savings rate), so one slow month moves it only slightly.
-- Until the data covers 12 months, the window is simply shorter: averages divide by the
-- days actually tracked in the window (window_days), never by a fixed 52 weeks.
--
-- Tracked period: from the first day with data to the last day of the latest month with
-- data. Every date in that period without a session is a zero day, derived here from
-- dwh.dim_date (zero days are not stored). A monthly file is only added once its month
-- is complete, so days without study at the end of a month count as zero.
--
-- Metrics (all categories count as deep work):
--   deep_work_hours_per_week = window hours / (window_days / 7)
--   active_days_per_week     = window active days / (window_days / 7)
--   hours_per_active_day     = window hours / window active days (ratio of sums)
-- *_change = this month's trailing value minus last month's trailing value.
CREATE OR REPLACE VIEW mart.mental_deep_work AS
WITH bounds AS (
    SELECT 
        MIN(date_key)                                                          AS first_day,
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
ttm AS (
    SELECT
        month,
        SUM(tracked_days) OVER w AS window_days,
        SUM(minutes)      OVER w AS window_minutes,
        SUM(active_days)  OVER w AS window_active_days
    FROM monthly
    WINDOW w AS (ORDER BY month RANGE BETWEEN INTERVAL '11 months' PRECEDING AND CURRENT ROW)
),
metrics AS (
    SELECT
        month,
        window_days,
        ROUND(window_minutes / 60.0 / (window_days / 7.0), 2)           AS deep_work_hours_per_week,
        ROUND(window_active_days / (window_days / 7.0), 2)              AS active_days_per_week,
        ROUND(window_minutes / 60.0 / NULLIF(window_active_days, 0), 2) AS hours_per_active_day
    FROM ttm
)
SELECT
    month,
    window_days,
    deep_work_hours_per_week,
    ROUND(deep_work_hours_per_week - LAG(deep_work_hours_per_week) OVER (ORDER BY month), 2) AS deep_work_change,
    active_days_per_week,
    ROUND(active_days_per_week - LAG(active_days_per_week) OVER (ORDER BY month), 2)         AS active_days_change,
    hours_per_active_day,
    ROUND(hours_per_active_day - LAG(hours_per_active_day) OVER (ORDER BY month), 2)         AS hours_per_active_day_change
FROM metrics;
