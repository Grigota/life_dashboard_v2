WITH file_bounds AS (
    SELECT to_date(substring(:source_file FROM '\d{4}-\d{2}'), 'YYYY-MM') AS month_start
),
checked AS (
    SELECT
        r.social_id,
        r.day,
        r.category,
        cl.clean_category,
        (fb.month_start + INTERVAL '1 month - 1 day')::date AS month_end
    FROM raw.social r
    CROSS JOIN file_bounds fb
    LEFT JOIN stg.social_category_lookup cl
        ON LOWER(TRIM(REPLACE(r.category, CHR(160), ''))) = LOWER(cl.raw_category)
    WHERE r.source_file = :source_file
)
SELECT
    social_id,
    CASE
        WHEN day < 1 OR day > EXTRACT(DAY FROM month_end)
            THEN 'invalid day ' || day || ' for month ending ' || month_end
        WHEN clean_category IS NULL
            THEN 'unknown category: ' || category
    END AS violation
FROM checked
WHERE day < 1
   OR day > EXTRACT(DAY FROM month_end)
   OR clean_category IS NULL;
