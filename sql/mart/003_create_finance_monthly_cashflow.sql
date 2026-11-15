-- Grain: one row = one month x one display currency.
-- Aggregated in RUB (the currency of the source data), then converted per month.
CREATE OR REPLACE VIEW mart.finance_monthly_cashflow AS
WITH base AS (
    SELECT
        d.month_start AS month,
        COALESCE(SUM(f.amount) FILTER (WHERE c.flow_type = 'Income'), 0)       AS income,
        -COALESCE(SUM(f.amount) FILTER (WHERE c.flow_type = 'Expense'), 0)     AS expenses,   -- sign flipped: spending is positive
        SUM(f.amount)                                                          AS cashflow
    FROM dwh.fact_transactions f
    JOIN dwh.dim_date d ON d.date_key = f.date_key
    JOIN dwh.dim_transaction_category c USING (category_id)
    GROUP BY d.month_start
)
SELECT
    b.month,
    fx.currency,
    ROUND(b.income   * fx.units_per_rub, 2) AS income,
    ROUND(b.expenses * fx.units_per_rub, 2) AS expenses,
    ROUND(b.cashflow * fx.units_per_rub, 2) AS cashflow
FROM base b
JOIN mart.finance_fx_monthly fx USING (month);