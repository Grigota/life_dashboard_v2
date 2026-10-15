CREATE TABLE IF NOT EXISTS dwh.dim_currency (
    currency_id    SERIAL PRIMARY KEY,
    currency_code  TEXT NOT NULL UNIQUE
);

-- Source: every currency that has an FX rate in STG (includes the synthetic USD row).
-- Upsert on the natural key so existing currency_ids never change.
INSERT INTO dwh.dim_currency (currency_code)
SELECT DISTINCT currency
FROM stg.fx_rates
ON CONFLICT (currency_code) DO NOTHING;

-- Check: expect 4 (USD, EUR, RUB, AED) if the API returned every requested currency
-- SELECT * FROM dwh.dim_currency ORDER BY currency_id;
