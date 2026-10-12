-- Grain: one row = one financial transaction.
CREATE TABLE IF NOT EXISTS dwh.fact_transactions (
    transaction_id  SERIAL PRIMARY KEY,
    date_key        DATE    NOT NULL REFERENCES dwh.dim_date (date_key),
    category_id     INTEGER NOT NULL REFERENCES dwh.dim_transaction_category (category_id),
    amount          NUMERIC NOT NULL    -- signed, as in STG; flow_type comes from the category dimension
);

CREATE INDEX IF NOT EXISTS idx_fact_transactions_date     ON dwh.fact_transactions (date_key);
CREATE INDEX IF NOT EXISTS idx_fact_transactions_category ON dwh.fact_transactions (category_id);
