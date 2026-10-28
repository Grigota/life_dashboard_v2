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
Gym - annual average / month
Steps - annual average / day
Weight - last month average
Deep work - trailing 12 months, average hours / week
Active days - trailing 12 months, average active days / week
Active day - trailing 12 months, average hours / active day

Mental health definitions (mart.mental_deep_work):
- Deep work = all deliberate study sessions, categories DE, English and Other.
- Tracked period = from the first day with data to the last day with a row in the latest file.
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