DELETE FROM stg.fx_rates WHERE rate_date = :rate_date;

INSERT INTO stg.fx_rates (raw_fx_rate_id, rate_date, currency, rate_to_usd)
SELECT
    fx_rate_id,
    date,
    SUBSTRING(currency_pair FROM 4),
    rate
FROM raw.fx_rates
WHERE date = :rate_date;

-- synthetic USD row: the API never quotes USD against itself,
-- but a USD-denominated snapshot still needs something to join against
INSERT INTO stg.fx_rates (raw_fx_rate_id, rate_date, currency, rate_to_usd)
VALUES (NULL, :rate_date, 'USD', 1);