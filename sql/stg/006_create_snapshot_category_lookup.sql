CREATE TABLE IF NOT EXISTS stg.snapshot_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL
);

-- Upsert: rerunning updates rows edited here; rows removed from this file stay in the table.
INSERT INTO stg.snapshot_category_lookup (raw_category, clean_category) VALUES
    ('Athame',      'Deposits'),
    ('Blackguard',  'Deposits'),
    ('Confessor',   'Deposits'),
    ('Doombringer', 'Deposits'),
    ('Hierophant',  'Deposits'),
    ('Justicar',    'Deposits'),
    ('Cash',        'Savings'),
    ('Savings',     'Savings'),
    ('Currency',    'Currency'),
    ('Emergency',   'Emergency'),
    ('Msc',         'Broker')
ON CONFLICT (raw_category) DO UPDATE SET
    clean_category = EXCLUDED.clean_category;
