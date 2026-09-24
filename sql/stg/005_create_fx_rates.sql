CREATE TABLE stg.fx_rates (
    fx_rate_id     SERIAL PRIMARY KEY,
    raw_fx_rate_id INTEGER REFERENCES raw.fx_rates(fx_rate_id) ON DELETE CASCADE,
    rate_date      DATE NOT NULL,
    currency       TEXT NOT NULL,
    rate_to_usd    NUMERIC NOT NULL,  -- units of `currency` per 1 USD
    loaded_at      TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE (rate_date, currency)
);