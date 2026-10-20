CREATE TABLE IF NOT EXISTS dwh.dim_mental_category (
    mental_category_id  SERIAL PRIMARY KEY,
    category            TEXT NOT NULL UNIQUE   -- DE, English, Other
);

-- Source: the STG lookup (all valid categories, not just the ones used so far).
-- Upsert on the natural key so existing ids never change.
INSERT INTO dwh.dim_mental_category (category)
SELECT DISTINCT clean_category
FROM stg.mental_category_lookup
ON CONFLICT (category) DO NOTHING;

-- Check: expect 3 rows
-- SELECT * FROM dwh.dim_mental_category ORDER BY mental_category_id;
