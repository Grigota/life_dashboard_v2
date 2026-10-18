-- Grain: one row = one month x one display currency (RUB, USD, EUR).
-- units_per_rub: multiply an amount in RUB by this to get the amount in that currency.
-- Uses the latest FX date on or before the end of the month (as-of), so months
-- without their own rate (e.g. the current one) fall back to the previous rate.
CREATE OR REPLACE VIEW mart.finance_fx_monthly AS
WITH months AS (
    SELECT d.month_start AS month
    FROM dwh.fact_transactions f
    JOIN dwh.dim_date d ON d.date_key = f.date_key
    UNION
    SELECT d.month_start
    FROM dwh.fact_snapshots s
    JOIN dwh.dim_date d ON d.date_key = s.date_key
),
rub AS (
    SELECT currency_id FROM dwh.dim_currency WHERE currency_code = 'RUB'
)
SELECT
    m.month,
    cur.currency_code                    AS currency,
    x.rate_to_usd / r.rate_to_usd        AS units_per_rub
FROM months m
CROSS JOIN rub
CROSS JOIN LATERAL (
    SELECT date_key
    FROM dwh.fact_fx_rates
    WHERE currency_id = rub.currency_id
      AND date_key <= (m.month + INTERVAL '1 month - 1 day')::date
    ORDER BY date_key DESC
    LIMIT 1
) last_rate
JOIN dwh.dim_currency cur ON cur.currency_code IN ('RUB', 'USD', 'EUR')
JOIN dwh.fact_fx_rates x ON x.date_key = last_rate.date_key AND x.currency_id = cur.currency_id
JOIN dwh.fact_fx_rates r ON r.date_key = last_rate.date_key AND r.currency_id = rub.currency_id;