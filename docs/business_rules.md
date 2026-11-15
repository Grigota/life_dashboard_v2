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
A failed STG version keeps the previous good STG rows.
Every pipeline script exits with code 1 if any file or date fails.

# raw → ctl foreign keys
`raw.transactions.file_run_id` and `raw.fx_rates.api_run_id` should reference
`ctl.pipeline_runs.run_id` via FOREIGN KEY. The truncate order now matters. TRUNCATE ctl.pipeline_runs will fail while any table references it, and adding CASCADE to get around that would wipe raw and stg as well, so for a clean reset, truncate stg and raw first and ctl.pipeline_runs last.

# transactions: sign of Expense amounts
Only Income categories are sign-validated (amount must be positive).
Expense categories may legitimately contain positive amounts, e.g. money lent
out and later repaid, or a refund. These are not data errors and are not
rejected or corrected. Expense totals are therefore computed as a net sum
(SUM of signed amounts, then the sign is flipped so spending is positive), so a
repayment reduces that category's expense instead of counting as income. If repayments
exceed spending in a month, that category's expense is negative for that month.

# mental (deep work)
Source rows are sessions (day, amount in minutes, category), not daily totals.
Valid categories: DE, English, Other (matched case-insensitively, trimmed).
All categories count as deep work. amount must be > 0 (invalid → whole file rejected).
Zero days are not stored. They are derived in the mart from dwh.dim_date: any date
in the tracked period with no rows is a zero day. The tracked period starts at the
first day with data and ends at the last day of the latest month with data (like social).
A file is added only once its month is complete.

# social (interactions)
Source rows are social interactions (day, category), in person or by phone.
One row = one interaction. There is no amount column.
Valid categories: Family, Friends, Other (matched case-insensitively, trimmed).
Unknown category or invalid day → whole file rejected.
Tracking starts in September 2026. social_2026-06.csv is kept in data/social/archive/
and not loaded, because July and August were not tracked and would count as zero.
Tracked period = first day of the first file's month → last day of the latest file's month.
Interactions are sparse, so ending at the last interaction (the deep-work rule) would
inflate the average. A file is added only once its month is complete.

# physical (Apple Health export)
Source: data/physical/apple_health_export/export.xml, the full Health export.
It holds the whole history, so a new export replaces all RAW health rows (full refresh),
detected by the file hash. Monthly routine: export from Health, unzip, replace the folder, run.
RAW keeps steps and body mass records from every source, plus all workouts.
stg.health_source_lookup decides which sources count and from which date:
steps = iPhone ("Konrev v.4") only, because HUAWEI overlapped with it in 2020;
weight = PICOOC only; gym = TraditionalStrengthTraining from Fitness, from 2026-03-01
(earlier sessions were not recorded completely).
An unknown source or workout type rejects the whole export. Add it to the lookup
(used or not) and rerun. A renamed or new iPhone needs a new row too.
The export day is incomplete and is not loaded; the next export brings it in.
Dates are the local date as written in the source.
Validation: date format, units (count, kg, min), steps >= 0, weight 30–250 kg, gym duration > 0.
Days without any step record are left out of the average. Low days (phone in a bag)
are kept as recorded; data is not corrected.
Health data file.csv/.xlsx (the old weight app export) are kept in data/physical/archive/
and not loaded: the same PICOOC history is in the Health export.