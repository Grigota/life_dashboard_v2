-- Grain: one row = one month x one display currency.
-- Growth is computed after conversion: last month's capital is valued at last month's rate.
CREATE OR REPLACE VIEW mart.finance_capital_growth AS
WITH monthly AS (
    SELECT s.month, fx.currency, SUM(s.amount_rub * fx.units_per_rub) AS capital
    FROM mart.finance_snapshots_rub s
    JOIN mart.finance_fx_monthly fx USING (month)
    GROUP BY s.month, fx.currency
)
SELECT
    month,
    currency,
    ROUND(capital, 2) AS capital,
    ROUND(capital - LAG(capital) OVER (PARTITION BY currency ORDER BY month), 2) AS capital_growth
FROM monthly;