-- Before the first load, confirm the grain holds in STG (expect zero rows):
-- SELECT snapshot_date,
--        LOWER(TRIM(REPLACE(raw_category, CHR(160), ''))) AS account,
--        LOWER(TRIM(REPLACE(currency, CHR(160), '')))     AS currency,
--        COUNT(*)
-- FROM stg.snapshots
-- GROUP BY 1, 2, 3
-- HAVING COUNT(*) > 1;

-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_snapshots;

INSERT INTO dwh.fact_snapshots (date_key, capital_category_id, currency_id, amount)
SELECT
    s.snapshot_date,
    cc.capital_category_id,
    cur.currency_id,
    s.amount
FROM stg.snapshots s
LEFT JOIN dwh.dim_capital_category cc
    ON LOWER(TRIM(REPLACE(s.raw_category, CHR(160), ''))) = LOWER(cc.account)
LEFT JOIN dwh.dim_currency cur
    ON LOWER(TRIM(REPLACE(s.currency, CHR(160), ''))) = LOWER(cur.currency_code);
-- LEFT JOINs on purpose: an unmatched account or currency gives a NULL key,
-- which violates NOT NULL and fails loudly instead of dropping the row.

-- Consistency checks:
-- SELECT COUNT(*) FROM stg.snapshots;
-- SELECT COUNT(*) FROM dwh.fact_snapshots;

-- Per-currency totals (expect zero rows). Never sum across currencies, the units differ.
-- SELECT UPPER(TRIM(REPLACE(currency, CHR(160), ''))), SUM(amount) FROM stg.snapshots GROUP BY 1
-- EXCEPT
-- SELECT c.currency_code, SUM(f.amount)
-- FROM dwh.fact_snapshots f
-- JOIN dwh.dim_currency c USING (currency_id) GROUP BY 1;
