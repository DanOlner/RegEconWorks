# Regional GVA across editions: plans for the ten cases

Made 18 November 2026 by Claude Code (Fable 5.2). Dan picked ten cases from [gva_vintages_cases.md](gva_vintages_cases.md): the suggested eight, plus the leasing near Bristol and the Humber refineries. This file plans the Companies House work for each. It goes with [gva_vintages_plan.md](gva_vintages_plan.md), section 6.

**Status: plans only.** No accounts have been downloaded or read.

**Update, 18 November 2026:** the checks that need no accounts are done, and they change these plans. See [gva_vintages_case_checks.md](gva_vintages_case_checks.md). In short:

- cases 8 (Lancashire) and 14 (Heathrow) are explained by jobs data and need no accounts;
- cases 2, 3 and 4 are one national revision of pharmaceuticals, and become one dig into AstraZeneca's and GSK's UK companies;
- the airport sign flip (cases 18–22) is national, so the Luton dig narrows to 2019–2024;
- the rest are sharpened. The revised dig is about 200 sets of accounts, against about 560 here.

**Update, 19 November 2026:** the dig is done, for the ten cases and three new leads from the hand sort. See [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md) and [gva_vintages_case_others.md](gva_vintages_case_others.md).

**What was checked to write this:**

- **The company register** (the companieshouseopen database): which companies with full or group accounts are registered in each case's area and industry, and whether any of their accounts are machine-readable.
- **The Companies House API:** for 38 candidate companies, how many sets of accounts they've filed since 2013, and how many pages.
- **The ONS files again,** for moves elsewhere that match each case.

**What that found, across all ten:**

- **Every candidate files on paper.** None of the 38 has machine-readable accounts. All ten cases need OCR, as Southampton did.
- **Most cases have a named candidate registered in the right place.** Two don't: Wandsworth, and the Hounslow side of the Heathrow pair.
- **Firm names are still candidates.** Being registered in an area, in the right industry, and large, makes a firm worth reading. It doesn't make it ONS's firm.

Some background facts below are from memory and not yet checked (a headquarters move, a site closure). Each is marked "unchecked".

All figures are £ million unless stated. ONS figures are current prices, from the first-look scan.

## Time, in one table

Rates are from the Southampton run: OCR at about 88 pages a minute, and Haiku at about 31 seconds a PDF.

| Case | Companies | Sets of accounts since 2013 | Pages | Machine time, every year |
|---|---|---|---|---|
| 2. Cambridgeshire pharmaceuticals | 4 | 53 | 3,510 | 1 hr 10 |
| 3 and 4. Wandsworth, Camden, Westminster | 7, plus a sweep of 89 | 90, plus 89 | 2,546, plus about 3,000 | 2 hrs 30; may come up empty |
| 8. Lancashire pair | 2 | 26 | 1,154 | 30 min |
| 13. Cheshire West research | 1 | 13 | 479 | 15 min |
| 14. Heathrow areas | 3 | 42 | 2,107 | 45 min |
| 15. Leasing near Bristol | 3 | 32 | 1,441 | 35 min |
| 18, 19, 22. Luton and the airports | 7 | 82 | 3,816 | 1 hr 25 |
| 23. Lambeth wholesale | 3 | 39 | 1,353 | 35 min |
| 24. Milton Keynes motor trades | 5 | 64 | 2,269 | 1 hr |
| 26. Humber refineries | 2 | 25 | 1,004 | 25 min |
| **All ten** | **37, plus the sweep** | **about 470, plus 89** | **about 20,000, plus 3,000** | **about 9 hours** |

- This table first had a "working time" column, adding up to about ten working days. Those figures weren't measured and didn't say whose time they were, so they've gone.
- **What it took, measured on 19 November 2026.** The revised dig plus three new leads was 293 sets (about 16,000 pages). It read in four runs of 17, 15, 28 and 52 minutes: under two hours of machine time, against the nine estimated here. Downloads weren't timed. The dig, its checks and both write-ups took one long Claude session.
- **What needs Dan:** the case write-ups, the hand corrections (companieshouseopen's `overrides.csv`, each with its reason), and the firm names before anything goes public.
- Machine time is an upper limit. Reading in two passes, as for Southampton, should roughly halve it.
- The Haiku calls cost little: under $5 at the Southampton rate.
- The page counts come from the API. Whether the PDFs are scans or have a text layer isn't known until they're downloaded. BAT's were scans.

## Shared preparation

Done once, before any case.

1. **Make the Southampton scripts take a list of cases.** `02_ch_dig.R`, `03_read_accounts.R` and `ocr_pdf.sh` become `analysis/gva_vintage_cases/` in companieshouseopen, driven by a `cases.csv` (case, company number, role, years wanted). **Done** 19 November 2026.
2. **Widen what Haiku is asked for.** Three additions, each from a case below:
   - government grants and furlough income (the airlines, 2020–2021);
   - depreciation of leased-out assets, which sits in cost of sales (the leasing firms);
   - whether the profit and loss account is the company's own or the group's (British Airways, Virgin Atlantic and Abcam file group accounts).
3. **Jobs by area and industry from BRES,** through Nomis, for every case's areas and two-digit industries, 2009 to 2024. This goes in this repo. In Southampton it was the BRES table that showed a unit being re-coded. **Done** 18 November 2026 (`03_bres.R`).
4. **The finer industry split at ITL2,** from the ONS files already read. ITL3 lumps petroleum, chemicals, pharmaceuticals, rubber, plastics and minerals together; ITL2 separates them. The same for air against land transport, and research against advertising. No extra download.
5. **GVA per job for each case, in each edition.** A figure of several million pounds a job, as in Southampton, says "booking" before any accounts are read.

Steps 3 to 5 need no OCR. **Do them first:** they'll sharpen or sink several of the leads below. Done 18 November 2026: [gva_vintages_case_checks.md](gva_vintages_case_checks.md).

## How the accounts are read

The same for every case, as in Southampton.

- **GVA from accounts** is operating profit, plus staff costs, plus depreciation, amortisation and impairment. Foreign currency is converted at the year's average rate.
- **Two passes.** First, for each candidate company: the key year, a year either side, and the latest. Then every year, only for the companies whose size and timing fit.
- **Hand checks.** Every figure for each case's lead company is checked against the page.
- **The comparison** is the firm's GVA by year against the ONS series in every edition, as levels and as shape.
- **"Fit"** means the right size (within a few hundred million), the right years, and an activity description that matches. **"Miss"** means the firm is too small, flat when ONS steps, or does something else.
- Accounts GVA isn't ONS's GVA. ONS uses its own surveys and balances them, so an exact match isn't expected.

## Case 2. Cambridgeshire, petroleum, chemicals and pharmaceuticals

**To explain.** The September 2026 edition lifts 2015 onwards from 500–800 a year to 1,762 (2015), 2,442 (2019), 1,611 (2020), 2,772 (2021) and 2,980 (2024). That's £14 billion more over 2015–2023. Seven earlier editions had no step.

**Probable kind.** A booking rule: a headquarters or research unit now counted as the manufacturer, as in Southampton.

**Candidates.**

| Company | Number | Registered | Its own industry code | Accounts since 2013 |
|---|---|---|---|---|
| AstraZeneca UK Limited | 03674842 | Cambridge | Head offices (70100) | 13 sets, 629 pages |
| MedImmune Limited | 02451177 | Cambridge | Research (72190) | 13 sets, 661 pages |
| Napp Pharmaceutical Group Limited | 00884285 | South Cambridgeshire | Pharmaceuticals (21200) | 13 sets, 315 pages |
| Abcam Limited | 03509322 | Cambridge | Chemicals (20140) | 14 sets, 1,905 pages (group accounts) |

- AstraZeneca UK is the lead. It's coded as a head office, so a register search by industry misses it; it was found by name. Its headquarters moved to Cambridge in these years (unchecked).
- Among Cambridgeshire firms in these industries with machine-readable accounts, the largest has GVA of £22 million. So the step isn't a firm we can already read.

**The test.**

- AstraZeneca UK's GVA by year, 2013–2024, against the amount ONS added.
- The company also has the Macclesfield plant, in Cheshire East. That area was raised in the same edition (case 5 in the list, by 400–1,000 a year). So the comparison is the company's GVA against the two areas' revisions together.
- The shape to match: a step in 2015, a dip in 2020, a peak in 2021.

**Other evidence.**

- BRES: do pharmaceutical manufacturing jobs appear in Cambridgeshire as research jobs disappear, in one year?
- ONS: was Cambridgeshire's research and development figure cut in the same edition? Nationally that industry rose by £39 billion, so a fall here would stand out.

**Could go wrong.** AstraZeneca UK's accounts cover its whole UK business, so they can't say how much is Cambridge. They can only say whether the total is big enough and moves the right way.

## Cases 3 and 4. Wandsworth; Camden; Westminster and City of London, same industry

**To explain.** All from the September 2026 edition.

- Wandsworth: from 30–100 a year to 158 (2015), 681 (2020), 937 (2022), 571 (2024).
- Camden: from under 90 to 1,006 (2020), 1,044 (2022), 424 (2024).
- Westminster and City of London: from under 210 to 755 (2020), 1,505 (2022), 1,617 (2024).

**Probable kind.** Booking rule. The firms aren't known.

**Candidates.**

- **Wandsworth.** Only two companies with full accounts are registered there in these industries, both the homeopathic medicines maker A. Nelson & Co (00249879; 12 sets, 381 pages). Almost certainly too small. So the firm is registered elsewhere with people in Wandsworth, which is how Southampton was.
- **Camden.** GSK's companies are registered there now: Glaxo Operations UK (00711851), SmithKline Beecham (02337959), GlaxoSmithKline UK (04310159), GlaxoSmithKline Export (02433585) and GSK Research & Development (00835139), with 13 sets each of 26–30 pages. GSK's head office moved to Camden from Brentford in 2024 (unchecked), but ONS's step is in 2020, so the timing is against it. Also Elementis UK (00656457), a chemicals firm.
- **Westminster and the City.** 113 companies with full or group accounts in these industries; 89 file on paper. Too many to guess from.

**The plan is a narrowing-down, in order:**

1. ITL2 split: is the rise in petroleum, chemicals and pharmaceuticals (19–21) or in rubber, plastics and minerals (22–23)? That alone removes most candidates.
2. BRES: which two-digit industry gained jobs in each borough, and when.
3. Did Hounslow fall when Camden rose? That would point to GSK.
4. A sweep of the 89 Westminster and City paper filers: latest accounts only, OCR and Haiku for turnover, staff and activity. About an hour and a half of machine time, and it ranks them by size.
5. Then read every year for whoever fits.

**Could go wrong.** This is the case most likely to end with "not found". If steps 1 to 3 point nowhere, stop after the sweep and say so.

## Case 8. East Lancashire and Mid Lancashire, machinery and transport equipment

**To explain.** For one edition, December 2019, about £1,000 million a year sits in East Lancashire that every other edition puts in Mid Lancashire, for every year from 1998 to 2017. For 2005: East is 715, then 1,967, then 664; Mid is 1,280, then 351, then 1,759.

**Probable kind.** Allocation between a firm's sites, or between neighbouring areas, in one edition.

**Candidates.**

| Company | Number | Registered | Sites | Accounts since 2013 |
|---|---|---|---|---|
| BAE Systems (Operations) Limited | 01996687 | Surrey Heath | Warton and Samlesbury, both in Mid Lancashire | 13 sets, 690 pages |
| Safran Nacelles Limited | 02344610 | Burnley | Burnley, in East Lancashire | 13 sets, 464 pages |

- Rolls-Royce plc has a plant at Barnoldswick, in East Lancashire, but files group accounts of about 140 pages for its whole business. They can't say anything about one site, so they're left out.

**The test.** Narrower than in other cases.

- Is BAE Systems (Operations) large enough that moving its Lancashire plants would shift £1,000 million a year? Its accounts cover other sites too, so staff numbers by site, if given, matter as much as the totals.
- Is Safran Nacelles small enough that East Lancashire's £1,967 million can't be its own?

**Other evidence, likely to be stronger than the accounts.**

- BRES jobs in aircraft manufacturing by local authority. If East Lancashire has a few thousand such jobs and Mid Lancashire over ten thousand, then GVA per job in the December 2019 edition is the giveaway.
- Whether Blackpool's "other manufacturing" (11, then 324, then 11) is part of the same move. Its opposite number in that edition is also Mid Lancashire.
- The December 2019 bulletin and methods notes, from the documents step.

**Could go wrong.** Accounts can show the size fits. They can't show why ONS moved it, or why it moved back.

## Case 13. Cheshire West and Chester, research and development

**To explain.** About 500–600 a year in 2010–2014, then 22–26 from 2015. Every edition agrees.

**Probable kind.** A real closure or move, or a business re-coded out of research.

**What else moved that year.** Between 2014 and 2015 the same industry rose by 1,309 in Camden and City of London, 454 in Westminster and 358 in Cheshire East. Across the UK it rose from £24.7 billion to £29.3 billion. So 2015 is a break in this industry nationally, and Cheshire West is the one large fall.

**Candidates.**

- No company with full accounts and a research code is registered in the area. The register only goes back to 2018, so a company that closed before then wouldn't show.
- **A lead: Shell Research Limited** (00539964; registered in Lambeth; 13 sets, 479 pages). Shell ran a research centre at Thornton, near Chester, which it closed around 2014 (unchecked). The company is coded as business support, not research.

**The test.**

- Shell Research's accounts for 2012 to 2016: was its GVA of the order of £500 million, where were its staff, and do the accounts describe leaving Thornton?
- If its work moved to London, the rises in Camden, Westminster or Lambeth in 2015 should take it.

**Other evidence.** BRES research jobs in Cheshire West, 2009–2016: a fall of several hundred jobs in 2014 or 2015 would confirm a real event. A news search for site closures there in those years.

**Could go wrong.** The Shell lead is from memory. If BRES shows no fall in jobs, this is a re-coding, and the hunt becomes harder.

## Case 14. Hounslow and Richmond; Harrow and Hillingdon, land, water and air transport

**To explain.** Between 2014 and 2016, Hounslow and Richmond rises from 559 to 1,889 while Harrow and Hillingdon falls from 2,033 to 1,306. Every edition agrees. In 2016 the next largest move in any other area is 161.

**Probable kind.** A business, or part of one, recorded at a different place. Heathrow sits on the border between the two.

**Candidates.**

| Company | Number | Registered | Accounts since 2013 |
|---|---|---|---|
| British Airways Plc | 01777777 | Hillingdon | 15 sets, 1,329 pages (group accounts) |
| IAG Cargo Limited | 08075326 | Hillingdon | 14 sets, 361 pages |
| BA Cityflyer Limited | 02571224 | Hillingdon | 13 sets, 417 pages |

- Nothing of the right size is registered on the Hounslow side: the transport companies there with full accounts are couriers, freight forwarders and bus operators.

**The test.** Mostly not from accounts.

- BRES air transport jobs in Hounslow and in Hillingdon, 2012–2018. A matching move of jobs would settle that it's a change of recorded workplace.
- ITL2 split: is it air transport, or land transport?
- Accounts, as a second step: British Airways' 2015 and 2016 reports for any move of staff or a reorganisation, and for whether its GVA is of the right order.

**Could go wrong.** This is the case where accounts add least. If BRES explains it, the OCR can be skipped.

## Case 15. Bath & North East Somerset and South Gloucestershire, rental and leasing

**To explain.** From 193 in 2008 to 645 in 2012, 1,317 in 2014 and 3,845 in 2024. Now 16% of the area's GVA and 13 times the industry's UK share. Every edition agrees on the shape, including the older ones for the larger area that included North Somerset.

**Probable kind.** A large leasing business's value recorded at an office in the area. Possibly a real expansion; possibly a re-coding around 2011–2014.

**Candidates.**

| Company | Number | Registered | Accounts since 2013 |
|---|---|---|---|
| ALD Automotive Limited | 00987418 | South Gloucestershire | 13 sets, 781 pages |
| Motability Operations Limited | 01373876 | City of London | 13 sets, 465 pages |
| Ford Fleet Management UK Limited | 12782519 | South Gloucestershire | 6 sets, 195 pages |

- ALD Automotive is a vehicle leasing company registered in the area.
- Motability Operations is registered in London, and has a large office near Bristol (unchecked). It leases several hundred thousand cars.

**The test.**

- For a leasing firm, most of GVA is the wearing-out of the vehicles it owns. That charge is usually in cost of sales, so the standard reading would miss it. It has to be asked for.
- ALD Automotive's and Motability Operations' GVA by year, 2013–2024, against ONS's climb. Either could be large enough.
- The step between 2011 and 2014 is before most of the accounts read here. Add 2010–2012 for the lead firm.

**Other evidence.** BRES leasing jobs in South Gloucestershire, 2009–2016.

**Could go wrong.** If it's Motability, the question becomes how ONS splits its value between London and Bristol, which the accounts won't show.

## Cases 18, 19 and 22. Luton and the airport areas

**To explain.**

- **A sign flip.** In the April 2023 edition, land, water and air transport in 2021 is negative in Luton (−164), West Sussex (North East), which has Gatwick (−316), and Hounslow and Richmond (−86). A year later the same year is +592, +500 and +686.
- **A pandemic year that got better.** Luton's 2020 is 204 in April 2023 and 596 in April 2024, which is above 2019's 492.
- **Drift.** Luton's 2022 is 1,042, then 663, then 546.
- **Tour operators.** Luton's employment, tourism and security services go from 638 (2021) to 1,038 (2022).

**Probable kind.** How ONS treated airline losses and support in the pandemic, changed between editions. In April 2024, Camden and City of London, and Westminster, lost value in the same industry with the opposite timing.

**Candidates.**

| Company | Number | Registered | Accounts since 2013 |
|---|---|---|---|
| easyJet Airline Company Limited | 03034606 | Luton | 13 sets, 611 pages |
| easyJet UK Limited | 10886978 | Luton | 9 sets, 179 pages |
| TUI Airways Limited | 00444359 | Luton | 13 sets, 777 pages |
| TUI UK Limited (tour operator) | 02830117 | Luton | 14 sets, 854 pages |
| Wizz Air UK Limited | 10982241 | Luton | 11 sets, 323 pages |
| easyJet Holidays Limited | 11927917 | Luton | 7 sets, 202 pages |
| Virgin Atlantic Airways Limited | 01600117 | Crawley | 15 sets, 870 pages (group accounts) |

**The test.**

- Each airline's GVA for its 2019 to 2023 financial years. Was it negative in 2020 and 2021?
  - If it was, the April 2023 edition's negatives are believable, and the later editions' positive 2020 is the puzzle.
  - If it wasn't, the April 2023 negatives are the odd ones.
- Furlough and other grants have to be taken out. They're income in the accounts, but they aren't part of GVA as ONS measures it.
- For Luton's 2022 drift: which of the three editions is nearest to the accounts?
- TUI UK and easyJet Holidays against the tour-operator jump.

**Could go wrong.**

- easyJet and TUI have September year-ends, so each financial year straddles two calendar years. In 2020 and 2021 that matters a lot.
- Virgin Atlantic files group accounts, so its figures include any subsidiaries abroad.
- Only 2018 onwards is needed, which cuts the reading to about 50 sets.

## Case 23. Lambeth, wholesale

**To explain.** 1,490 in 2021, 3,396 in 2022, 2,625 in 2023. And 2022 has grown with each edition: 1,855, then 2,366, then 3,396.

**Probable kind.** Trading margins in a year of extreme energy prices, booked at a head office.

**Candidates.** All registered at the Shell Centre, in Lambeth, all coded as fuel wholesalers.

| Company | Number | Accounts since 2013 |
|---|---|---|
| Shell International Trading and Shipping Company Limited | 00525037 | 13 sets, 461 pages |
| Shell Trading International Limited | 03634752 | 13 sets, 548 pages |
| Shell U.K. Oil Products Limited | 03625633 | 13 sets, 344 pages |

- 23 wholesalers with full accounts are registered in Lambeth. Eight are Shell companies, including these three. The rest are wine merchants, food importers, a clothing brand and the like.

**The test.**

- The three companies' combined GVA, 2018–2024. Does 2022 jump by about £1,900 million?
- Which edition's 2022 is nearest?
- Lambeth's wholesale also climbed from about 800 in 2005 to 1,800 in 2014. If the same companies track that too, the case is strong.

**Other evidence.** Westminster and City of London's wholesale rose by 1,957 in the same year, on a base three times the size. Other commodity traders have offices there. So 2022 is a price story across central London, with Lambeth the place where one firm dominates.

**Could go wrong.** Trading companies often report in US dollars, and may book trading results net, so turnover is no guide. The trading profit may sit in a company not on this list.

## Case 24. Milton Keynes, motor trades

**To explain.** Two editions disagree about two years.

- 2021: 1,833 in April 2023, 958 in April 2024.
- 2022: 949 in April 2024, 2,265 in April 2025, 2,456 now.

In the latest edition Milton Keynes's rise in 2022 (+1,516) is nearly five times any other area's.

**Probable kind.** Importers' margins booked at their UK head offices, with ONS's figure for them changing between editions.

**Candidates.** All registered in Milton Keynes, all on paper.

| Company | Number | Accounts since 2013 |
|---|---|---|
| Volkswagen Group United Kingdom Limited | 00514809 | 13 sets, 577 pages |
| Mercedes-Benz UK Limited | 02448457 | 13 sets, 535 pages |
| Suzuki GB PLC | 00768587 | 14 sets, 360 pages |
| Scania (Great Britain) Limited | 00831017 | 13 sets, 477 pages |
| Daimler Truck UK Limited | 10304244 | 11 sets, 320 pages |

**The test.**

- The five companies' combined GVA, 2018–2024. Was 2021 a collapse, and 2022 a more-than-doubling?
- If their accounts show steady margins through both years, the swings are in ONS's method, not in the firms.
- Mercedes-Benz changed how it sells cars in the UK around 2023, taking sales onto its own books (unchecked). That would show as a jump in turnover with little change in GVA, which is a useful check that we're measuring the right thing.

**Could go wrong.** Importers have huge turnover and thin margins, so a small misreading of cost of sales swamps GVA. Hand checks matter more here than anywhere.

## Case 26. North and North East Lincolnshire, petroleum and chemicals

**To explain.** 2022 is 2,665, then 1,900, then 1,459 in three editions. The surrounding years in the latest edition: 1,600 (2019), 1,192 (2020), 1,892 (2021), 1,459 (2022), 1,493 (2023).

**Probable kind.** Two oil refineries in a year of record margins, and ONS revising its view of how much of that was value added here.

**Candidates.**

| Company | Number | Registered | Refinery | Accounts since 2013 |
|---|---|---|---|---|
| Phillips 66 Limited | 00529086 | City of London | Humber | 13 sets, 590 pages |
| Prax Lindsey Oil Refinery Limited | 00564599 | Newham (in liquidation) | Lindsey | 12 sets, 414 pages, to February 2024 |

- Neither is registered in the area. Seven chemicals companies with full accounts are (Tronox Pigment UK, Lenzing Fibers Grimsby, Polynt Composites UK and others), all on paper. They're a second line if the refineries don't account for the level.

**The test.**

- The two refineries' combined GVA, 2017–2023.
- Which of the three editions' 2022 do the accounts support? This is the same question as Southampton's 2022, which ONS also cut twice and the accounts didn't follow.

**Could go wrong.**

- Phillips 66 Limited also sells fuel across the UK, so not all its GVA is at the refinery.
- The Lindsey refinery changed owner in 2021 (unchecked) and its year-end moved, so its years won't line up neatly.
- A refinery owned from abroad may sell to its parent at set prices, which is the booking question again.

## Order of work

1. **Shared preparation,** including the BRES, ITL2 and GVA-per-job checks for all ten. Done 18–19 November 2026.
2. **First pass on every candidate:** key years and latest accounts, about 115 sets, estimated at two hours of machine time. Done 19 November 2026: both passes together took under two hours.
3. **Then the cases, strongest leads first:** Cambridgeshire; Lambeth; Luton and the airports; Milton Keynes; the Humber refineries; leasing near Bristol; Cheshire West; the Lancashire pair; the Heathrow areas; and last Wandsworth, Camden and Westminster.
4. **Stop rules.** A case stops when its lead firm clearly misses and there's no second candidate. The report then says what was ruled out.

## What's needed from Dan

Nothing before starting. Two things to be aware of:

- The case scripts would go in companieshouseopen (`analysis/gva_vintage_cases/`), as agreed, and use its Companies House API key and its Claude sign-in for the Haiku calls, as the Southampton scripts did.
- Checking the filing histories for this file made 38 API calls. The answers are cached in `~/Code/companieshouseopen/local/api_cache/gva_vintage_cases/`.
