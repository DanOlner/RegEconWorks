# Regional GVA across editions: checking the ten cases before reading any accounts

Run 18 November 2026 by Claude Code, at Dan's request. This is step 1 of the case work in [gva_vintages_case_plans.md](gva_vintages_case_plans.md): the checks that need no company accounts, to sharpen or sink each case first.

**In short.** The checks changed the plan a lot:

- **Two cases are explained without any accounts.** Lancashire (case 8) was ONS moving value between two areas inside Lancashire for one edition. Heathrow (case 14) was the business register moving 23,000 air transport jobs from Hillingdon to Hounslow in 2015, with GVA following them.
- **Two cases are one national revision.** Cambridgeshire (case 2) and Wandsworth, Camden and Westminster (cases 3 and 4) are both pharmaceuticals, in the September 2026 edition, which raised UK pharmaceutical GVA by 14–41% a year over 2015–2023. It landed in a handful of places.
- **The airport sign flip (cases 18–22) is national too.** In the April 2023 edition, UK air transport GVA in 2021 was −£2.9 billion; a year later it was +£2.6 billion. Every region flipped. What's left for Luton is narrower: why the East's air transport in 2020 is above 2019.
- **Four cases are sharpened as booking:** small numbers of jobs carrying far more GVA per job than the industry nationally. They are leasing near Bristol, Lambeth wholesale, Milton Keynes motor trades and the Humber refineries.
- **Cheshire West (case 13) looks like a real event:** research jobs fell by three-quarters in 2014, and GVA followed a year later.
- **A pattern to check:** in two cases, ONS's GVA moved a year after the jobs did.

The digging left to do is roughly half what the case plans estimated.

**Update, after the documents step** ([gva_vintages_documents.md](gva_vintages_documents.md)):

- **Pharmaceuticals.** ONS's Blue Book 2025 globalisation review moved pharmaceutical multinationals from research and development into manufacturing.
- **Airports.** The negative 2021 was the provisional year, built from national output growth, in an edition before Blue Book 2023 balanced 2021.
- **Lancashire.** Partly documented: the edition that undid it says ONS cleaned the data used to split values below NUTS2.
- **The one-year lag.** It has a plausible documented route, but no document confirms it. A test across all areas finds it in market industries ([gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md)).
- **Mid and East Antrim.** December 2019's tobacco figures, from the Southampton report, have a documented fix in May 2021.

## What was done

All in this repo, in `code/gva_vintages/` (scripts 01 to 04, with a README). Everything is open data.

- **ONS:** all 15 files of *Regional gross value added (balanced) by industry*, read into one long table. These checks use current prices from the final file of each edition from December 2018, at ITL3, ITL2 and ITL1.
- **Jobs:** BRES employment (employees plus working owners) by SIC division, from Nomis.
  - Local authorities for 2009–2024, summed to the case areas.
  - ITL3 areas for 2015–2024, built from local authorities with ONS's lookups.
  - Great Britain for the comparison.
- **GVA per job:** an area's GVA in an industry, in each edition, divided by BRES jobs in the same area and industry. It's compared with Great Britain's figure for the same industry, year and edition. A multiple of several times says the area's GVA isn't coming from its own workers' output.
- **The finer split:** ITL2 and ITL1 tables carry more detail than ITL3. Pharmaceuticals (SIC 21) are separate from petroleum and chemicals at ITL1; aircraft (30) from cars (29) at ITL2; air transport (51) from land (49) at ITL1. That shows which part of an ITL3 industry moved.

**Caveats.**

- BRES open-access figures are rounded. They count jobs, not full-time equivalents.
- The 2009–2014 and 2015–2024 jobs figures come from different Nomis datasets, so there's a small break at 2015 (0.9% for Great Britain).
- Nomis keeps a separate BRES series for each vintage of local authority boundaries, and they don't agree. The April 2021 series gives different totals for 2015–2019 and has no Scottish figures for 2023–2024. Everything here uses the April 2023 series, which is complete. Built up to ITL3, it matches Nomis's own ITL3 figures to within 0.02% of jobs.
- GVA per job uses workplace jobs and GVA as ONS places it, so it's a test of consistency, not a measure of productivity.

All the numbers below are in `docs/chunks/gva_vintages/outputs/` (`case_jobs.csv`, `case_gva_per_job.csv`, `case_finer_split.csv`, `case_areas.csv`).

## Verdicts

| Case | Before | After the checks | Accounts still needed? |
|---|---|---|---|
| 2 and 3–4. Pharmaceuticals, September 2026 | Two booking cases | One national revision of pharmaceuticals, placed in a few areas | Yes, reframed: fewer firms, a different test |
| 8. Lancashire | Allocation between sites | An ONS allocation slip inside Lancashire, December 2019 only | No |
| 13. Cheshire West research | Real event or re-coding | A real fall in research jobs in 2014; GVA a year later | A small check |
| 14. Heathrow | Allocation between sites | The business register moved 23,000 air jobs in 2015; GVA followed | No |
| 15. Leasing near Bristol | Booking | Sharpened: GVA per job 5–10 times the industry's | Yes |
| 18–22. Luton and airports | Airline losses | The 2021 sign flip is national. Left for Luton: 2020 above 2019 | Yes, much smaller |
| 23. Lambeth wholesale | Trading margins | Sharpened: 12–16 times the industry's GVA per job since 2012 | Yes |
| 24. Milton Keynes motor trades | Importers' margins | Sharpened: 7–10 times, cut to 3–4 times in one edition | Yes |
| 26. Humber refineries | Refining margins | Sharpened: it's petroleum and chemicals, not pharmaceuticals | Yes |

## Cases 2, 3 and 4. Pharmaceuticals in the September 2026 edition

**It's all pharmaceuticals.** At ITL1, the September 2026 edition against April 2025, summed over 2015–2023 (£ million):

| Region | Pharmaceuticals (21) | Petroleum and chemicals (19–20) | Rubber, plastics, minerals (22–23) |
|---|---|---|---|
| United Kingdom | +38,349 | −2,368 | +1,366 |
| East | +16,185 | −293 | +157 |
| London | +10,504 | −40 | +4 |
| North West | +6,920 | −375 | +325 |
| North East | +2,359 | −288 | +57 |
| Every other region | between −345 and +1,133 | | |

- **It's a national revision, not a move between places.** UK pharmaceutical GVA rose from £15.7 billion to £21.7 billion for 2021 (+38%), and from £11.7 billion to £14.8 billion for 2015 (+26%). The rise is 19–41% in every year from 2015 to 2022, and 14% in 2023.
- **It landed in a few ITL3 areas.** Over 2015–2023: Cambridgeshire +£14.2 billion, Cheshire East +£6.1 billion, Westminster and City of London +£4.1 billion, Camden +£3.5 billion, Durham +£2.9 billion, Wandsworth +£2.8 billion, West Sussex (South West) +£2.5 billion, and the two Hertfordshire areas +£1.9 billion.
- **In London, the three boroughs are nearly all of it.** Wandsworth, Camden, and Westminster and the City account for most of London's pharmaceutical revision in every year, and nearly all of it in the big years (2020: £2,173 million of £2,275 million; 2022: £3,093 million of £3,150 million).
- **No pharmaceutical jobs appeared.** Cambridgeshire has 500–1,200 pharmaceutical jobs throughout, with no step. The three London boroughs have a few hundred between them. Cambridgeshire's growth is in research (10,500 jobs in 2009 to 20,400 in 2024) and head offices (4,200 to 11,350 in 2023).
- **GVA per job.** Cambridgeshire's petroleum, chemicals and pharmaceuticals went from about Great Britain's level to 2.3–4.1 times it. In Wandsworth and Camden in 2020–2022 it's 24–32 times; in Westminster and the City, 15–37 times.
- **Research was cut where pharmaceuticals rose, in London only.** Research and advertising in Westminster and the City fell by £1,141 million for 2022 and £982 million for 2023 in the same edition, and in Camden by about £400 million. That looks like units moved from research into pharmaceutical manufacturing, as Southampton's BRES showed a unit move from research to tobacco. In Cambridgeshire, research rose too, so there it's new value, not moved value.

**What this changes.**

- One question replaces two: what did the September 2026 edition (probably carrying Blue Book 2025) change in pharmaceuticals, and why did it land where it did? That's first a job for the documents step.
- The areas that gained look like the UK sites of the two large UK-based drug companies (my reading, unchecked): Cambridge and Macclesfield (Cheshire East) for AstraZeneca; central London, Barnard Castle (Durham), Worthing (West Sussex) and Hertfordshire for GSK. Wandsworth doesn't fit either, and is unexplained.
- An earlier worry in the case plans, that GSK's move of its head office to Camden came too late for a step from 2015, is weaker than it looked. Southampton showed that a revision rewrites history: April 2024 lifted Southampton back to 2015.
- **The accounts test, reframed.** Are the groups' UK companies' GVA large enough to carry the revised levels, and do their years match? The candidates are AstraZeneca UK and MedImmune, and GSK's UK companies (Glaxo Operations UK, GlaxoSmithKline UK, SmithKline Beecham, GSK Research & Development). The sweep of 89 Westminster companies is dropped.

## Case 8. East and Mid Lancashire, machinery and transport equipment

**An allocation slip inside Lancashire, not a firm's story.**

- **Lancashire's total didn't swing.** Aircraft (SIC 30) for the whole of Lancashire is about the same in December 2019 and May 2021: £2,031 million against £2,005 million for 2005, £1,728 million against £1,630 million for 2015. Only the split between Lancashire's areas changed, then changed back.
- **The jobs say where the aircraft work is.** Mid Lancashire has 10,000–17,000 aircraft jobs; East Lancashire 2,600–3,400.
- **GVA per job shows the slip.** In December 2019, East Lancashire's machinery and transport GVA was £204,000–285,000 a job (2.3–4.4 times Great Britain's) and Mid Lancashire's £10,000–63,000 (0.2–0.7 times). In the editions either side, both are close to Great Britain's.
- **Blackpool's other manufacturing** has the same signature in the same edition: five to six times Great Britain's GVA per job in 2009–2011, normal in every other edition.

**What this changes.** No accounts are needed. This goes in the report as a worked example of an ONS allocation error, caught by jobs data. The December 2019 documents may say what happened.

## Case 13. Cheshire West and Chester, research and development

**A real fall in research jobs, with GVA a year behind.**

| | 2011 | 2012 | 2013 | 2014 | 2015 | 2016 |
|---|---|---|---|---|---|---|
| Research jobs (SIC 72) | 1,250 | 1,000 | 900 | 225 | 175 | 225 |
| GVA, research and advertising, £m (latest edition) | 627 | 594 | 552 | 548 | 26 | 24 |

- Jobs fell in 2014; GVA fell in 2015. Every edition agrees.
- Before the fall, GVA per job was already 3–5 times Great Britain's research figure. In 2014, with the jobs gone and the GVA not, it's about 10 times.
- For Cheshire as a whole, research and advertising fell by only about £150 million in 2015, against Cheshire West's £520 million (latest edition). So some of the value stayed in Cheshire, or was replaced.
- Business support jobs (SIC 82) in Cheshire West jumped from 1,500 to 5,000 in 2014 and 12,000 in 2015, then fell back to 3,000–4,500. Unexplained.

**What this changes.** A real closure or move fits, in 2013–2014. The Shell Research lead (Thornton) still fits, unchecked. The dig shrinks to Shell Research Limited's accounts for 2011–2016 (about five sets), plus a news search.

## Case 14. Hounslow and Richmond; Harrow and Hillingdon, transport

**The business register moved the jobs; GVA followed.**

| Air transport jobs (SIC 51) | 2013 | 2014 | 2015 | 2016 |
|---|---|---|---|---|
| Hillingdon | 32,000 | 33,000 | 10,000 | 8,000 |
| Hounslow | 1,500 | 2,000 | 24,000 | 28,000 |

- About 23,000 air transport jobs moved from one borough to the other in BRES between 2014 and 2015. Heathrow straddles the border.
- ONS's GVA followed, mostly a year later. Hounslow and Richmond: £559 million (2014), £882 million (2015), £1,889 million (2016). Harrow and Hillingdon: £2,033 million, £2,048 million, £1,306 million. Every edition agrees.
- In 2015, with the jobs moved but most of the GVA not, Harrow and Hillingdon's GVA per job is 2.3 times Great Britain's and Hounslow's 0.5 times. By 2016 both are close to it.

**A separate change.** The December 2018 edition had London's air transport £1.5–2.1 billion a year higher than every later edition (2014: £4,063 million, against £1,922 million now).

**What this changes.** No accounts are needed. The question is why the register moved the jobs. Most likely it re-recorded an airline's workplaces (British Airways is registered in Hillingdon), but that's for the register, not accounts.

## Case 15. Bath & North East Somerset and South Gloucestershire, rental and leasing

**Sharpened: a lot of GVA on few jobs.**

- Rental and leasing jobs: 1,250–3,450 a year.
- GVA rose from £210–320 million a year in 2009–2011 to £645 million in 2012 and £3,845 million in 2024.
- GVA per job: £500,000–1.7 million from 2012 on, 5–10 times Great Britain's for the same industry. Leasing is capital-heavy everywhere, and this is measured against the industry, so the area holds far more leased assets per worker than the industry does nationally.
- The step from 2011 to 2012 is in every edition.

**What this changes.** The dig stays, with the same candidates (ALD Automotive, Motability Operations). Read from 2010, for the step.

## Cases 18–22. Luton and the airport areas

**The 2021 sign flip was national.** UK air transport (SIC 51) GVA, £ million:

| Edition | 2019 | 2020 | 2021 | 2022 |
|---|---|---|---|---|
| April 2023 | 5,632 | 2,186 | −2,867 | |
| April 2024 | 5,596 | 2,766 | 2,571 | 5,809 |
| April 2025 | 5,596 | 2,776 | 2,585 | 3,608 |
| September 2026 | 5,596 | 2,773 | 2,436 | 3,480 |

- Every region's air transport in 2021 is negative in the April 2023 edition and positive in April 2024 (East −307 to +654; South East −506 to +513; North West −228 to +96).
- In the April 2023 edition, each region's 2021 figure is between −1.2 and −1.5 times its own 2020 figure (North East −111 against 86; London −1,081 against 840). So the negative national total was shared out much as 2020's was, not estimated afresh for each region. 2021 was that edition's provisional year, made by applying national output growth (see [gva_vintages_documents.md](gva_vintages_documents.md)).
- So Luton's, Gatwick's, Heathrow's and Manchester's negatives were one national change, not something about their firms. 2022's drift (£5.8 billion, then £3.6 billion) is national too.

**What's left for Luton.**

- In the April 2024 and later editions, the East's air transport GVA for 2020 (£660 million) is above 2019's (£574 million). No other region's is: the South East's 2020 is a third of its 2019, the North West's two-fifths. The same edition tripled the East's 2020 (from £211 million) and more than doubled Scotland's (from £149 million to £388 million).
- Luton's air transport jobs are flat, about 3,500.
- GVA per job in Luton's transport industries in 2020–2021 is 2.4–3.1 times Great Britain's, against 1.4–1.5 before.
- Tour operators (SIC 79) in Bedfordshire and Hertfordshire for 2022: £311 million, then £297 million, then £459 million.

**What this changes.** The national flip goes to the documents step. The dig narrows to easyJet Airline Company, TUI Airways and Wizz Air UK for financial years 2019–2022 (about 12 sets), and TUI UK and easyJet Holidays for 2021–2024 (about 8 sets). The question: did the Luton airlines' value hold up in 2020 as ONS's figures say?

## Case 23. Lambeth, wholesale

**Sharpened: a small workforce carrying a trading margin, for a decade.**

- Wholesale jobs in Lambeth: 2,000–2,500 in every year from 2012.
- GVA per job: £470,000–1.36 million. That's 12–16 times Great Britain's in 2012–2019, 7 times in 2020–2021, and 15.7 times in 2022 in the latest edition.
- For Inner London East as a whole, wholesale for 2022 went from £4,372 million to £5,208 million to £7,013 million in three editions. Lambeth is about half of the area's wholesale.

**What this changes.** The dig stays, with Shell's trading companies at the Shell Centre, and should cover 2012–2024, not just 2018–2024. The long-run level is as much the test as 2022.

## Case 24. Milton Keynes, motor trades

**Sharpened: importers' head offices, with one edition out of line.**

- Motor trades jobs: 4,500–6,000.
- GVA per job: 7–10 times Great Britain's in 2015–2019. The April 2024 edition cut 2021–2022 to 3.1–3.8 times; April 2025 put 2022 back to 7 times.
- The whole of Berkshire, Buckinghamshire and Oxfordshire shows the same swings (2021: £2,809 million, then £1,470 million; 2022: £1,410 million, then £3,367 million). Milton Keynes is two-thirds of it.

**What this changes.** The dig stays. It can be narrowed to Volkswagen Group UK and Mercedes-Benz UK for 2015–2024 (about 20 sets), adding the others only if those two don't account for the level.

## Case 26. North and North East Lincolnshire, petroleum and chemicals

**Sharpened: it's petroleum and chemicals.**

- For Yorkshire and the Humber, petroleum and chemicals (SIC 19–20) in 2022 went from £3,878 million to £2,825 million to £2,282 million over three editions. Pharmaceuticals and plastics barely moved.
- Refinery jobs (SIC 19) in the area: 900–1,800, with no trend. Chemicals jobs fell from about 2,000 to 1,050.
- GVA per job in 2021–2022 was 3.0–3.4 times Great Britain's in the April 2024 edition, and 1.8–2.5 times in the latest.

**What this changes.** The dig stays as planned (Phillips 66, Prax Lindsey). Jobs are flat, so it's margins, and the accounts can say which edition's 2022 they support.

## A pattern to check: GVA a year behind jobs

In two cases, ONS's GVA moved about a year after the jobs did.

- Cheshire West: research jobs fell in 2014; research GVA fell in 2015.
- Heathrow: jobs moved in 2015; most of the GVA moved in 2016.

That would fit ONS sharing out GVA with a lagged measure of where a firm's employment is.

**Checked across all areas since** ([gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md)). It holds in market industries, partly. Where GVA follows a jobs step, about 43% of the move shows in the step year, against about 72% if value tracked when work moved. In public services it's on time. So the transition-year GVA per job figures above (Cheshire West 2014, Harrow and Hillingdon 2015) are partly an artefact of the lag.

## The revised dig

| Case | Companies | Years | Sets of accounts, roughly |
|---|---|---|---|
| Pharmaceuticals (2, 3, 4) | AstraZeneca UK, MedImmune, four GSK companies | 2014–2024 | 65 |
| 13. Cheshire West | Shell Research | 2011–2016 | 5 |
| 15. Leasing | ALD Automotive, Motability Operations, Ford Fleet Management | 2010–2024 | 35 |
| 18–22. Luton | easyJet, TUI Airways, Wizz Air UK; TUI UK, easyJet Holidays | 2019–2024 | 20 |
| 23. Lambeth | Three Shell trading companies | 2012–2024 | 39 |
| 24. Milton Keynes | Volkswagen Group UK, Mercedes-Benz UK | 2015–2024 | 20 |
| 26. Humber | Phillips 66, Prax Lindsey | 2017–2024 | 15 |
| **All** | **22 companies** | | **about 200** |

- That's about 200 sets against about 560 in the case plans: about 3.5 hours of machine time at the Southampton rates, less in two passes.
- **Measured, 19 November 2026.** The second pass read every year for each company that turned out to trade at a size that matters, and three new leads were added, so the dig grew to 293 sets. It read in under two hours of machine time over four runs. Downloads weren't timed. An earlier version of this list gave "working time" in days; that wasn't measured, so it's gone.
- Cases 8 and 14 move to the report as examples that jobs data settles on its own.

## Next

1. ~~The documents step for three national questions, then the one-year lag.~~ Done: [gva_vintages_documents.md](gva_vintages_documents.md).
2. ~~Then the dig, starting with the pharmaceuticals companies.~~ Pharmaceuticals done, 19 November 2026: [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md). The size fits only if research counts as output; the timing doesn't fit either firm. The other cases were done the same day: [gva_vintages_case_others.md](gva_vintages_case_others.md). Honda's closure in Swindon checks out cleanly, Luton's 2020 fits the older editions, and the booking cases' firms are a minority of their areas' GVA.
