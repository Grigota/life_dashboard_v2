CREATE TABLE IF NOT EXISTS dwh.dim_capital_category (
    capital_category_id  SERIAL PRIMARY KEY,
    account              TEXT NOT NULL UNIQUE,   -- Athame, Blackguard, Cash, ...
    capital_group        TEXT NOT NULL           -- Deposits, Savings, Currency, Emergency, Broker
);

INSERT INTO dwh.dim_capital_category (account, capital_group)
SELECT raw_category, clean_category
FROM stg.snapshot_category_lookup
ON CONFLICT (account) DO UPDATE
SET capital_group = EXCLUDED.capital_group;

-- Check: expect 11 rows
-- SELECT * FROM dwh.dim_capital_category ORDER BY capital_category_id;