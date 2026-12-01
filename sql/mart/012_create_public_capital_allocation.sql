-- Grain: one row = one month x one capital group. Shares only, no amounts:
-- public data for the public summary dashboard (see 011_create_public_kpis.sql).
-- Shares are the same in every display currency, so the RUB rows are used.
CREATE OR REPLACE VIEW mart.public_capital_allocation AS
SELECT
    month,
    capital_group,
    share_pct,
    share_change
FROM mart.finance_capital_allocation
WHERE currency = 'RUB';
