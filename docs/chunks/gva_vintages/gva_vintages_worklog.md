# GVA vintages work log

A dated record of the work on regional GVA across editions: what was asked, what was done, the decisions and why, the bugs and dead ends, and what is still open. Written by Claude Code on 23 November 2026, from the session's transcript and the documents' own dates. Dan's own notes would go in a separate journal.

The plan, with its status, is [gva_vintages_plan.md](gva_vintages_plan.md). What each script does is in [code/gva_vintages/README.md](../../../code/gva_vintages/README.md), and for the company accounts work in companieshouseopen's `analysis/gva_vintage_cases/README.md`.

All of the work so far happened in one Claude Code session, from 18 to 23 November 2026.

- **Conversation:** not exported yet. Export with `scripts/export_all_convos.py` and add the link here.
- **Models:** the plan, the case list and the case plans say Claude Fable 5.2. The lag illusion report and the work from 19 November were Claude Opus 5.5.
- **Commits:** "ONS GVA curiosities" (4893537, 19 November, made by Dan): the code, the write-ups and the outputs up to that afternoon. Nothing since is committed.
- **Private pages** (claude.ai, private until shared):
  - the lag illusion report (18 November);
  - [the pharmaceuticals case](https://claude.ai/artifact/DPL6sbY8EULc4JpFqQwLqd) (19 November, updated 23 November);
  - [the other cases](https://claude.ai/artifact/Ar3PC4Sda9ZAUk8MmE3yV2) (19 November, updated 23 November).

## 18 November 2026

### What was asked, in order

1. Make a plan for a new chunk from the Southampton report's idea: places where ONS's regional GVA changed a lot between editions.
2. Add a better geography check: R code that compares borders directly, improving Dan's `intersect_makelookup()`, which had gone missing.
3. Decisions on the plan's questions (below), and a list of cases to pick from.
4. Pick ten cases: the suggested eight, plus leasing near Bristol and the Humber refineries.
5. Start with the checks that sharpen or sink the cases before any accounts are read. Then the documents step.
6. Check the one-year lag between jobs and GVA, then what it does to GVA per job.
7. Publish the lag illusion report as a private page.

### What was produced

- [gva_vintages_plan.md](gva_vintages_plan.md), [gva_vintages_cases.md](gva_vintages_cases.md) and [gva_vintages_case_plans.md](gva_vintages_case_plans.md) (Fable 5.2).
- [gva_vintages_case_checks.md](gva_vintages_case_checks.md): BRES jobs, GVA per job and the finer industry split for the ten cases (`03_bres.R`, `04_case_checks.R`).
- [gva_vintages_documents.md](gva_vintages_documents.md): the bulletins, QMIs and method papers, with every quotation checked by code against the stored text (`09_documents.R`).
- [gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md) and [gva_vintages_lag_illusion.qmd](gva_vintages_lag_illusion.qmd) (`11_jobs_lag.R`, `12_lag_illusion.R`).

### Decisions

- **Overlaps are measured by land area only.** It's only a geography check.
- **Firms can be named.** Dan reads everything before it goes public.
- **No contact with ONS yet.**
- **The chunk is called `gva_vintages`.**
- **The case code lives in companieshouseopen,** which has the database, API key and OCR set-up, and this repo reads its outputs.
- **Which cases:** ten (above). The case checks then:
  - settled Lancashire (8) and Heathrow (14) with jobs data alone;
  - merged the pharmaceuticals cases (2–4) into one national revision;
  - narrowed Luton to 2019–2024, since the 2021 sign flip was national.

## 19 November 2026

### What was asked, in order

1. Do the ONS data and geography work first, so the cases have a ranked list to build on.
2. Keep the strict rule for Glasgow and North Lanarkshire. Then the hand sort of the candidate list and the mirror pairs. Then the Companies House work.
3. Where did "about six working days" come from, and whose time is it?
4. Proceed with the Companies House work: generalise the Southampton scripts, the pharmaceuticals dig, then the booking cases and three new leads.
5. Which steps need the companieshouseopen database? Another thread was using it, so do the tasks that don't.
6. Write up the other cases, recast the "working time" estimates, and publish both case write-ups as private pages.

### What was produced

- [gva_vintages_search.md](gva_vintages_search.md):
  - the geography lookup and border check (`functions_geography.R`, `06_geography.R`);
  - the matched series (`08_series.R`), revision and within-edition scores, and the ranked list (`10_revisions.R`, `13_within_edition.R`, `14_candidates.R`): 415 of 7,682 area-industries are candidates;
  - mirror pairs, and the top 74 sorted by hand into kinds (`inputs/candidate_kinds.csv`).
- **The case dig,** in companieshouseopen's `analysis/gva_vintage_cases/`. Scripts `01` to `03`, generalised from Southampton's, read 293 sets of accounts for 30 companies.
- [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md) and [gva_vintages_case_others.md](gva_vintages_case_others.md), with the comparison in `15_cases.R`.
- **The time estimates were recast** in the plan, case plans, case checks and case list. "Working days" was a guess carried from plan to plan without saying whose time it was. It's now measured machine time, a rough figure for Claude's session time, and a list of what Dan checks.

### Decisions

- **Glasgow and North Lanarkshire:** keep the strict rule, so across 2025 they count only as a pair (a 0.19 km² strip moved).
- **GVA from accounts** is operating profit, less gains on disposals, plus staff costs, plus depreciation, amortisation and impairment.
  - "With research" adds research spending back, as national accounts do. It's an upper bound, since research bought from another company is counted twice.
  - Each year's figures come from its own accounts first, then from the next year's comparative.
  - Accounts ending January to June count in the previous calendar year.
  - Foreign currency is converted at ECB annual averages.
- **Left out of firm groups' totals:**
  - group P&Ls, because they include companies abroad;
  - holding companies, by role, because their profit is mostly dividends and gains on investments.
- **A firm group's year is complete** when its lead company has a figure, and so does every company whose figures span that year.

### Bugs and dead ends

- **Haiku's reading of the accounts:**
  - A 90,000-character page cap cut AstraZeneca UK's 2021 notes, so depreciation came back empty. Fixed by sending statements and notes first, with a 150,000 cap.
  - Depreciation and amortisation on separate lines, a £535 million disposal gain inside operating profit, and impairments on two lines each needed changes to the schema (v3). One run was stopped part-way to make them.
  - The figure checker removed spaces between numbers, which made 86% of figures look found; with only commas removed it's 98.9%.
- **The GVA step (`03_firm_years.R`):**
  - The group-filing rule first flipped old filings that state no type. Now it changes a P&L only where Companies House states a type that isn't group accounts.
  - Marking companies with no staff of their own as holding companies would have dropped Shell Trading International from Lambeth. It's now by role.
  - Three layouts that would each have changed a case's answer: dividends above operating profit (Phillips 66 to 2021), depreciation of leased-out cars on its own line (Motability), and staff costs that are a recharge (Shell Trading International). All are handled in general now.
  - A whole column read at the wrong scale (Shell Trading International's 2012 accounts): overrides can now rescale a column.
  - A leap-year date: 29 February less a year was empty (Prax's year to February 2024).
- **The comparison (`15_cases.R`):**
  - The edition filter compared against every case's editions at once, which only showed once cases used different editions.
  - Completeness first counted companies that didn't exist yet, such as Ford Fleet before 2021.
- **Carnival:** the company number taken for Southampton's cruise lines files Carnival plc's worldwide group accounts, so that lead can't be tested from them.

## 23 November 2026

### What was asked

1. Before the main report: check the lead firms against the page by hand, correct the AstraZeneca misread, read the files' notes sheets, run the register searches, and write this log. The register searches should use the paper filers' reads (gender pay gap employers whose accounts were read by OCR) as well as the database.

### What was done

- **Hand checks,** listed in companieshouseopen's `analysis/gva_vintage_cases/hand_checks.csv`: easyJet 2019–2021, Honda 2019–2020, Phillips 66 2020–2023, VW and Mercedes-Benz UK 2021–2022, and Shell's trading companies 2020–2022.
  - Two corrections: Phillips 66's right-of-use depreciation had been missed, and a small gain below Shell Trading International's operating profit had been taken out of it.
  - The Humber's 2022 refiners are now £1,454 million against ONS's latest £1,459 million.
  - Two points of definition were noted rather than adjusted: furlough income (in Honda's GVA, about £15 million in 2020), and IFRS 16 lease depreciation from 2019.
- **The AstraZeneca caveat was wrong.** The 2021 accounts' "G77)" is (377), and the 2020 figures come from the 2020 accounts, which read it correctly. So 2020 was never £177 million too high. The comparative is corrected anyway, and the pharmaceuticals write-up and page are fixed.
- **The notes sheets,** read by `02_read_all.R` into `outputs/ons_notes.csv`, and written up in [gva_vintages_documents.md](gva_vintages_documents.md):
  - two standing statements: the latest year is provisional, and value is placed where the activity takes place;
  - suppression marks that only ever touch deflators and volumes;
  - one correction the bulletins don't list;
  - the September 2026 suppression of eight ITL2 subregions, which covered the leasing area, Swindon and Wiltshire, filled in the 13 November file this chunk uses.
- **Register searches** (`04_register_search.R` and `register_searches.csv` in companieshouseopen), written up in both case write-ups. The leads to dig next:
  - Vertex Pharmaceuticals (Europe), research-coded, in Westminster;
  - RWE Generation UK, registered in Swindon;
  - BMW (UK) Manufacturing, whose accounts name Swindon;
  - Scania (Great Britain) and Marshall Motor Group in Milton Keynes;
  - Alliance Pharmaceuticals and Porton Biopharma in Wiltshire;
  - Roche Products, Bio Products Laboratory, Bristol Laboratories and Generics (U.K.) in Hertfordshire;
  - the Humber chemicals firms.
  Nothing large turned up for leasing, Lambeth, Cheshire West, West Surrey or Inverclyde and Renfrewshire.
- **Bug:** the first register search split each company's SIC codes row by row, across 1.6 million companies, and was stopped after ten minutes. Vectorised, the accounts lookup for 13,500 candidates took 0.2 minutes.

### Then: digging Vertex and RWE

Dan asked to dig the two strongest leads first, using the database. They were added to `cases.csv` as leads, so the all-years pass fetched every year straight away: 29 sets, with 6.3 minutes of OCR and 7.8 minutes of Haiku.

- **Vertex Pharmaceuticals (Europe)** explains most of central London's pharmaceutical addition.
  - It's research-coded, registered in Westminster, and holds the group's intellectual property outside North America.
  - Its GVA is about half of the addition over 2015–2023, or 70% with research.
  - It steps up in 2020 with ONS's new series (same-year correlation 0.73, the strongest in the chunk).
  - Oxfordshire, where its researchers work, wasn't raised. Written up in [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md).
- **RWE Generation UK** doesn't explain Swindon's energy block. With Npower it's near the December 2018 edition's level, not December 2019's, and its shape doesn't fit. Thames Water is the next lead.
- **A new adjustment, for hedge revaluations.** Most of RWE's profit in 2022–2023 is the fair-value movement on derivatives (+£1,517 million and +£1,320 million, after −£1,222 million in 2021). `03_firm_years.R` now takes out a `fair_value_gains` figure, entered from the page in `overrides.csv` for 2015–2024.
- **An OCR misread** in RWE's 2024 comparative (1,043 read as 4,043) was corrected.

### Then: BMW, Thames Water and the Humber firms

Dan asked for the two strongest remaining leads, plus Thames Water, "a controversial company", to say something about how it's measured. The dig was 126 sets: BMW and Thames Water every year, and the 18 Humber firms for about 2018–2024. It took 41.5 minutes of OCR and 47.0 minutes of Haiku.

- **BMW (UK) Manufacturing** is flat at £408–425 million in 2021–2023 across its three plants. Nothing found could have added £340 million to Swindon's machinery block in those years, so the accounts back September 2026, not April 2025's rebound.
- **The Humber firms:**
  - The 17 chemicals, plastics and minerals firms made £156–217 million a year.
  - With the refiners, that's £1,645 million for 2022, above the latest edition's whole block (£1,459 million) and below April 2025's (£1,900 million). So the latest cut went too far.
  - Wren Kitchens, whose main register SIC is stone (23700), is shown apart.
- **Thames Water:**
  - Its GVA rose from £1.2 billion to £1.8 billion (2012–2024) while its operating profit fell; GVA is before interest, so the debt doesn't reduce it.
  - December 2019 raised UK water and sewerage GVA by about half, and London's with it.
  - In the latest edition London's water is flat while the company grew, sliding from 117% to 69% of its GVA.
  - Penalties in the year to March 2025 (£122 million) would be transfers, not costs, in national accounts.
- **Fixes:**
  - Thames Water's year to March 2022 is a sideways scan OCR can't read, so it comes from the next year's comparative, read from the page image.
  - Several of its staff and right-of-use figures were entered from page images.
  - `cases.csv` has a new `use_group_pnl` column, so Thames Water's group P&L (one UK business and its financing companies) is used.
  - Tronox switched its accounts from euros to pounds in 2022, which the conversion handles.

### Then: the main report

[gva_vintages_firstlook.qmd](gva_vintages_firstlook.qmd), rendered to HTML beside it and by `00_run_all.R`.

- **Structure,** following the plan's outline: one number, eight values; how ONS re-measures; how big the revisions are; the kinds of change; the cases against accounts; the lag; what it means; limits. Methods are in folded notes.
- **One new script,** `16_spread.R`, gives the report its nearest thing to a margin of error: how far each figure moves across the eight editions from December 2018.
  - A local industry figure of £50 million or more has a median range of 19% of its latest value, and 37% have moved by more than a quarter. Most of that is local: an area's share of its industry moves by a median 15%.
  - At region level, figures move 13%, mostly with national revisions; a region's share moves 3%. Whole local areas move 7%.
- **A bug like an earlier one:** the cases chart first filtered editions with `%in%` across every panel's edition, so its earlier-edition lines zigzagged. Caught by looking at the rendered chart.

### Machine time, measured

The four reading runs of the dig (OCR where needed, then Haiku) took 17, 15, 28 and 52 minutes, about half a minute per set of accounts when most need OCR. Vertex and RWE took 14 minutes for 29 sets; BMW, Thames Water and the Humber firms 89 minutes for 126. Downloads weren't timed.

## Open

- **The main report,** `gva_vintages_firstlook.qmd`, rendered by `00_run_all.R`. Not started.
- **A second dig** for the leads still open: Scania (Great Britain), Marshall Motor Group, Alliance Pharmaceuticals, Porton Biopharma and the Hertfordshire pharmaceutical firms.
- **Questions for ONS** (listed in the case write-ups), once Dan decides on contact.
- **Not read yet:**
  - the local authority tables' notes sheets;
  - the city and enterprise regions corrections;
  - Blue Book 2019's change articles, which matter more now that December 2019 is known to have raised UK water and sewerage by about half;
  - ONS's balancing quality metrics, which could be compared with how much each cell is later revised.
- **Firms dissolved before 2018** aren't in the register the searches use, so Cheshire West's 2014 closure needs another source.
- **The conversation export** for this log.
