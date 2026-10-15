-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_fx_rates;

INSERT INTO dwh.fact_fx_rates (date_key, currency_id, rate_to_usd)
SELECT
    fx.rate_date,
    dc.currency_id,
    fx.rate_to_usd
FROM stg.fx_rates fx
LEFT JOIN dwh.dim_currency dc
    ON dc.currency_code = fx.currency;
-- LEFT JOIN on purpose: an unmatched currency gives currency_id = NULL
-- and the load fails loudly instead of dropping the row.

-- Consistency checks (both should show identical numbers):
-- SELECT COUNT(*), SUM(rate_to_usd) FROM stg.fx_rates;
-- SELECT COUNT(*), SUM(rate_to_usd) FROM dwh.fact_fx_rates;
--
-- Sanity: every USD row should be exactly 1
-- SELECT f.date_key, f.rate_to_usd
-- FROM dwh.fact_fx_rates f
-- JOIN dwh.dim_currency c USING (currency_id)
-- WHERE c.currency_code = 'USD'
-- ORDER BY date_key;
