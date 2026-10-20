# Commit convention — quick and standard, no need to overthink it: Conventional Commits, type: short description
feat:     new functionality (a script, a table, a view)
fix:      bug fix
docs:     documentation only
chore:    tooling, config, structure — no logic change
refactor: restructuring code without changing behavior
test:     adding or fixing tests

# stg.snapshots
category = 'Currency' → USD, everything else → RUB

# STG layer
A failed load attempt is recorded in ctl.pipeline_runs but never overwrites the existing RAW data for that source — RAW only advances on a successful run.

# raw → ctl foreign keys
`raw.transactions.file_run_id` and `raw.fx_rates.api_run_id` should reference
`ctl.pipeline_runs.run_id` via FOREIGN KEY. The truncate order now matters. TRUNCATE ctl.pipeline_runs will fail while any table references it, and adding CASCADE to get around that would wipe raw and stg as well, so for a clean reset, truncate stg and raw first and ctl.pipeline_runs last.

# transactions: sign of Expense amounts
Only Income categories are sign-validated (amount must be positive).
Expense categories may legitimately contain positive amounts, e.g. money lent
out and later repaid, or a refund. These are not data errors and are not
rejected or corrected. Expense totals are therefore computed as a net sum
(SUM of signed amounts, then ABS), so a repayment reduces that category's
expense instead of counting as income.

# mental (deep work)
Source rows are sessions (day, amount in minutes, category), not daily totals.
Valid categories: DE, English, Other (matched case-insensitively, trimmed).
All categories count as deep work. amount must be > 0 (invalid → whole file rejected).
Zero days are not stored. They are derived in the mart from dwh.dim_date: any date
in the tracked period with no rows is a zero day. The tracked period starts at the
first day with data and ends at the last day with a row in the latest file.