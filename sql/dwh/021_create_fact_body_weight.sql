-- Grain: one row = one weigh-in (PICOOC scale only, see stg.health_source_lookup).
-- Several weigh-ins can share a date; the mart averages each day first, then the days.
CREATE TABLE IF NOT EXISTS dwh.fact_body_weight (
    weigh_in_id  SERIAL PRIMARY KEY,
    date_key     DATE      NOT NULL REFERENCES dwh.dim_date (date_key),
    measured_at  TIMESTAMP NOT NULL,   -- local time as written in the source
    weight_kg    NUMERIC   NOT NULL CHECK (weight_kg > 0)
);

CREATE INDEX IF NOT EXISTS idx_fact_body_weight_date ON dwh.fact_body_weight (date_key);
