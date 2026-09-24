WITH file_bounds AS (
    SELECT to_date(substring(:source_file FROM '\d{4}-\d{2}'), 'YYYY-MM') AS month_start
),
checked AS (
    SELECT
        r.transaction_id,
        r.day,
        r.amount,
        r.category,
        cl.flow_type,
        (fb.month_start + INTERVAL '1 month - 1 day')::date AS month_end
    FROM raw.transactions r
    CROSS JOIN file_bounds fb
    LEFT JOIN stg.transactions_category_lookup cl ON LOWER(TRIM(REPLACE(r.category, CHR(160), ''))) = LOWER(cl.raw_category)
    WHERE r.source_file = :source_file
)
SELECT
    transaction_id,
    CASE
        WHEN day < 1 OR day > EXTRACT(DAY FROM month_end)
            THEN 'invalid day ' || day || ' for month ending ' || month_end
        WHEN flow_type IS NULL
            THEN 'unknown category: ' || category
        WHEN amount = 0
            THEN 'amount is zero'
        WHEN flow_type = 'Income' AND amount <= 0
            THEN 'Income category (' || category || ') has non-positive amount: ' || amount
    END AS violation
FROM checked
WHERE day < 1
   OR day > EXTRACT(DAY FROM month_end)
   OR flow_type IS NULL
   OR amount = 0
   OR (flow_type = 'Income' AND amount <= 0);