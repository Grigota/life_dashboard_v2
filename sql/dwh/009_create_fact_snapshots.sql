-- Grain: one row = one account balance, in one currency, on one snapshot date.
CREATE TABLE IF NOT EXISTS dwh.fact_snapshots (
    snapshot_id          SERIAL PRIMARY KEY,
    date_key             DATE    NOT NULL REFERENCES dwh.dim_date (date_key),
    capital_category_id  INTEGER NOT NULL REFERENCES dwh.dim_capital_category (capital_category_id),
    currency_id          INTEGER NOT NULL REFERENCES dwh.dim_currency (currency_id),
    amount               NUMERIC NOT NULL CHECK (amount >= 0),   -- original currency; zero is a valid balance
    UNIQUE (date_key, capital_category_id, currency_id)          -- enforces the grain
);

CREATE INDEX IF NOT EXISTS idx_fact_snapshots_category ON dwh.fact_snapshots (capital_category_id);
