CREATE TABLE IF NOT EXISTS stg.transactions_category_lookup (
    raw_category   TEXT PRIMARY KEY,
    clean_category TEXT NOT NULL,
    flow_type      TEXT NOT NULL  -- 'Income' or 'Expense'
);

-- Upsert: rerunning updates rows edited here; rows removed from this file stay in the table.
INSERT INTO stg.transactions_category_lookup (raw_category, clean_category, flow_type) VALUES
    ('Capex',       'Planned',    'Expense'),
    ('Groceries',   'Groceries',  'Expense'),
    ('Community',   'Community',  'Expense'),
    ('Bills',       'Bills',      'Expense'),
    ('Health',      'Health',     'Expense'),
    ('Field Mice',  'Unplanned',  'Expense'),
    ('Taxes',       'Taxes',      'Expense'),
    ('Wage',        'Wage',       'Income'),
    ('Interest',    'Interest',   'Income'),
    ('Extra',       'Extra',      'Income')
ON CONFLICT (raw_category) DO UPDATE SET
    clean_category = EXCLUDED.clean_category,
    flow_type      = EXCLUDED.flow_type;
