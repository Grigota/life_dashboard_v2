CREATE TABLE IF NOT EXISTS dwh.dim_date (
    date_key      DATE PRIMARY KEY,
    year          SMALLINT NOT NULL,
    quarter       SMALLINT NOT NULL,
    month         SMALLINT NOT NULL,
    month_start   DATE     NOT NULL,   -- first day of the month; grouping key for MoM metrics
    day_of_month  SMALLINT NOT NULL,
    day_of_week   SMALLINT NOT NULL,   -- ISO: 1 = Monday ... 7 = Sunday
    iso_week      SMALLINT NOT NULL
);

-- Generated, not loaded from STG. Safe to rerun: existing dates are skipped.
-- Starts in 2020 because the Health export has steps from 2020 and weight from 2023.
INSERT INTO dwh.dim_date
    (date_key, year, quarter, month, month_start, day_of_month, day_of_week, iso_week)
SELECT
    d::date,
    EXTRACT(YEAR    FROM d),
    EXTRACT(QUARTER FROM d),
    EXTRACT(MONTH   FROM d),
    DATE_TRUNC('month', d)::date,
    EXTRACT(DAY     FROM d),
    EXTRACT(ISODOW  FROM d),
    EXTRACT(WEEK    FROM d)
FROM generate_series('2020-01-01'::date, '2030-12-31'::date, INTERVAL '1 day') AS d
ON CONFLICT (date_key) DO NOTHING;

-- Check: expect 4018 rows (11 years, 2020, 2024 and 2028 are leap years)
-- SELECT COUNT(*), MIN(date_key), MAX(date_key) FROM dwh.dim_date;
