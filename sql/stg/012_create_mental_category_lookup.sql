-- Valid deep-work categories. All of them count as deliberate study.
-- Matching against raw values is case-insensitive and trimmed (see validate/load SQL).
CREATE TABLE IF NOT EXISTS stg.mental_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL
);

-- Upsert: rerunning updates rows edited here; rows removed from this file stay in the table.
INSERT INTO stg.mental_category_lookup (raw_category, clean_category) VALUES
    ('DE',      'DE'),
    ('English', 'English'),
    ('Other',   'Other')
ON CONFLICT (raw_category) DO UPDATE SET
    clean_category = EXCLUDED.clean_category;
