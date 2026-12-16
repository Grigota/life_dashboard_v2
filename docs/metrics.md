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
Family - latest month, interactions in the month
Friends - latest month, interactions in the month
Others - latest month, interactions in the month
Gym - latest month, sessions / month
Steps - latest month, average steps / day
Weight - latest month, average of daily averages
Deep work - latest month, hours / week
Active days - latest month, active days / week
Active day - latest month, hours / active day
 
General rule:
- Finance flows (savings rate, in vs out) = trailing 12 months.
- Social, physical and mental metrics = the latest month and its change vs the previous
  month (no trailing window).
- States (capital, weight) = the latest month only.
 
Mental health definitions (mart.mental_deep_work):
- Deep work = all deliberate study sessions, categories DE, English and Other.
- Tracked period = from the first day with data to the last day of the latest month with data. 
  A month file is added only once the month is complete.
- Zero day = a date inside the tracked period with no session. Zero days are not stored;
  the mart derives them from dwh.dim_date.
- Active day = a date with total minutes > 0.
- Every metric is the value of one calendar month. The first month can be partial (tracking
  starts mid-month), so averages divide by the days actually tracked in that month
  (tracked_days).
- Deep work h/week = month minutes / 60 / (tracked_days / 7)
- Active days / week = month active days / (tracked_days / 7)
- Active day h/day = month minutes / 60 / month active days (ratio of sums)
- MoM change = this month's value minus last month's value.
 
Social health definitions (mart.social_interactions):
- Interaction = any social contact, in person or by phone. One source row = one interaction.
- Categories: Family, Friends, Other. Each is measured separately.
- Tracked period = whole months, from the first day of the first month with data to the
  last day of the latest month with data. A month inside it without interactions counts
  as zero. Tracking starts in September 2026 (July and August were not tracked).
- Interactions = number of interactions in the month. Every tracked month is a full month
  (a file is added only once its month is complete), so months are comparable.
- MoM change = this month's count minus last month's count.
 
Physical health definitions (mart.physical_health):
- Source: Apple Health export. Steps from the iPhone only, weight from the PICOOC scale
  only, gym = strength training workouts only (see stg.health_source_lookup).
- Tracked period per metric: from tracked_from (gym: 2026-03-01) or the first record,
  to the day before the export (the export day is incomplete).
- Every metric is the value of one calendar month. The latest month is partial until the
  next export, which is why steps and gym are averages over the days tracked.
- Steps / day = month steps / month days with step records. Days without any step
  record are not tracked and are left out (not counted as zero steps).
- Gym sessions / month = month sessions / (month tracked days / 30.4375). Every day in
  the gym period counts, so days without a session are zero. Dividing by the tracked days
  keeps the partial latest month and 28- vs 31-day months comparable
  (30.4375 = 365.25 / 12, the average month length).
- Weight = average of the month's daily averages, so each day counts once however many
  weigh-ins it has.
- MoM change = this month's value minus last month's value.