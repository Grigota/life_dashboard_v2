-- Valid social interaction categories (in person or by phone).
-- Matching against raw values is case-insensitive and trimmed (see validate/load SQL).
CREATE TABLE IF NOT EXISTS stg.social_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL
);

-- Upsert: rerunning updates rows edited here; rows removed from this file stay in the table.
INSERT INTO stg.social_category_lookup (raw_category, clean_category) VALUES
    ('Family',  'Family'),
    ('Friends', 'Friends'),
    ('Other',   'Other')
ON CONFLICT (raw_category) DO UPDATE SET
    clean_category = EXCLUDED.clean_category;
