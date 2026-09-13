#Commit convention — quick and standard, no need to overthink it: Conventional Commits, type: short description

feat:     new functionality (a script, a table, a view)
fix:      bug fix
docs:     documentation only
chore:    tooling, config, structure — no logic change
refactor: restructuring code without changing behavior
test:     adding or fixing tests

#stg.snapshots
category = 'Currency' → USD, everything else → RUB

#STG layer
A failed load attempt is recorded in ctl.pipeline_runs but never overwrites the existing RAW data for that source — RAW only advances on a successful run.