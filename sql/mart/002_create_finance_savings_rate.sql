-- Grain: one row = one month. Savings rate is measured over the trailing 12 months
-- ending in that month, so one expensive month moves it only slightly.
CREATE OR REPLACE VIEW mart.finance_savings_rate AS
WITH ttm AS (
    SELECT
        month,
        SUM(cashflow) OVER w AS ttm_cashflow,
        SUM(income)   OVER w AS ttm_income
    FROM mart.finance_monthly_cashflow
    WINDOW w AS (ORDER BY month RANGE BETWEEN INTERVAL '11 months' PRECEDING AND CURRENT ROW)
),
rates AS (
    SELECT
        month,
        ROUND(100.0 * ttm_cashflow / NULLIF(ttm_income, 0), 2) AS savings_rate
    FROM ttm
)
SELECT
    month,
    savings_rate,
    ROUND(savings_rate - LAG(savings_rate) OVER (ORDER BY month), 2) AS rolling_rate_shift
FROM rates;