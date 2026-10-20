-- Valid deep-work categories. All of them count as deliberate study.
-- Matching against raw values is case-insensitive and trimmed (see validate/load SQL).
CREATE TABLE stg.mental_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL
);

INSERT INTO stg.mental_category_lookup (raw_category, clean_category) VALUES
    ('DE',      'DE'),
    ('English', 'English'),
    ('Other',   'Other');
