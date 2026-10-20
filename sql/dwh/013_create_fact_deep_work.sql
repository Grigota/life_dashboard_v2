-- Grain: one row = one study session (one source row), in minutes, on one date.
-- Sessions are not unique per date + category, so there is no UNIQUE constraint here.
-- Zero days are not stored: the mart derives them from dwh.dim_date.
CREATE TABLE IF NOT EXISTS dwh.fact_deep_work (
    deep_work_id        SERIAL PRIMARY KEY,
    date_key            DATE    NOT NULL REFERENCES dwh.dim_date (date_key),
    mental_category_id  INTEGER NOT NULL REFERENCES dwh.dim_mental_category (mental_category_id),
    minutes             NUMERIC NOT NULL CHECK (minutes > 0)
);

CREATE INDEX IF NOT EXISTS idx_fact_deep_work_date     ON dwh.fact_deep_work (date_key);
CREATE INDEX IF NOT EXISTS idx_fact_deep_work_category ON dwh.fact_deep_work (mental_category_id);
