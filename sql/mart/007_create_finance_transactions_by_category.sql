-- Grain: one row = one month x one display currency x one transaction category.
-- Both Income and Expense categories; filter on flow_type.
-- Totals are net sums of signed amounts, per the business rules. Expense totals are
-- shown with the sign flipped (spending is positive), so a month where repayments or
-- refunds exceed spending in a category shows a negative expense, not a positive one.
-- Every category appears in every month (0 when unused), so monthly_change
-- always compares against the previous calendar month.
CREATE OR REPLACE VIEW mart.finance_transactions_by_category AS
WITH monthly AS (
    SELECT d.month_start AS month, f.category_id, SUM(f.amount) AS total_rub
    FROM dwh.fact_transactions f
    JOIN dwh.dim_date d ON d.date_key = f.date_key
    GROUP BY d.month_start, f.category_id
),
grid AS (
    SELECT fx.month, fx.currency, fx.units_per_rub,
           c.category_id, c.category, c.flow_type
    FROM mart.finance_fx_monthly fx
    CROSS JOIN dwh.dim_transaction_category c
),
amounts AS (
    SELECT
        g.month, g.currency, g.flow_type, g.category,
        CASE WHEN g.flow_type = 'Expense' THEN -COALESCE(m.total_rub, 0)
             ELSE COALESCE(m.total_rub, 0)
        END * g.units_per_rub AS total_amount
    FROM grid g
    LEFT JOIN monthly m ON m.month = g.month AND m.category_id = g.category_id
)
SELECT
    month,
    currency,
    flow_type,
    category,
    ROUND(total_amount, 2) AS total_amount,
    ROUND(total_amount - LAG(total_amount) OVER (
        PARTITION BY currency, category ORDER BY month), 2) AS monthly_change
FROM amounts;