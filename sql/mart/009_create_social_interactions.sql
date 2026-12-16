-- Grain: one row = one month x one category (Family, Friends, Other).
-- The metric is that month's own number of interactions (no trailing window), and
-- interactions_change = this month's count minus the previous month's count.
--
-- Tracked period: whole months, from the first day of the first month with data to the
-- last day of the latest month with data. A monthly file is only added once its month
-- is complete, so every tracked month is a full month and the counts are comparable.
-- A month inside the period without interactions counts as zero.
--
-- Every category appears in every tracked month (0 when there were no interactions),
-- so the change always compares against the previous calendar month.

-- Columns changed (window_* removed), and CREATE OR REPLACE cannot drop view columns,
-- so the view is dropped first. CASCADE also drops mart.public_kpis, which is recreated
-- by 011_create_public_kpis.sql.
DROP VIEW IF EXISTS mart.social_interactions CASCADE;

CREATE VIEW mart.social_interactions AS
WITH bounds AS (
    SELECT
        DATE_TRUNC('month', MIN(date_key))::date                                AS first_day,
        (DATE_TRUNC('month', MAX(date_key)) + INTERVAL '1 month - 1 day')::date AS last_day
    FROM dwh.fact_social_interactions
),
months AS (
    SELECT DISTINCT d.month_start AS month
    FROM dwh.dim_date d
    CROSS JOIN bounds b
    WHERE d.date_key BETWEEN b.first_day AND b.last_day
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
        c.category,
        COALESCE(n.interactions, 0) AS interactions
    FROM months m
    CROSS JOIN dwh.dim_social_category c
    LEFT JOIN counts n
        ON n.month = m.month AND n.social_category_id = c.social_category_id
)
SELECT
    month,
    category,
    interactions,
    interactions - LAG(interactions) OVER (PARTITION BY category ORDER BY month) AS interactions_change
FROM grid;
