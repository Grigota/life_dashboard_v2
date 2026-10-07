WITH file_bounds AS (
    SELECT to_date(substring(:source_file FROM '\d{4}-\d{2}'), 'YYYY-MM') AS month_start
),
checked AS (
    SELECT
        r.snapshot_id,
        r.day,
        r.amount,
        r.category,
        r.currency,
        scl.clean_category,
        fx.rate_date,
        (fb.month_start + INTERVAL '1 month - 1 day')::date AS month_end
    FROM raw.snapshots r
    CROSS JOIN file_bounds fb
    LEFT JOIN stg.snapshot_category_lookup scl
        ON LOWER(TRIM(REPLACE(r.category, CHR(160), ''))) = LOWER(scl.raw_category)
    LEFT JOIN stg.fx_rates fx
        ON LOWER(TRIM(REPLACE(r.currency, CHR(160), ''))) = LOWER(fx.currency)
        AND fx.rate_date = (fb.month_start + (r.day - 1) * INTERVAL '1 day')::date
    WHERE r.source_file = :source_file
)
SELECT
    snapshot_id,
    CASE
        WHEN day < 1 OR day > EXTRACT(DAY FROM month_end)
            THEN 'invalid day ' || day || ' for month ending ' || month_end
        WHEN clean_category IS NULL
            THEN 'unknown category: ' || category
        WHEN amount < 0
            THEN 'negative snapshot amount: ' || amount
        WHEN rate_date IS NULL
            THEN 'no fx rate for currency ' || currency || ' on snapshot date'
    END AS violation
FROM checked
WHERE day < 1
   OR day > EXTRACT(DAY FROM month_end)
   OR clean_category IS NULL
   OR amount < 0
   OR rate_date IS NULL;