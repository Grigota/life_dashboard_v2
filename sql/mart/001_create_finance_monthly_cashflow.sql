-- Grain: one row = one calendar month.
CREATE OR REPLACE VIEW mart.finance_monthly_cashflow AS
SELECT
    d.month_start                                                           AS month,
    COALESCE(SUM(f.amount) FILTER (WHERE c.flow_type = 'Income'), 0)        AS income,
    ABS(COALESCE(SUM(f.amount) FILTER (WHERE c.flow_type = 'Expense'), 0))  AS expenses,
    SUM(f.amount)                                                           AS cashflow
FROM dwh.fact_transactions f
JOIN dwh.dim_date d ON d.date_key = f.date_key
JOIN dwh.dim_transaction_category c USING (category_id)
GROUP BY d.month_start;

ALTER VIEW mart.finance_monthly_cashflow RENAME TO finance_cashflow_rub;