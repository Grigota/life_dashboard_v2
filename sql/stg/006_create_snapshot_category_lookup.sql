CREATE TABLE stg.snapshot_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL
);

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
    ('Msc',         'Broker');