DELETE FROM stg.snapshots WHERE source_file = :source_file;

INSERT INTO stg.snapshots
    (raw_snapshot_id, snapshot_date, amount, raw_category, clean_category, currency, source_file, file_run_id)
SELECT
    r.snapshot_id,
    (to_date(substring(r.source_file FROM '\d{4}-\d{2}'), 'YYYY-MM') + (r.day - 1) * INTERVAL '1 day')::date,
    r.amount,
    r.category,
    scl.clean_category,
    r.currency,
    r.source_file,
    :file_run_id
FROM raw.snapshots r
JOIN stg.snapshot_category_lookup scl
    ON LOWER(TRIM(REPLACE(r.category, CHR(160), ''))) = LOWER(scl.raw_category)
WHERE r.source_file = :source_file;