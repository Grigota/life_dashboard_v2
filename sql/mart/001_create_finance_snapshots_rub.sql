-- Grain: one row = one account balance on one snapshot date, converted to RUB.
-- rate_to_usd = units of currency per 1 USD, so: amount_rub = amount / rate_X * rate_RUB
CREATE OR REPLACE VIEW mart.finance_snapshots_rub AS
SELECT
    s.date_key                          AS snapshot_date,
    d.month_start                       AS month,
    cc.account,
    cc.capital_group,
    cur.currency_code,
    s.amount,
    s.amount / fx.rate_to_usd * rub.rate_to_usd AS amount_rub
FROM dwh.fact_snapshots s
JOIN dwh.dim_date             d       ON d.date_key = s.date_key
JOIN dwh.dim_capital_category cc      ON cc.capital_category_id = s.capital_category_id
JOIN dwh.dim_currency         cur     ON cur.currency_id = s.currency_id
JOIN dwh.fact_fx_rates        fx      ON fx.date_key = s.date_key AND fx.currency_id = s.currency_id
JOIN dwh.dim_currency         rub_cur ON rub_cur.currency_code = 'RUB'
JOIN dwh.fact_fx_rates        rub     ON rub.date_key = s.date_key AND rub.currency_id = rub_cur.currency_id;