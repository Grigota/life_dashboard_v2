WITH checked AS (
    SELECT
        fx_rate_id,
        currency_pair,
        rate,
        SUBSTRING(currency_pair FROM 4) AS currency
    FROM raw.fx_rates
    WHERE date = :rate_date
)
SELECT
    fx_rate_id,
    CASE
        WHEN currency_pair NOT LIKE 'USD%'
            THEN 'currency_pair not USD-pivoted: ' || currency_pair
        WHEN LENGTH(SUBSTRING(currency_pair FROM 4)) != 3
            THEN 'unexpected currency code length: ' || currency_pair
        WHEN rate <= 0
            THEN 'non-positive rate for ' || currency_pair || ': ' || rate
    END AS violation
FROM checked
WHERE currency_pair NOT LIKE 'USD%'
   OR LENGTH(currency) != 3
   OR rate <= 0;