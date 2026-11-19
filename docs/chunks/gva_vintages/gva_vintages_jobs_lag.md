# Regional GVA across editions: does GVA follow jobs a year late?

Run 18 November 2026 by Claude Code, at Dan's request. Two of the case checks ([gva_vintages_case_checks.md](gva_vintages_case_checks.md)) showed ONS's GVA moving about a year after BRES jobs did: research in Cheshire West, and air transport at Heathrow. This tests whether that holds across every area and industry. Code: `code/gva_vintages/11_jobs_lag.R`.

**In short.**

- **Yes, partly, in market industries.** Where an area's GVA follows a step in its jobs, about 43% of the move shows in the year of the step (95% interval 35–47%). If ONS placed value using that year's employment, all of it would; if value tracked when the work actually moved, about 72%. For big steps (jobs doubling or halving, 1,000 or more) it's 32%, and two-thirds of those that moved at all moved mostly the year after.
- **Not in public services.** There, 69% shows in the step year, as expected. ONS places public-sector GVA by BRES employees directly, so this is a check that the test works.
- **It's in every edition,** from December 2018 to September 2026, so later revisions don't remove it.
- **A rough reading:** in market industries, something like a third to a half of the value placed by employment is placed with employment a year old, more for big moves. That fits the documented method: survey data for a firm are shared between its sites by employment on the business register, which BRES updates. ONS doesn't document the timing.
- **What it means for the rest of the work:** GVA per job is distorted in the year a firm's jobs move, so transition-year spikes like Cheshire West's 2014 and Heathrow's 2015 are partly artefacts. The search should allow a one-year offset when matching GVA to jobs, and to events such as closures.

A report showing what this does to GVA per job, with maps, and whether two- or three-year averages remove it: [gva_vintages_lag_illusion.html](gva_vintages_lag_illusion.html) (from `gva_vintages_lag_illusion.qmd`, data from `code/gva_vintages/12_lag_illusion.R`).

## Why timing gives a test

BRES counts jobs at a point in September. GVA covers a calendar year. Suppose a firm moves work from one area to another, and BRES first counts it at the new place in September of year t. The move happened at some point in the twelve months before.

- If ONS shared out year t's value using September t's employment, year t would show all of the move.
- If value tracked when the work actually moved, year t would show on average 72% of it and year t+1 the rest. (The move is before 1 January a quarter of the time, so all of year t is at the new place; otherwise year t is split.)
- If ONS used the previous year's employment, year t would show none of it and year t+1 all of it.

So for each jobs step, the share of the GVA move already made in the step year says which is happening. Anything well below 72% means some value is placed late.

## What was done

- **GVA:** current prices at ITL3, from the April 2024 edition, the last on 2021 areas, for 2009–2021. 2022 was that edition's provisional year and is left out.
- **Jobs:** BRES employment by ITL3 area and industry, built from local authorities (`03_bres.R`). 2009–2015 come from the older Nomis dataset, with councils merged since 2019 mapped to their successors. 2015–2024 come from the newer one. Year-on-year changes are always taken within one dataset.
- **Areas:** 162 ITL3 areas in Great Britain. BRES doesn't cover Northern Ireland. West and East Cumbria are combined, and five Scottish areas whose councils straddle ITL3 borders are left out.
- **Industries:** the 46 most detailed industries in the ITL3 table (households left out).
- **Shares, not levels.** Each area's share of an industry's GVA, and its share of the industry's jobs, across the same areas. National growth and national revisions drop out. A cell counts in a year's change if it has at least 200 jobs and £10 million in both years.

Two tests:

1. **Regression.** The change in an area's log GVA share in year t, on the change in its log jobs share in year t+1 (a placebo), year t and year t−1. Industry-by-year fixed effects; standard errors clustered by area; changes capped at ±1.5 in logs.
2. **Clean steps.** The area's jobs share rises or falls by half or more between t−1 and t, by at least 500 jobs, and moves by less than 20% in the year before and the year after. For each step, the GVA share's path from t−1, as a fraction of the jobs step.

## Results

### Regression

| | Jobs change, year after (placebo) | Same year | Year before | Cells |
|---|---|---|---|---|
| All industries, 2011–2021 | 0.053 (0.004) | 0.130 (0.005) | 0.122 (0.005) | 71,850 |
| Without 2020–2021 | 0.051 | 0.129 | 0.125 | 58,800 |
| Older jobs dataset only, 2011–2015 | 0.047 | 0.125 | 0.117 | 32,456 |
| Newer jobs dataset only, 2016–2021 | 0.059 | 0.135 | 0.127 | 39,394 |
| Manufacturing | 0.087 | 0.131 | 0.127 | 11,998 |
| Market services | 0.046 | 0.131 | 0.122 | 42,951 |
| Construction | 0.046 | 0.097 | 0.105 | 5,168 |
| Public services | 0.044 | 0.251 | 0.153 | 8,852 |
| Each edition, December 2018 to September 2026 | 0.039 to 0.053 | 0.126 to 0.182 | 0.119 to 0.170 | |

Standard errors in brackets for the first row; all are in `outputs/jobs_lag_regressions.csv`.

- GVA responds about as much to last year's jobs change as to this year's. If value tracked when work moved, the same-year response would be about two and a half times the year-before one (0.69 against 0.28 of the full effect, from the timing above). Using each year's own September count, there'd be no year-before response at all. Equal responses fit somewhere between a third and a half of value being placed with year-old employment, depending on which of those the rest follows.
- Public services respond mainly in the same year (0.25 against 0.15), as their direct use of BRES predicts.
- The response is small overall (about a quarter of the jobs change), because many BRES changes are noise or reclassifications that don't carry GVA with them. That doesn't affect the timing comparison.
- The placebo (next year's jobs) isn't zero. Areas' fortunes trend, so this year's GVA change goes with next year's jobs change a little. The year-before effect is more than twice the year-after one, so the trend doesn't explain the lag.
- Adding the change two years before gives 0.081 for that year. So some value follows even more slowly.

### Clean steps

483 clean steps in 147 areas, 2011–2020. The GVA share's path as a fraction of the jobs step (medians):

| | Steps | Year before the step | Step year | Year after | Two years after |
|---|---|---|---|---|---|
| Jobs down | 262 | −0.01 | 0.09 | 0.28 | 0.32 |
| Jobs up | 221 | −0.02 | 0.09 | 0.22 | 0.28 |

- In about 37% of steps GVA hardly moved: under a quarter of the jobs step by the year after. Many BRES steps are register changes that don't move GVA.
- Where GVA did follow (at least a quarter of the step, in the same direction, by the year after), the share of that move already made in the step year:

| | Steps | Share in the step year | 95% interval |
|---|---|---|---|
| Expected if value tracked when work moved | | 0.72 | |
| Expected if placed by each year's own September count | | 1.00 | |
| Expected if placed by the previous year's count | | 0 | |
| All | 241 | 0.44 | 0.36–0.51 |
| Public services | 19 | 0.69 | 0.52–0.96 |
| Everything else | 222 | 0.43 | 0.35–0.47 |
| Manufacturing | 36 | 0.47 | 0.36–0.58 |
| Market services | 161 | 0.41 | 0.34–0.49 |
| Jobs doubling or halving, 1,000+ | 44 | 0.32 | 0.23–0.43 |

Medians, with bootstrap intervals (`outputs/jobs_lag_same_year_share.csv`).

- Outside public services, the step-year share is well below 0.72, and the gap is bigger for bigger steps.
- Counting steps instead: of the 306 where GVA moved at all, 53% moved mostly in the year after, which on its own isn't significant (p = 0.28). Of the 46 big steps where GVA moved, 31 moved mostly the year after (p = 0.026). So it's a partial lag, mixed with value that moves on time, not a clean one-year shift.

### The largest steps

| Area | Industry | Year | Jobs before | Jobs after | GVA share move, step year | Year after |
|---|---|---|---|---|---|---|
| Hounslow and Richmond | Transport (49–51) | 2015 | 7,315 | 30,355 | 0.30 | 0.81 |
| Solihull | Services to buildings (81) | 2018 | 4,000 | 27,000 | 0.46 | 0.80 |
| Harrow and Hillingdon | Transport (49–51) | 2015 | 37,570 | 16,085 | 0.05 | 0.61 |
| Tower Hamlets | Insurance (65–66) | 2011 | 17,250 | 34,000 | 0.27 | 0.24 |
| Camden and City of London | Warehousing (52) | 2011 | 12,900 | 4,750 | 0.30 | 0.63 |
| Tower Hamlets | Legal and accounting (69) | 2014 | 12,000 | 20,000 | 0.04 | 0.41 |
| Dudley | Services to buildings (81) | 2018 | 8,000 | 1,000 | 0.28 | 1.00 |
| West Northamptonshire | Employment agencies (78–80) | 2012 | 17,110 | 10,950 | 0.22 | 0.68 |

Fractions of the jobs step (in logs): 1 means GVA moved as much as jobs. Heathrow (the first and third rows) comes out as the test should. Every step is in `outputs/jobs_lag_events.csv`.

## What it means

- **For GVA per job.** In the year a firm's jobs move, part of its GVA stays behind for a year. GVA per job then spikes in the area the jobs left and dips in the one they went to. Cheshire West's "10 times Great Britain's" research GVA per job in 2014, and Harrow and Hillingdon's 2.3 times in 2015, are partly this.
- **For the search (step 3).** When scoring GVA against jobs, allow a one-year offset. When dating a real event (a closure or an opening) from GVA, expect GVA to show it partly a year late.
- **For the cases.** The Companies House test for each case should compare a firm's figures with ONS's for the same year and the year after.
- **For the documents.** This is consistent with the documented method: the Annual Business Survey shares a firm's data between its sites by employment on the business register, and BRES updates the register. The timing isn't documented. Self-employment income is the one source ONS says is a year behind (gva_vintages_documents.md, q19), and it's too small to cause this.

## Caveats

- BRES open-access figures are rounded and carry sampling noise. Noise weakens all the responses but shouldn't bias the timing towards a lag.
- Many BRES steps are reclassifications on the register, not real moves. Where GVA doesn't follow at all, the step drops out of the timing comparison.
- The 72% benchmark assumes moves happen evenly through the year before BRES counts them, and that GVA accrues evenly through the year. Neither is exact, but for on-time placement to look like this, moves would have to bunch in the autumn just before the count.
- The "third to a half" reading treats value as placed either on time or with year-old employment. Other components (income from different sources, hand adjustments, balancing) move on their own timetables.
- One geography (2021 ITL3 areas) for the main test. Each edition gives the same answer, including April 2025 and September 2026 on 2025 areas (2017–2022 and 2017–2023).

## Files

- `code/gva_vintages/11_jobs_lag.R`: the tests. `03_bres.R` now also builds ITL3 jobs for 2009–2015 (`local/gva_vintages/bres_itl3_2009_2015.parquet`).
- `docs/chunks/gva_vintages/outputs/jobs_lag_regressions.csv`: every regression.
- `outputs/jobs_lag_events.csv`: every clean step with its GVA path.
- `outputs/jobs_lag_same_year_share.csv`: the step-year shares with intervals.
