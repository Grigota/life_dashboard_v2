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
A failed load attempt is recorded in ctl.file_runs but never overwrites the existing RAW data for that source — RAW only advances on a successful run.

#CTL
One open thread for a future session, not tonight: api_run_id vs. file_run_id — right now ctl conceptually needs to track two different kinds of runs (file loads vs. API pulls). Whether that becomes one ctl.pipeline_runs table with a source_type column, or two separate tables, is a real design decision for when you build ctl — flagging it now so it's not forgotten, not something to solve tonight.