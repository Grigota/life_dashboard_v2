-- Grain: one row = one month x one display currency.
CREATE OR REPLACE VIEW mart.finance_monthly_cashflow AS
SELECT
    c.month,
    fx.currency,
    ROUND(c.income   * fx.units_per_rub, 2) AS income,
    ROUND(c.expenses * fx.units_per_rub, 2) AS expenses,
    ROUND(c.cashflow * fx.units_per_rub, 2) AS cashflow
FROM mart.finance_cashflow_rub c
JOIN mart.finance_fx_monthly fx USING (month);