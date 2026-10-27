-- Valid social interaction categories (in person or by phone).
-- Matching against raw values is case-insensitive and trimmed (see validate/load SQL).
CREATE TABLE stg.social_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL
);

INSERT INTO stg.social_category_lookup (raw_category, clean_category) VALUES
    ('Family',  'Family'),
    ('Friends', 'Friends'),
    ('Other',   'Other');
