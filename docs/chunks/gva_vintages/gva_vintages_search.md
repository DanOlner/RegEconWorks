# Regional GVA across editions: corrections, geography, matched series and the search

Run 19 November 2026 by Claude Code, at Dan's request: the ONS data and geography work, done before the Companies House cases so they have a ranked list to build on. This covers the plan's steps 1 to 3 (scripts 05 to 08, 10, 13 and 14 in `code/gva_vintages/`). The cases, the documents and the lag are in [gva_vintages_case_checks.md](gva_vintages_case_checks.md), [gva_vintages_documents.md](gva_vintages_documents.md) and [gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md).

**In short.**

- **Corrections.** The six corrected files did what their notices said, plus two changes nobody announced: 23 current-price cells changed at ITL2 in October 2025, and real-terms land transport in Inner London West flipped sign for 1998–2019 in the completed September 2026 file.
- **Geography.** Across 2016 to 2021, 177 of 179 ITL3s are unchanged (the Dorset pair isn't). Across 2021 to 2025, 157 of 179 are unchanged and the rest form 11 groups usable as wholes. Every check agrees except where noted below.
- **Real terms.** Chain-linking rebuilds ONS's ITL1 totals from ITL2 almost exactly, but not ITL2 from ITL3, so merged groups get current-price series only.
- **Series.** 167 ITL3 units (155 unchanged areas, 12 merged groups) and 46 industry blocks line up across all eight editions from December 2018.
- **The search.** 415 of 7,682 area-industries are candidates. December 2019 dominates: 296 of them have their biggest change in that edition, and 123 look like slips it made and May 2021 undid. The Southampton report's two cases come out 2nd and 4th without being looked for, and most of the ten cases are in the top 60.
- **For the accounts dig.** 27 area-industries have the booking signature. After sorting the top 74 by hand, 14 can clearly be tested with accounts, three of them new leads (Swindon energy, Southampton cruise lines, Honda's Swindon plant closure).

## 1. Corrections (05_corrections.R)

Each corrected file against the one it replaced, cell by cell (`outputs/corrections_summary.csv`, `corrections_largest.csv`).

| File | What changed | Matches the notice? |
|---|---|---|
| Dec 2018, 2nd | NUTS1 deflators re-rounded (25,856 cells); 94 NUTS2 deflators that had been missing | Yes |
| Dec 2018, 3rd | 54,573 cells of the NUTS3 real-terms table (£ million) had held index values | Yes |
| May 2021, 2nd | 23 real-terms index cells at ITL1 | Not described |
| May 2021, 3rd | 'UK less Extra-Regio' had carried Extra-Regio's code (TLZ), now UKX; 2019 real growth recomputed for all 179 ITL3s | Yes |
| Apr 2025, 2nd | Real-terms figures for all 182 ITL3s (7 industries, 1998–2023, median 1.6%) and the 15 new ITL2s | Yes, except 23 **current-price** cells at ITL2 (households, North East) also changed; the notice says no current-price data changed below ITL1 |
| Sep 2026, completed | The suppressed areas filled in (21,384 ITL2 and 44,226 ITL3 cells in each of the four tables) | Yes, except real-terms land transport (SIC 49) in Inner London West **changed sign** for 1998–2019 (−£1,828 million for 2014, against +£1,828 million before), while current prices and the deflator didn't move. Not mentioned; looks like an error |

## 2. Geography (06_geography.R, functions_geography.R)

The files use four geographies: NUTS 2013 (December 2017, levels 1 and 2 only), NUTS 2016 (December 2018 and 2019), ITL 2021 (May 2021 to April 2024) and ITL 2025 (from April 2025). Each break was checked four ways, as planned: borders, codes and names, ONS's lookups (2021 to 2025) and data totals.

**The border check.** The rewrite of `intersect_makelookup()` measures every overlap both ways on land both boundary files cover. A piece is a sliver only if every part of it is small (under 1% of both areas and under 1 km²) and thin (gone when shrunk by 100 m). Tests on made-up squares pass, as do the known cases: Southampton unchanged; the Dorset pair, South West Wales, and Camden, Westminster and the City changed. Overlap shares split cleanly: slivers are all under 0.7% of either area, and real overlaps are either near-complete or clearly partial.

| Break | Level | Unchanged | Groups (usable only as wholes) |
|---|---|---|---|
| NUTS 2013 to 2016 | 2 | 38 | Eastern and South Western Scotland to Eastern, West Central and Southern Scotland |
| NUTS 2016 to ITL 2021 | 3 | 177 | Dorset: Bournemouth and Poole, and Dorset CC, to Bournemouth, Christchurch and Poole, and Dorset |
| ITL 2021 to 2025 | 3 | 157 | South Yorkshire (split in 3), Suffolk (4), Hertfordshire (2), Berkshire (2), the Bristol area (2); Cumbria; Camden with Westminster and the City; two Welsh pairs; the Highlands with Helensburgh; Glasgow with North Lanarkshire |
| ITL 2021 to 2025 | 2 | 31 | 6 groups (North East, East Anglia, the South West, Wales, two in Scotland) |
| Every break | 1 | All 12 | None |

**Where the checks disagree.**

- **Glasgow and North Lanarkshire (Dan decided on 19 November 2026 to keep the strict rule).** A strip of land about 1.5 km by 0.5 km near Gartcosh (0.19 km², 0.11% of Glasgow) moved from Glasgow to North Lanarkshire between the 2021 and 2025 boundary files. ONS's lookups call both areas unchanged, and the data gap is 0.0%. Under the reject rule as agreed, the two count only as a pair across 2025.
- **Lough Neagh.** One piece, 1.45 km² from Mid Ulster to Antrim and Newtownabbey, is the council line through the lough drawn differently in the two files: water, not land. It's a named exception in the script, checked by code to lie within the lough. The rest of Northern Ireland's apparent differences were long thin strips along borders drawn up to 200 m differently in the 2025 file, which the part-by-part sliver test correctly ignores.
- **Data gaps on unchanged areas.** South Ayrshire (+26%), South Lanarkshire (+20%) and Scottish Borders (+18%) jumped between December 2019 and May 2021 with no border change. The May 2021 bulletin says ONS replaced modelled figures for the new Scottish subregions with collected data, so this is a method change, not geography.
- **Codes.** 163 ITL3s changed code but not name or border in 2021 (UK to TL), and 34 more in 2025; Northern Ireland was renumbered in 2021. Codes alone would wrongly break those series.

## 3. Real terms (07_real_terms_test.R)

Each published ITL2 rebuilt from its ITL3s, and each ITL1 from its ITL2s, by chain-linking (each year's growth weighted by the members' current-price GVA the year before), in all 15 files.

| Rebuilt | All-industry totals within 0.1 points of ONS's growth | Median gap |
|---|---|---|
| ITL1 from ITL2, older geographies | 100% | under 0.002 points |
| ITL1 from ITL2, 2025 geography | 82–100% | 0.001 points |
| ITL2 from ITL3 | 32–74% | 0.03–0.17 points a year |

- The method is right (ITL1 matches almost exactly), but ONS makes ITL3 real-terms figures separately from ITL2, so they don't add up. So, as the plan said: real-terms series run across a break only for unchanged areas, and merged groups get current prices only.
- The test also catches both real-terms corrections. In the first two May 2021 files, 96% of 2019 comparisons were out by more than 0.1 points; the corrected file brought that down to the usual level.

## 4. Matched series (08_series.R)

| Level | Units | Industry blocks | Editions |
|---|---|---|---|
| ITL3 | 155 unchanged areas, 12 merged groups | 46 | Dec 2018 to Sep 2026 |
| ITL2 | 30 unchanged, 5 merged | 72 (66 also in Dec 2017) | Dec 2017 to Sep 2026 |
| ITL1 | 12 unchanged | 81 | All |

- Blocks are the industry groups every edition can produce, built from SIC divisions. Imputed rent is kept as its own block.
- Each edition's most detailed industries add up to its total (median gap 0.02% at ITL3), and the units add up to the UK.

## 5. The search (10_revisions.R, 13_within_edition.R, 14_candidates.R)

**Across editions.** Every unit, block and year, each edition against the one before. Each revision is split into a national part (the unit's share of the UK revision for that block) and a local part. Revisions of more than 5% of the area's GVA, balanced years only:

| Edition | Dec 2019 | May 2021 | May 2022 | Apr 2023 | Apr 2024 | Apr 2025 | Sep 2026 |
|---|---|---|---|---|---|---|---|
| Revisions over 5% of the area's GVA | 810 | 306 | 17 | 64 | 8 | 0 | 106 |
| Local part over 5% (can exceed the total where the national part ran the other way) | 776 | 305 | 0 | 66 | 8 | 0 | 97 |

**Within the latest edition.** Movements against the same industry nationally, so prices and national revisions drop out: 85 area-industries have a step and 66 a spike worth at least 1% of their area's GVA. GVA per job against Great Britain uses three-year averages ([the lag illusion](gva_vintages_lag_illusion.html)); 232 area-industries are persistently 3 times Great Britain's or a third of it.

**Candidates.** 415 area-industries score at least 3% of their area's GVA on one measure, or have the booking signature (`outputs/candidates.csv`, with a description made by rule for each). The suggested kinds are by rule and need checking by hand:

| Suggested kind | Candidates | Biggest change in Dec 2019 |
|---|---|---|
| Allocation slip? (revised and reversed, December 2019 or its undoing) | 123 | 76 |
| Imputed rent (modelled; accounts can't test it) | 28 | 28 |
| Booking? (GVA per job persistently far above Great Britain's) | 27 | 13 |
| Real event? (a step with ordinary GVA per job) | 9 | 6 |
| Revised (other) | 228 | 173 |

**December 2019 is the story.** It has 296 of the 415 candidates, all 28 imputed-rent ones among them. The top candidate is Wandsworth: December 2019 cut its whole GVA for 2014 from £12.3 billion to £7.0 billion (−43%), imputed rent from £4.8 billion to £2.1 billion. The area and its borders are the same in both editions. Nothing in the December 2019 documents explains it ([gva_vintages_documents.md](gva_vintages_documents.md)).

**The ten cases.** Their ranks: Lancashire (case 8) 3rd, 6th and 9th; Cheshire East pharmaceuticals (2) 5th; Humber (26) 7th; Milton Keynes (24) 8th; Lambeth (23) 13th; Wandsworth pharmaceuticals (3–4) 30th; Cambridgeshire (2) 47th; Luton (18–22) 60th; Cheshire West (13) 92nd; Heathrow (14) 98th; the Bristol leasing (15) 128th. Camden and Westminster's pharmaceuticals don't score as a merged group, because the group's total GVA dilutes them. The Southampton report's cases come 2nd (Mid and East Antrim) and 4th (Southampton).

**Booking signatures not among the ten** (before the hand sort; section 7 sorts them: Bexley and Greenwich turned out to be part of December 2019's London reallocation, and Anglesey looks capital-heavy, not booked):

| Rank | Area | Industry | What the scores say |
|---|---|---|---|
| 11 | Swindon | Energy and water | GVA per job 3.4 times Great Britain's; Dec 2019 revised 2009 by +£974 million |
| 14 | Isle of Anglesey | Transport | 3.5 times; Sep 2026 revised 2022 by −£101 million (8% of the area's GVA) |
| 16 | Southampton | Transport | 6.0 times; drifting revisions |
| 21 | Bexley and Greenwich | Real estate (excluding imputed rent) | 4.5 times |
| 22 | Thurrock | Wholesale | 3.0 times; Sep 2026 revised 2022 by −£235 million |
| 18 | West Sussex (South West) | Petroleum, chemicals, pharmaceuticals | 5.3 times (the pharmaceuticals reclassification) |
| 45 | West Lothian | Research and development | Booking signature |

## 6. Mirror pairs (10_revisions.R)

A large local revision (at least £50 million and 2% of the area's GVA) matched by an opposite one of similar size in the same edition and year: in another area and the same industry (value moved between places), or the same area and another industry (value moved between industries). A pair counts only if the same partner recurs for three or more years of data, or is in the same region and matched within 20% (`outputs/mirror_pairs.csv`).

| Edition | Dec 2019 | May 2021 | May 2022 | Apr 2023 | Apr 2024 | Sep 2026 |
|---|---|---|---|---|---|---|
| Between places | 615 | 173 | 5 | 39 | 22 | 42 |
| Between industries | 302 | 41 | 0 | 3 | 1 | 5 |

The largest, summed over the years of data each affects:

- **Imputed rent, December 2019:** about £25 billion moved from Wandsworth to Camden, Westminster and the City.
- **Lancashire machinery:** December 2019 moved it from Mid to East Lancashire, and May 2021 moved it back (case 8, now seen from both sides).
- **London finance, December 2019:** about £17 billion from Kensington and Chelsea to Tower Hamlets, and £10 billion from Haringey and Islington to Tower Hamlets.
- **Flintshire and Wrexham and Cardiff, May 2021:** about £7 billion of machinery moved back to Flintshire.
- **Essex machinery, September 2026:** about £6 billion moved from Essex Thames Gateway to Heart of Essex, an allocation change no document mentions.

## 7. Sorted by hand

The top 50 candidates and every booking or real-event one, 74 in all, were sorted by hand into the plan's kinds. Each used a dossier of evidence (`outputs/candidate_dossier.csv`): the worst year's value in every edition, the area's BRES jobs in the industry, GVA per job and the mirror partner. The kinds, with confidence and the evidence in a sentence, are in `code/gva_vintages/inputs/candidate_kinds.csv`, which `14_candidates.R` reads, so the sort survives reruns. Firm names in it are guesses, marked as such.

| Kind | Sorted | Accounts can test | Might |
|---|---|---|---|
| Booking rule (who counts as the producer, or which industry) | 24 | 10 | 14 |
| Allocation rule (which area gets a firm's value) | 15 | 1 | 5 |
| ONS error (a slip later undone, all from December 2019) | 15 | 0 | 0 |
| Method change (edition-wide: December 2019's London reallocation, agriculture, public sector) | 12 | 0 | 0 |
| Real event | 6 | 3 | 2 |
| Real, capital-heavy (high value per worker that is real: a paper mill, a port) | 2 | 0 | 2 |

**What the sort says.**

- **Most of the biggest changes can't be tested with accounts.** December 2019 alone gives 15 slips later undone and most of the method changes. These belong in the report as the main finding about re-measurement, not in the dig.
- **Booking is the commonest kind among what accounts can test.** These are value booked where a firm's head office or trading arm is, with GVA per job several times Great Britain's.
- **Real events are few.** The clearest new one is Swindon machinery: jobs fell from 5,100 to 1,200 and GVA stepped down in 2021, when Honda's car plant closed.

**For the accounts dig: accounts can test these (high or medium confidence).**

| Rank | Area | Industry | Kind | Case | Firms (guesses unless a case) |
|---|---|---|---|---|---|
| 2 | Mid and East Antrim | Food, drink, tobacco | Real event | Southampton report | Done there |
| 4 | Southampton | Food, drink, tobacco | Booking | Southampton report | Done there |
| 5, 18, 30, 47 | Cheshire East, West Sussex (SW), Wandsworth, Cambridgeshire | Pharmaceuticals | Booking (Blue Book 2025) | 2, 3–4 | AstraZeneca, GSK |
| 7 | North and NE Lincolnshire | Refining, chemicals | Allocation | 26 | Phillips 66, Prax Lindsey |
| 8 | Milton Keynes | Motor trades | Booking | 24 | Volkswagen Group UK, Mercedes-Benz UK |
| 11 | Swindon | Energy | Booking | New | An energy supplier's head office (Npower?) |
| 13 | Lambeth | Wholesale | Booking | 23 | Shell trading companies |
| 16 | Southampton | Transport | Booking | New | Cruise lines (Carnival UK?) |
| 92 | Cheshire West | Research | Real event | 13 | Shell Research |
| 128 | Bath, North Somerset, South Glos | Leasing | Booking | 15 | ALD Automotive, Motability Operations |
| 303 | Swindon | Machinery | Real event | New | Honda of the UK Manufacturing |

Plus, at medium confidence and 'might': Essex machinery (Ford, September 2026's unexplained move), Solihull machinery (Jaguar Land Rover), Hounslow and Richmond broadcasting (Sky), Lewisham and Southwark and North Hampshire leasing, and East Surrey head offices.

## What's next

- **The case dig, in companieshouseopen.** Done 19 November 2026, including the three new leads: [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md) and [gva_vintages_case_others.md](gva_vintages_case_others.md).
  - Honda's closure in Swindon checks out cleanly.
  - Npower is too small for Swindon energy.
  - The Southampton lead's filings are Carnival plc's worldwide accounts, so it can't be tested.
- **December 2019.** Its revisions are the largest single finding: 15 slips undone in May 2021, and a reallocation of imputed rent, finance and real estate across London that stuck. That's a section of the report on its own.
- **Not done:** settling time is computed but not yet used, and the report itself.
