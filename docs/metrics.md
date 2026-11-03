Path life_dashboard/docs/metrics.md
Public dashboard metrics with examples

1. Financial health
Savings rate: 50% +-MoM
Capital growth: +100$
In vs Out: income vs expenses chart

2. Social health
Family: 10 +-MoM
Friends: 10 +-MoM
Others: 10 +-MoM

3. Physical health
Gym: 4 +-MoM
Steps: 10k +-MoM
Weight: 70kg +-MoM

4. Mental health
Deep work: 11.44h/week +-MoM
Active days: 5.2/week +-MoM
Active day: 2.2h/day +-MoM

KPI instructions:
Savings rate - trailing 12 months
Capital growth - current month
In vs Out - last 12 months
Family - trailing 12 months, average interactions / month
Friends - trailing 12 months, average interactions / month
Others - trailing 12 months, average interactions / month
Gym - trailing 12 months, average sessions / month
Steps - trailing 12 months, average steps / day
Weight - latest month, average of daily averages
Deep work - trailing 12 months, average hours / week
Active days - trailing 12 months, average active days / week
Active day - trailing 12 months, average hours / active day

General rule:
- Flows (savings, deep work, interactions, gym, steps) = trailing 12 months.
- States (capital, weight) = the latest month only.

Mental health definitions (mart.mental_deep_work):
- Deep work = all deliberate study sessions, categories DE, English and Other.
- Tracked period = from the first day with data to the last day of the latest month with data. 
  A month file is added only once the month is complete.
- Zero day = a date inside the tracked period with no session. Zero days are not stored;
  the mart derives them from dwh.dim_date.
- Active day = a date with total minutes > 0.
- Window = the trailing 12 months ending in the reported month. Until 12 months of data
  exist, the window starts at the first tracked day. Averages divide by the days actually
  in the window (window_days), never by a fixed 52 weeks.
- Deep work h/week = window minutes / 60 / (window_days / 7)
- Active days / week = window active days / (window_days / 7)
- Active day h/day = window minutes / 60 / window active days (ratio of sums)
- MoM change = this month's trailing value minus last month's trailing value
  (same approach as the savings rate shift).

Social health definitions (mart.social_interactions):
- Interaction = any social contact, in person or by phone. One source row = one interaction.
- Categories: Family, Friends, Other. Each is measured separately.
- Tracked period = whole months, from the first day of the first month with data to the
  last day of the latest month with data. A month inside it without interactions counts
  as zero. Tracking starts in September 2026 (July and August were not tracked).
- Window = the trailing 12 months ending in the reported month. Until 12 months of data
  exist, the window starts at the first tracked day. Averages divide by the days actually
  in the window (window_days).
- Interactions / month = window interactions / (window_days / 30.4375)
  (30.4375 = 365.25 / 12, the average month length)
- MoM change = this month's trailing value minus last month's trailing value.

Physical health definitions (mart.physical_health):
- Source: Apple Health export. Steps from the iPhone only, weight from the PICOOC scale
  only, gym = strength training workouts only (see stg.health_source_lookup).
- Tracked period per metric: from tracked_from (gym: 2026-03-01) or the first record,
  to the day before the export (the export day is incomplete).
- Steps / day = window steps / window days with step records. Days without any step
  record are not tracked and are left out (not counted as zero steps).
- Gym sessions / month = window sessions / (window tracked days / 30.4375). Every day in
  the gym period counts, so days without a session are zero.
- Weight = average of the month's daily averages, so each day counts once however many
  weigh-ins it has.
- Window = the trailing 12 months ending in the reported month (gym and steps).
- MoM change = this month's value minus last month's value.