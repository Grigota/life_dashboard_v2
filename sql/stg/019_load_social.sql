DELETE FROM stg.social WHERE source_file = :source_file;

INSERT INTO stg.social
    (raw_social_id, interaction_date, raw_category, clean_category, source_file, file_run_id)
SELECT
    r.social_id,
    (to_date(substring(r.source_file FROM '\d{4}-\d{2}'), 'YYYY-MM') + (r.day - 1) * INTERVAL '1 day')::date,
    r.category,
    cl.clean_category,
    r.source_file,
    :file_run_id
FROM raw.social r
JOIN stg.social_category_lookup cl
    ON LOWER(TRIM(REPLACE(r.category, CHR(160), ''))) = LOWER(cl.raw_category)
WHERE r.source_file = :source_file;
