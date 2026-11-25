# Regional GVA across editions: what ONS said about its method

Run 18 November 2026 by Claude Code, at Dan's request. This is the documents step of the plan ([gva_vintages_plan.md](gva_vintages_plan.md), section 4). It starts with the questions the case checks ([gva_vintages_case_checks.md](gva_vintages_case_checks.md)) left for it: pharmaceuticals in September 2026, air transport in 2021, the December 2019 Lancashire swing, and GVA moving a year after jobs. It also answers Dan's question about whether ONS ever warned against using these figures to study local economies.

**In short.**

- **Pharmaceuticals (cases 2–4) is documented.** Blue Book 2025's globalisation review moved pharmaceutical multinationals that ONS had classified to research and development into pharmaceutical manufacturing. That's a booking rule, the same kind of change as Southampton. ONS documented it nationally; where it landed in the regions isn't documented.
- **The airports' negative 2021 (cases 18–22) is documented.** 2021 was the April 2023 edition's provisional year, made by applying national output growth by industry. The national 2021 figure for air transport was negative until Blue Book 2023 first balanced that year.
- **The provisional year matters well beyond airports.** The newest year of an edition carries less regional variation than other years. Areas' growth within an industry is less spread out than in the year before: by 17–61% at ITL1, and by up to 46% at ITL3.
- **Lancashire (case 8) is documented only in general terms.** From December 2018, GVA below NUTS2 is split using VAT turnover, and ONS corrected that split once in the same month. May 2021 says a "thorough quality assurance" of the data used for lower-level geographies "produced more stable and reliable time series". December 2019's swings themselves are never mentioned.
- **The Mid and East Antrim tobacco figures in December 2019 have a documented fix.** May 2021 says ONS "addressed some specific issues with the water and tobacco industries, mostly affecting Scotland and Northern Ireland". In the data, Northern Ireland's food, drink and tobacco for 2017 fell from £2,449 million to £1,357 million between those editions.
- **The one-year lag has a documented mechanism, but no documented lag.** ONS shares a firm's survey data between its sites using employment held on the business register, which BRES updates. Nothing says the register's employment is a year behind. A test across all areas since ([gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md)) finds that in market industries a large part of GVA does follow jobs a year late.
- **No ONS document says these figures shouldn't be used to study regional or local economies.** The strongest cautions are about small-area GVA (below local authority), about GDP per head where people commute, and about the provisional year. The 2019 QMI says ONS can't put standard errors on the figures, so "the reliability of the estimates is measured by the extent of revisions". That's this chunk's approach, in ONS's own words.
- **The QMI went unrevised for five and a half years.** The balanced GVA QMI says "last revised 27 June 2019" in every capture from 2020 to now. Bulletins pointed to it up to April 2024; from April 2025 they point to a new regional GDP QMI (January 2025). December 2019, the edition with the most revisions, documented no change to the balanced GVA method.

## What was read

25 documents in 134 versions, 12,495 paragraphs. Everything was fetched by `code/gva_vintages/09_documents.R` (functions in `functions_documents.R`) and kept in `local/gva_vintages/docs/`. Each page was turned into paragraphs with the section it sits in; contact details and page furniture were dropped. Past versions of pages ONS overwrites came from the Wayback Machine, as did two PDFs that have gone from their original addresses. Versions of the same page were compared paragraph by paragraph.

| Kind | Documents | Versions read |
|---|---|---|
| Bulletins | One per edition, December 2017 to September 2026 | 9 editions, plus 7 superseded versions (December 2018 ×3, May 2021 ×2, April 2025 ×2) |
| QMIs | Regional GVA (balanced), last revised June 2019; regional GDP, January 2025 | 25 and 3 (live page plus Wayback captures) |
| Methods | Methodology guide (June 2019); regional accounts methods page; modelling and estimation (2018); the paper that set up the balanced measure (2017, PDF); quality assurance of administrative data (2017, which covers only self-employment tax data); revisions analysis for NUTS1 (2017); finance industries (2018) | One each |
| Plans and guides | Plan of proposed actions (2018); user guide to subnational statistics (2022) | 8 and 11 |
| Regulator | Office for Statistics Regulation assessment of regional GVA (2017, PDF) | One |
| Blue Book articles | 2023: impact on GDP, industrial analyses. 2024: advanced aggregate estimates. 2025: globalisation, proposed changes, introduction, industrial analysis | One each |
| Small-area GVA | Article (2021), bulletin (2025), dataset page | One each |
| Dataset pages | This dataset (live and past versions, 15 distinct texts); quality metrics | 52 and 1 |

The register of every version, with its address and date, is in `outputs/doc_register.csv`. Paragraphs that changed between versions are in `outputs/doc_changes.csv`.

**Quotations are checked by code.** Every quotation below is in `code/gva_vintages/inputs/doc_quotes.csv`, with the document it comes from. The script checks each one word for word against the stored text, allowing only for spacing, quote marks, dashes and capitals, and stops if any isn't found. The checked list, with addresses, is `outputs/doc_quotes.csv`. Quotation numbers (q01 and so on) refer to it.

## Pharmaceuticals, September 2026 (cases 2, 3 and 4)

**What the data showed.** The September 2026 edition raised UK pharmaceutical GVA by £38.3 billion over 2015–2023 (29%). It landed in a few ITL3 areas: Cambridgeshire, Cheshire East, central London, Durham, West Sussex and Hertfordshire. No pharmaceutical jobs appeared. In Westminster and Camden, research and development was cut at the same time.

**What ONS said.**

- The edition is consistent with Blue Book 2025 (q08).
- Blue Book 2025 included a "globalisation review of the pharmaceutical industry". Its main points list "reclassifications from services to manufacturing" (q06).
- The reason: "Several MNEs involved in the production of pharmaceutical products are currently classified to the research and development (R&D) industry because of the high number of R&D employees compared with those in manufacturing." (q04) And: "we have identified businesses mis-classified to the R&D industry and have reclassified them accordingly." (q05)
- The size, nationally: average growth of pharmaceutical GVA "rose from 2.9% to 5.0% between 2005 and 2022" (q07), and from 2.1% to 5.4% over 2012–2022 (q44). A chart is titled "Globalisation changes show noticeable increase to the industry from 2012" (q43).

**How it fits.**

- The timing matches. In the regional data, the national revision is £228 million for 2012, then £1,585 million for 2013, £2,026 million for 2014, and rises to £6,839 million for 2022 (`outputs/uk_revisions.csv`, from `10_revisions.R`).
- The research cuts in Westminster and Camden fit a reclassification from research to manufacturing. Nationally, research and development rose too, by £34.6 billion over 2015–2023, so other Blue Book 2025 changes hid the transfer in the UK totals. It shows only where the reclassified firms are.
- It's the same kind of change as Southampton: which unit counts as the producer, and in which industry.

**What isn't documented.** Nothing says which firms were reclassified, or where in the UK their value went. Most likely it followed the reclassified businesses' sites on the register, through the usual sharing-out, but ONS doesn't say so. Wandsworth is still unexplained.

**What it changes for the dig.** The accounts test gets sharper. The question is no longer why GVA appeared, but whether the reclassified groups' UK companies hold value that fits the new levels, and from 2013. The candidates stay as in the case checks.

## Air transport in 2021 (cases 18–22)

**What the data showed.** UK air transport GVA for 2021 was −£2,867 million in the April 2023 edition and +£2,571 million a year later. Every region went negative, each by between 1.2 and 1.5 times its own 2020 figure.

**What ONS said.**

- The latest year of each edition is provisional. Every bulletin since December 2017 says how it's made, in nearly the same words. In April 2023: "Regional industry estimates for the components of income and production in 2021 have been calculated by applying growth in gross domestic product (output) industry figures, and then constraining these to sum to the income and production component totals." (q01)
- Blue Book 2023 was the first to estimate 2021 through the supply and use tables, "estimating 2021 for the first time using the supply and use tables (SUTs) framework" (q10).
- Blue Book 2024 says that once balanced, air transport's current-price GVA "fell but was not negative" (q09). It also says ONS "reviewed the air transport industry" with 2022 data (q38). The April 2025 edition, which carries Blue Book 2024, cut UK air transport for 2022 from £5,809 million to £3,608 million.

**How it fits.** Fully. The negative 2021 was a national figure in an unbalanced year, carried into every region by the provisional-year method. What's left for Luton (the East's 2020 above its 2019) isn't explained by any document.

### The provisional year in general

ONS says the newest year is made from national output growth by industry, then constrained to totals. When it designed the balanced measure, its test version made the provisional year "by simply rolling forward the regional proportions for each component" (q54). If that were all, every area would grow at the same rate within an industry in that year. `10_revisions.R` tests this for every edition, using the most detailed industries and areas with at least £20 million. It measures how spread out areas' growth rates are within each industry, as the interquartile range of the ratio to the year before.

| | Spread in the latest year | Spread in the year before | Latest as a share of the year before |
|---|---|---|---|
| ITL1 (9 editions) | 0.054 | 0.097 | 39–83% (median 57%) |
| ITL3 (8 editions) | 0.153 | 0.202 | 54–101% (median 75%) |

The first two columns are medians across editions.

- At ITL1 the newest year is less spread out in every edition. At ITL3 it is in seven of eight; in May 2022 it's the same as the year before. In no edition does any industry have every area growing at the same rate.
- So the provisional year isn't a pure projection. Constraining to income and production totals, and whatever regional data ONS has early, add some variation. It carries less regional information than other years, though, and is revised when the year is balanced.
- **For the search (step 3):** score each edition's newest year separately. A large revision to a provisional year says less about a place than one to a balanced year.

The full table, by edition, level and industry, is `outputs/latest_year_test.csv`.

## Lancashire, December 2019 (case 8)

**What the data showed.** In December 2019 only, aircraft and machinery GVA moved from Mid to East Lancashire, while Lancashire's total stayed put. Jobs data show the slip.

**What ONS said.**

- How the lower levels are made. Balancing is done at NUTS2 and 33 industries (q22). From December 2018, ONS used "administrative turnover data from Value Added Tax (VAT) records to inform the detailed industry breakdown of regional GVA to the NUTS3 and local authority levels" (q12). The QMI dates the use of VAT returns from reference year 2016 (q42).
- An earlier problem with the same step. A correction to the December 2018 bulletin, five days after release: "the methodology we have used to break balanced gross value added (GVA) estimates down from NUTS2 to NUTS3 level produces different results when applied to the detailed industry composition and to the components of income" (q11). ONS kept the industry version and withdrew the income components at NUTS3.
- December 2019's bulletin describes the method in general ("Regional indicator datasets are used to calculate regional proportions for each industry", q30) and documents no change to it.
- The fix, in general terms. May 2021: "For lower-level geographies, we have carried out a thorough quality assurance of the administrative data used to allocate most industries, which has produced more stable and reliable time series at these levels." (q13)

**How it fits.** Partly documented. The step that went wrong (sharing NUTS2 values between NUTS3 areas) is described, it had gone wrong once before, and the edition that undid December 2019's swings says it cleaned the data for that step. Nothing names Lancashire, or any of the 49 large December 2019 revisions that May 2021 mostly undid (plan, section 2). The December 2019 bulletin also says avoidable errors are rare and "made clear when they are discovered and corrected" (q33). This one wasn't flagged as an error.

## Mid and East Antrim, December 2019

This was the Southampton report's second case. It wasn't in the ten, but the documents explain one of its editions.

| Food, drink and tobacco, £ million | 2015 | 2016 | 2017 | 2018 |
|---|---|---|---|---|
| Northern Ireland, December 2018 | 1,513 | 1,689 | 1,460 | |
| Northern Ireland, December 2019 | 2,446 | 2,430 | 2,449 | 2,186 |
| Northern Ireland, May 2021 | 2,158 | 1,886 | 1,357 | 1,036 |
| Mid and East Antrim, December 2018 | 361 | 578 | 347 | |
| Mid and East Antrim, December 2019 | 1,660 | 1,702 | 1,644 | 1,117 |
| Mid and East Antrim, May 2021 | 1,151 | 845 | 522 | 88 |

- December 2019 kept Mid and East Antrim's food, drink and tobacco at about £1.6 billion through 2017, after the factory closure the Southampton report found. It raised Northern Ireland's total by a similar amount.
- May 2021 says ONS "addressed some specific issues with the water and tobacco industries, mostly affecting Scotland and Northern Ireland" (q45). The next edition cut 2017 to £522 million.
- So the "£1 billion until 2016, then a fall" story in the Southampton report is the later editions' version. December 2018 had a much lower level throughout, and December 2019 had no fall until 2018.

## The one-year lag (cases 13 and 14)

**What the data showed.** In Cheshire West and at Heathrow, GVA moved about a year after the jobs did.

**What ONS said.**

- The Annual Business Survey collects data for a whole firm; "regional results are compiled through a regression model that apportions data to individual sites (local units)" (q14). The model "uses information held on the IDBR for local unit employment" (q16).
- "BRES data are also used to update the Inter-Departmental Business Register (IDBR)" (q15).
- The QMI: "Where no recent estimate is available, the previous year's data may be used to model a regional distribution" (q02), and "some datasets are lagged to the extent that they are never available for the provisional (latest) year" (q03).
- One source is documented as a year behind: self-employment income from tax returns is "lagged by a year compared with the published GVA data" (q19). That's not the source in either case.
- The regulator's 2017 assessment quotes the Allsopp review (2004) on this sharing-out step: "this methodology [for apportionment] appeared to be a significant source of volatility and uncertainty in the estimates of R-GVA" (q49).

**How it fits.** There's a documented route: survey value is shared between a firm's sites by register employment, and BRES updates the register. If the register used for year t's sharing holds employment from year t−1, value would follow jobs a year late. No document says that it does.

**Tested since, across all areas** ([gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md)). In market industries, GVA follows jobs partly a year late: where it follows a jobs step at all, it makes about 43% of the move in the step year, against about 72% if value tracked when the work moved. In public services, which ONS places by BRES employees directly, it's on time. The timing is undocumented; the mechanism above is the likely cause.

## Other things the documents say that bear on the cases

- **Where research is placed.** Only the largest R&D performers say which sites do their R&D. For the rest, about 22% of the total, ONS uses "the county region code for each of these businesses on the business register as a proxy for where their R&D is being performed" (q17). So R&D can sit where a firm is registered, not where its labs are. That bears on the London research figures in cases 2–4, and on Cheshire West (case 13).
- **Hand adjustments.** "Manual adjustments can be made where the automated process produces results that conflict with perceived economic reality." (q20) The figures go through peer review by "volunteers from devolved government organisations who possess knowledge of the economy of their local area" (q31). Neither is logged anywhere public.
- **Industry groupings change for disclosure.** Smaller areas get fewer industries "to safeguard against the identification of individual company information" (q29), and April 2025 regrouped industries at every level after the geography changed (q47).

## What the data files themselves say

Read 23 November 2026 from every file's Information, Notes, Notice and Correction sheets: 379 lines in the 15 files, in `outputs/ons_notes.csv` (from `code/gva_vintages/02_read_all.R`). Quotations here are copied from that table.

- **Two standing statements, in every file since May 2022:** "The latest year's data are provisional." and "Workplace-based estimates are allocated to the region in which the economic activity takes place." The second is ONS's own statement of the rule the booking cases test: value goes where the work is done, not where a firm is registered or books its sales.
- **Deflators.** The files say implied deflators "are not true regional price indices, owing to the use of national prices in the deflation of GVA(B) data". This matters for real-terms series only.
- **Suppression never touches current prices.** The current-price figures this chunk uses are complete in every final file. Flags are only on deflators and chained volumes:
  - "c", to avoid "identification of individual company information": 67 deflators, May 2022;
  - "u", "suppressed due to low reliability": 68–89 deflators in April 2023 and April 2024, and 26 cells in each of three volume tables in April 2025;
  - in September 2026, 243 deflators, now "suppressed due to uncertainty".
- **Corrections, as the files record them,** match the bulletins (timeline below), with one more. The file of 19 December 2018 says rows 6086 to 9319 of table 3b had held "chained volume measure (CVM) index data" instead of "CVM pounds millions data".
- **September 2026 was completed in November.** The file of 23 September 2026 had every area inside eight ITL2 subregions suppressed; the replacement of 13 November 2026 filled them (q28), and it's the file this chunk uses. Three areas in the cases are inside them:
  - the leasing area (West of England, and North Somerset);
  - Swindon (Gloucestershire and Wiltshire);
  - Wiltshire, one of the unexplained pharmaceutical areas.
- **Nothing else in the files** warns about using the figures for regional economies.

## What ONS says about reliability

Dan's question: did ONS ever say these figures aren't good for examining regional economies? Not in those terms, and not in any of the 15 data files, bulletins or QMIs. These are the cautions it does give, from strongest to weakest.

| What | Where | Quotation |
|---|---|---|
| Accuracy can't be measured, so revisions stand in for it | Balanced GVA QMI, June 2019 | q34: "it is not currently possible to define the accuracy of the estimates in terms of detailed statistical properties, for example, through their standard errors. Therefore, the reliability of the estimates is measured by the extent of revisions." |
| Not revised doesn't mean right | Same | q35: "A value can be reliable (as in not revised) without being accurate." |
| Small areas: don't compare them one by one | Small-area GVA, 2021 and 2025 | q40: "We do not recommend comparing individual LSOA, DZ and SOA data directly." q39: "We advise caution when making comparisons between data at granular (building block) level." |
| The regional Annual Business Survey isn't a time series | User guide, 2022 | q25: "these estimates can be volatile in terms of annual movements and are not designed to be used as a time series" |
| GDP or GVA per head, where people commute | Every bulletin since December 2017 | q23: "They should therefore be used with caution." |
| The provisional year | User guide, 2022; every bulletin | q26: "This explains why the estimates for this provisional year are subject to higher levels of uncertainty." |
| Assumptions weaken in small areas | Modelling and estimation, 2018 | q18: "this assumption loses credibility when applied to smaller geographic areas" (of self-employment income placed by home address) |
| Too volatile to trust | Methodology guide, 2019 | q21: survey results with a coefficient of variation of 50 or more are treated as "too volatile to be trustworthy" in the balancing weights |
| The pandemic years | Bulletins, May 2022 and April 2023 | q24: the spread of growing and shrinking industries "is a major cause of variation between areas of the UK. It is important to bear this in mind when interpreting the regional results during this period." |
| Errors that misled | April 2025 and September 2026 corrections | q27: the error "gave a misleading picture of economic growth in the region"; q28: areas suppressed "to avoid releasing potentially misleading information" |

- The warning Dan remembers may be the small-area one (q40), which is close in spirit. It applies to neighbourhoods (LSOAs), though, not to ITL3 areas or local authorities. Or it may be the regulator's, below.
- Nothing warns that an area's figure for one industry can depend on how one firm is classified, or can move between editions by more than its own size. The cases show both.

### What the regulator said, 2017

The Office for Statistics Regulation assessed regional GVA in 2017, before the balanced measure replaced the income and production measures. ONS's "plan of proposed actions" (2018) was its reply.

- Its test for accuracy and reliability is "we are confident that the patterns shown by the statistics reflect real-world phenomena, and are not artefacts of the way that the statisticians have assembled the statistics" (q51). That's the question this chunk asks of each case.
- On sharing a firm's survey data between its sites, it quotes the Allsopp review (2004): "this methodology [for apportionment] appeared to be a significant source of volatility and uncertainty in the estimates of R-GVA" (q49).
- Users told it they worried about "apportioning GVA to regions where there is relatively sparse source data about an industry ... and where the quality of the Business Register data may be questionable" (q52).
- One requirement: "Better convey whether revisions have provided more news than noise and which estimates display significant volatility" (q50). ONS's answer, a revisions analysis published in 2017, tested revisions to the totals of NUTS1 regions only (q55), not areas within regions or industries within areas.
- The balanced-measure paper is frank about hand adjustments: "No statistical plan survives contact with the data." (q53)

## Timeline: what each edition documented

From each bulletin's sections on revisions, quality and corrections. "Blue Book" is the national accounts edition the regional figures are constrained to.

| Edition | Blue Book | Changes documented | Corrections |
|---|---|---|---|
| Dec 2017 | 2017 | First balanced GVA. Extra industry detail for NUTS1 and NUTS2 only (q32) | None |
| Dec 2018 | 2018 | Industry detail for NUTS3 and local authorities, split using VAT turnover (q12). NUTS 2018 boundaries in Scotland and Northern Ireland. Housing associations reclassified in Wales, Scotland and Northern Ireland. Finance industries | 12 Dec 2018: growth rates in the text. 17 Dec 2018: NUTS2 to NUTS3 split (q11). 19 Dec 2018: table 3b's volume rows held index values (the file's own correction sheet). 11 Jul 2019: Fife and Perth and Kinross left out of city regions (q46) |
| Dec 2019 | 2019 | First regional GDP. No change to the balanced GVA method | None |
| May 2021 | 2020 | ITL codes. Allocation of non-market capital consumption. Water and tobacco, Scotland and Northern Ireland (q45). New Scottish subregions from collected data. Quality assurance for lower-level geographies (q13). Consumer taxes in GDP | 1 Jun 2021: processing errors in a table and in datasets below ITL2. 11 Jun 2021: chained volume measures at ITL3 and local authority level (q37) |
| May 2022 | 2021 | Nine pandemic subsidies | None |
| Apr 2023 | 2022 | Non-market education (ITL1 and ITL2). Armed forces. Pandemic subsidies allocated more fully | None |
| Apr 2024 | 2023 | New research and development survey sample. Education at ITL3 and local authority level. Banking (FISIM) | None |
| Apr 2025 | 2024 | ITL 2025 areas and new industry groupings (q47). GDP deflation. A warning about producer price index errors | 29 May 2025: GDP deflation. 10 Oct 2025: chained volume measures at ITL3, mostly mining (q27) |
| Sep 2026 | 2025 | GDP deflation. Agriculture reviewed for all years (q48). NHS prescription charges in health | Published with eight ITL2 subregions and everything inside them suppressed; completed 13 Nov 2026 (q28) |

- The corrected bulletin of May 2021 (11 June) changed how many ITL3 areas grew in real GDP per head in 2019 from 45 to 111 of 179. The first two versions of the bulletin are kept, so the change can be seen.
- National changes in each Blue Book reach every region, but the regional bulletins mostly don't mention them. The September 2026 bulletin says nothing about pharmaceuticals; that's only in a Blue Book article.

## What this means for the rest of the work

- **The method is ONS's own.** ONS measures the reliability of these figures by their revisions (q34), and the regulator asked it to say which estimates are volatile (q50). ONS's own analysis stopped at NUTS1 totals. This chunk does the same thing for areas within regions and industries within areas.
- **Mark every case as documented, partly documented or not.** So far:
  - documented: pharmaceuticals, September 2026 (nationally, not regionally); air transport, 2021; Mid and East Antrim tobacco, December 2019 (in general terms);
  - partly documented: Lancashire, December 2019 (the fix, not the fault);
  - not documented: Heathrow's jobs moving in 2015 (a register change), December 2019's other reversals, and the four booking cases (15, 23, 24, 26);
  - mechanism documented, timing not: the one-year lag, now confirmed in the data for market industries.
- **Score the provisional year separately** in the search.
- **ONS publishes the quality metrics** it uses to weight the income and production measures, by region, industry and year (`regionalgrossvalueaddedbalancedqualitymetrics`, latest 23 September 2026). They could be compared with how much each cell is later revised. Not downloaded yet.
- **Not read yet:** the local authority tables' notes sheets, the city and enterprise regions dataset's corrections, Blue Book 2019's change articles, the finance industries article (fetched, not read closely), and the older production-approach papers listed on the regional accounts methods page. No document read so far says how VAT turnover is placed in areas, or which year's register employment is used to share out survey data; those are the two details that would settle Lancashire and the lag.

## Sources

All ONS pages are on www.ons.gov.uk and were read on 18 November 2026; past versions are from the Wayback Machine (web.archive.org). Addresses for every version are in `outputs/doc_register.csv`.

- ONS, *Regional economic activity by gross domestic product, UK* (bulletins, 1998 to 2018 onwards), and *Regional gross value added (balanced), UK* (1998 to 2016 and 1998 to 2017).
- ONS, *Regional gross value added (balanced) QMI* (last revised 27 June 2019) and *Regional economic activity by gross domestic product QMI* (14 January 2025).
- ONS, *Regional accounts methodology guide: June 2019*; *Analysis of the extent of modelling and estimation in regional gross value added* (28 March 2018); *Development of a balanced measure of regional gross value added* (2017, from the Wayback Machine).
- ONS, *Subnational economic activity statistics: user guide* (18 August 2022).
- ONS, *Blue Book 2025: Globalisation* (19 August 2025); *Impact of Blue Book 2023 changes on gross domestic product* (1 September 2023); *Blue Book 2024: advanced aggregate estimates* (7 August 2024).
- ONS, *Small area gross value added estimates, UK: 1998 to 2023* (22 September 2025) and *Disaggregating annual subnational gross value added to lower levels of geography: 1998 to 2020*.
- ONS, *Revisions analysis on regional gross value added for NUTS1 level regions* (2017); *Quality assurance of administrative data (QAAD) report for regional gross value added (GVA): October 2017*.
- Office for Statistics Regulation, *Assessment Report 335: Statistics on Regional Gross Value Added* (2017, from the Wayback Machine).
