-- Grain: one row = one gym session (strength training workout in Health).
-- Several sessions can share a date, so there is no UNIQUE constraint.
-- Days without a session are not stored: the mart derives them from dwh.dim_date,
-- using the tracked period in dwh.dim_physical_metric.
CREATE TABLE IF NOT EXISTS dwh.fact_gym_sessions (
    gym_session_id    SERIAL PRIMARY KEY,
    date_key          DATE    NOT NULL REFERENCES dwh.dim_date (date_key),
    duration_minutes  NUMERIC NOT NULL CHECK (duration_minutes > 0)
);

CREATE INDEX IF NOT EXISTS idx_fact_gym_sessions_date ON dwh.fact_gym_sessions (date_key);
