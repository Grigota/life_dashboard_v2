-- Full refresh from STG. Run both statements in one transaction
-- (BEGIN; ... COMMIT; in DBeaver, engine.begin() from Python later),
-- so a failed INSERT rolls the TRUNCATE back.
TRUNCATE dwh.fact_transactions;

INSERT INTO dwh.fact_transactions (date_key, category_id, amount)
SELECT
    st.transaction_date,
    dc.category_id,
    st.amount
FROM stg.transactions st
LEFT JOIN dwh.dim_transaction_category dc
    ON dc.category = st.clean_category;
-- LEFT JOIN on purpose: an unmatched category gives category_id = NULL,
-- which violates NOT NULL and fails loudly. An inner JOIN would drop the row silently.

-- Consistency checks (both should show identical numbers):
-- SELECT COUNT(*), SUM(amount) FROM stg.transactions;
-- SELECT COUNT(*), SUM(amount) FROM dwh.fact_transactions;

-- Per-category comparison (expect zero rows):
-- SELECT clean_category, SUM(amount) FROM stg.transactions GROUP BY 1
-- EXCEPT
-- SELECT dc.category, SUM(f.amount)
-- FROM dwh.fact_transactions f
-- JOIN dwh.dim_transaction_category dc USING (category_id) GROUP BY 1;
