-- Grain: one row = one month x one display currency x one capital group.
-- Shares are computed in RUB (the base currency of the snapshots). They are identical
-- in every display currency because all groups are converted at the same monthly rate.
CREATE OR REPLACE VIEW mart.finance_capital_allocation AS
WITH by_group AS (
    SELECT month, capital_group, SUM(amount_rub) AS capital_rub
    FROM mart.finance_snapshots_rub
    GROUP BY month, capital_group
),
grid AS (
    SELECT m.month, g.capital_group, COALESCE(b.capital_rub, 0) AS capital_rub
    FROM (SELECT DISTINCT month FROM by_group) m
    CROSS JOIN (SELECT DISTINCT capital_group FROM dwh.dim_capital_category) g
    LEFT JOIN by_group b
        ON b.month = m.month AND b.capital_group = g.capital_group
),
shares AS (
    SELECT
        month,
        capital_group,
        capital_rub,
        100.0 * capital_rub / NULLIF(SUM(capital_rub) OVER (PARTITION BY month), 0) AS share
    FROM grid
)
SELECT
    sh.month,
    fx.currency,
    sh.capital_group,
    ROUND(sh.capital_rub * fx.units_per_rub, 2) AS capital,
    ROUND(sh.share, 2)                          AS share_pct,
    ROUND(sh.share - LAG(sh.share) OVER (
        PARTITION BY fx.currency, sh.capital_group ORDER BY sh.month), 2) AS share_change
FROM shares sh
JOIN mart.finance_fx_monthly fx USING (month);