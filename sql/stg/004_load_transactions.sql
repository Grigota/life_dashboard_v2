DELETE FROM stg.transactions WHERE source_file = :source_file;

INSERT INTO stg.transactions
    (raw_transaction_id, transaction_date, amount, raw_category, clean_category, flow_type, source_file, file_run_id)
SELECT
    r.transaction_id,
    (to_date(substring(r.source_file FROM '\d{4}-\d{2}'), 'YYYY-MM') + (r.day - 1) * INTERVAL '1 day')::date,
    r.amount,
    r.category,
    cl.clean_category,
    cl.flow_type,
    r.source_file,
    :file_run_id
FROM raw.transactions r
JOIN stg.transactions_category_lookup cl ON LOWER(TRIM(REPLACE(r.category, CHR(160), ''))) = LOWER(cl.raw_category)
WHERE r.source_file = :source_file;