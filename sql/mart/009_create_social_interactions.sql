-- Grain: one row = one month x one category (Family, Friends, Other).
-- Every metric is measured over the trailing 12 months ending in that month, so one quiet
-- month moves it only slightly. Until the data covers 12 months, the window is simply
-- shorter: averages divide by the days actually tracked in the window (window_days).
--
-- Tracked period: whole months, from the first day of the first month with data to the
-- last day of the latest month with data. Interactions are sparse, so ending at the last
-- interaction (the deep-work rule) would inflate the average. A monthly file is only
-- added once its month is complete.
--
-- Every category appears in every tracked month (0 when there were no interactions),
-- so the change always compares against the previous calendar month.
--
-- Metrics:
--   interactions_per_month = window interactions / (window_days / (365.25 / 12))
--   interactions_change    = this month's trailing value minus last month's trailing value
CREATE OR REPLACE VIEW mart.social_interactions AS
WITH bounds AS (
    SELECT
        DATE_TRUNC('month', MIN(date_key))::date                               AS first_day,
        (DATE_TRUNC('month', MAX(date_key)) + INTERVAL '1 month - 1 day')::date AS last_day
    FROM dwh.fact_social_interactions
),
months AS (
    SELECT d.month_start AS month, COUNT(*) AS tracked_days
    FROM dwh.dim_date d
    CROSS JOIN bounds b
    WHERE d.date_key BETWEEN b.first_day AND b.last_day
    GROUP BY d.month_start
),
counts AS (
    SELECT d.month_start AS month, f.social_category_id, COUNT(*) AS interactions
    FROM dwh.fact_social_interactions f
    JOIN dwh.dim_date d ON d.date_key = f.date_key
    GROUP BY d.month_start, f.social_category_id
),
grid AS (
    SELECT
        m.month,
        m.tracked_days,
        c.category,
        COALESCE(n.interactions, 0) AS interactions
    FROM months m
    CROSS JOIN dwh.dim_social_category c
    LEFT JOIN counts n
        ON n.month = m.month AND n.social_category_id = c.social_category_id
),
ttm AS (
    SELECT
        month,
        category,
        SUM(tracked_days) OVER w AS window_days,
        SUM(interactions) OVER w AS window_interactions
    FROM grid
    WINDOW w AS (PARTITION BY category ORDER BY month
                 RANGE BETWEEN INTERVAL '11 months' PRECEDING AND CURRENT ROW)
),
metrics AS (
    SELECT
        month,
        category,
        window_days,
        window_interactions,
        ROUND(window_interactions / (window_days / (365.25 / 12)), 2) AS interactions_per_month
    FROM ttm
)
SELECT
    month,
    category,
    window_days,
    window_interactions,
    interactions_per_month,
    ROUND(interactions_per_month - LAG(interactions_per_month) OVER (
        PARTITION BY category ORDER BY month), 2) AS interactions_change
FROM metrics;
