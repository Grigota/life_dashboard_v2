-- Grain: one row = one FX-rate observation for one currency on one date.
CREATE TABLE IF NOT EXISTS dwh.fact_fx_rates (
    fx_rate_id   SERIAL PRIMARY KEY,
    date_key     DATE    NOT NULL REFERENCES dwh.dim_date (date_key),
    currency_id  INTEGER NOT NULL REFERENCES dwh.dim_currency (currency_id),
    rate_to_usd  NUMERIC NOT NULL CHECK (rate_to_usd > 0),   -- units of currency per 1 USD, as in STG
    UNIQUE (date_key, currency_id)                           -- enforces the grain
);
