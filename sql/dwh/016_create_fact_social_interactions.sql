-- Grain: one row = one social interaction (in person or a phone call), on one date.
-- Factless fact table: there is no measure column, the mart counts rows.
-- Several interactions can share a date and category, so there is no UNIQUE constraint.
-- Days without interactions are not stored: the mart derives them from dwh.dim_date.
CREATE TABLE IF NOT EXISTS dwh.fact_social_interactions (
    interaction_id      SERIAL PRIMARY KEY,
    date_key            DATE    NOT NULL REFERENCES dwh.dim_date (date_key),
    social_category_id  INTEGER NOT NULL REFERENCES dwh.dim_social_category (social_category_id)
);

CREATE INDEX IF NOT EXISTS idx_fact_social_date     ON dwh.fact_social_interactions (date_key);
CREATE INDEX IF NOT EXISTS idx_fact_social_category ON dwh.fact_social_interactions (social_category_id);
