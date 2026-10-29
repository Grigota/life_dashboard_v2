-- Grain: one row = one day's total steps (iPhone only, see stg.health_source_lookup).
-- Health stores steps in short intervals that mean nothing on their own, so the
-- warehouse keeps the daily total. Days without any step record are not stored and
-- are left out of the averages (no record = not tracked, not "zero steps").
CREATE TABLE IF NOT EXISTS dwh.fact_daily_steps (
    daily_steps_id  SERIAL PRIMARY KEY,
    date_key        DATE    NOT NULL UNIQUE REFERENCES dwh.dim_date (date_key),   -- enforces the grain
    steps           NUMERIC NOT NULL CHECK (steps >= 0)
);
