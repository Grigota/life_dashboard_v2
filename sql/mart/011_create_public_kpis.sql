-- Grain: one row = one month. The 12 headline metrics of the public summary dashboard.
--
-- Privacy by design: this view (with public_capital_allocation) is the ONLY data the
-- public Tableau workbook uses, because Tableau Public uploads the workbook's data and
-- anyone may download it. So it holds rates, counts and percentages only, never money
-- amounts. tests/mart/mart_test_public.py checks the column list.
--
-- Every metric comes unchanged from its pillar's mart view (same definitions as
-- docs/metrics.md). Months run from the first month of any pillar to the last; a metric is
-- NULL in months its pillar was not tracked.
--
-- Metric windows:
--   * Finance: savings rate is trailing 12 months (unchanged); capital growth is the month's
--     growth in USD, as % of the previous month's capital.
--   * Social, physical and mental: the month's own value and its change vs the previous
--     month (no trailing window). The latest row is the "last month result".
--   * Column names are kept as they were so the Tableau workbook and the privacy test
--     keep working; family_per_month etc. are now the month's interaction count.
CREATE OR REPLACE VIEW mart.public_kpis AS
WITH social AS (
    SELECT
        month,
        MAX(interactions)        FILTER (WHERE category = 'Family')  AS family_per_month,
        MAX(interactions_change) FILTER (WHERE category = 'Family')  AS family_change,
        MAX(interactions)        FILTER (WHERE category = 'Friends') AS friends_per_month,
        MAX(interactions_change) FILTER (WHERE category = 'Friends') AS friends_change,
        MAX(interactions)        FILTER (WHERE category = 'Other')   AS other_per_month,
        MAX(interactions_change) FILTER (WHERE category = 'Other')   AS other_change
    FROM mart.social_interactions
    GROUP BY month
),
capital AS (
    SELECT month, capital_growth_pct
    FROM mart.finance_capital_growth
    WHERE currency = 'USD'
),
months AS (
    SELECT month FROM mart.finance_savings_rate
    UNION SELECT month FROM capital
    UNION SELECT month FROM social
    UNION SELECT month FROM mart.physical_health
    UNION SELECT month FROM mart.mental_deep_work
)
SELECT
    m.month,
    -- 1. Financial
    sr.savings_rate,
    sr.rolling_rate_shift AS savings_rate_change,
    c.capital_growth_pct,
    -- 2. Social (interactions in the month, change vs previous month)
    s.family_per_month,
    s.family_change,
    s.friends_per_month,
    s.friends_change,
    s.other_per_month,
    s.other_change,
    -- 3. Physical (the month's own value)
    ph.gym_sessions_per_month,
    ph.gym_sessions_change,
    ph.steps_per_day,
    ph.steps_per_day_change,
    ph.weight_kg,
    ph.weight_change,
    -- 4. Mental (the month's own value)
    md.deep_work_hours_per_week,
    md.deep_work_change,
    md.active_days_per_week,
    md.active_days_change,
    md.hours_per_active_day,
    md.hours_per_active_day_change
FROM months m
LEFT JOIN mart.finance_savings_rate sr USING (month)
LEFT JOIN capital                   c  USING (month)
LEFT JOIN social                    s  USING (month)
LEFT JOIN mart.physical_health      ph USING (month)
LEFT JOIN mart.mental_deep_work     md USING (month);
