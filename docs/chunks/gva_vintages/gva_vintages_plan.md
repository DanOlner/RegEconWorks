# Plan: what changes when ONS re-measures regional GVA

Started 18 November 2026 by Claude Code (Fable 5.2), at Dan's request. **Status: in progress.** A first list of cases is in [gva_vintages_cases.md](gva_vintages_cases.md), and plans for the ten Dan picked are in [gva_vintages_case_plans.md](gva_vintages_case_plans.md). The first checks on those ten, which need no accounts, are in [gva_vintages_case_checks.md](gva_vintages_case_checks.md), with code in `code/gva_vintages/` (scripts 01 to 04 built, 18 November 2026). The documents step (section 4) is in [gva_vintages_documents.md](gva_vintages_documents.md) (script 09 built, 10 started, 18 November 2026). A test of whether GVA follows jobs a year late is in [gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md) (script 11), and a report on the GVA-per-job illusion it causes is [gva_vintages_lag_illusion.html](gva_vintages_lag_illusion.html) (script 12, rendered from `gva_vintages_lag_illusion.qmd`). Corrections, geography, matched series and the search (scripts 05–08, 10, 13, 14) are in [gva_vintages_search.md](gva_vintages_search.md) (19 November 2026). A rough first look (section 2) was run to make the plan concrete; its scripts were throwaway and will be rewritten in the repo.

**The idea.** The first chunk in this repo put sampling error onto regional GVA. This one looks at a different kind of uncertainty: the figures change because of how they're made and re-made. ONS re-publishes the whole history of regional GVA by industry every year, and sometimes corrects a release weeks later. Comparing every published file shows which numbers are solid and which depend on the edition you happened to download.

**Where it comes from.** A private report in the companieshouseopen repo (`~/Code/companieshouseopen/local/reports/southampton_cupertino/southampton_cupertino.html`, plan in `~/Code/companieshouseopen/claude/southampton_cupertino_plan.md`) took two places where the numbers pointed to a story:

- **Southampton:** food, drink and tobacco went from £8 million to £1,877 million for the same year (2021) between two editions, because ONS changed which unit counts as the manufacturer.
- **Mid and East Antrim:** the same industry fell from about £1 billion to about £100 million when a real factory closed.

This chunk asks how many more cases like these there are, what kinds they fall into, and what company accounts can say about each.

The plan has five steps, as Dan set them out:

1. Read every published file.
2. Match the areas across geography changes.
3. Search for striking patterns.
4. Plan the Companies House work for the cases found.
5. Build the R → Quarto → HTML pipeline.

Two parts were added on 18 November 2026, at Dan's request:

- a check of the areas from their borders, with a rule for rejecting areas that overlap across years (in section 3);
- a search of ONS's methods documents for how the measurement changed, and for what ONS says about how far the figures can be relied on (section 4).

## 1. Every published file

**The main dataset** is ONS's *Regional gross value added (balanced) by industry: all ITL regions*. Its "previous versions" page lists 14 superseded files plus the current one: 9 annual editions and 6 replacement files. All 15 are already downloaded in `~/Code/companieshouseopen/local/data/ons_regional_gva_vintages/`; this chunk's own script will download them again into `local/` here so the pipeline stands alone.

| File | Published | Edition | Data to | What it is |
|---|---|---|---|---|
| v1 | 20 Dec 2017 | Dec 2017 | 2016 | First edition. NUTS1 and NUTS2 only |
| v2 | 12 Dec 2018 | Dec 2018 | 2017 | Adds NUTS3 |
| v3 | 12 Dec 2018 | Dec 2018 | 2017 | Correction: implied deflators had been rounded to whole numbers |
| v4 | 19 Dec 2018 | Dec 2018 | 2017 | Correction: part of Table 3b held index values instead of £ million |
| v5 | 19 Dec 2019 | Dec 2019 | 2018 | |
| v6 | 26 May 2021 | May 2021 | 2019 | First with ITL codes |
| v7 | 4 Jun 2021 | May 2021 | 2019 | Correction: Extra-Regio rows in Tables 1a to 1d |
| v8 | 11 Jun 2021 | May 2021 | 2019 | Correction: 2019 real growth at ITL3 |
| v9 | 30 May 2022 | May 2022 | 2020 | |
| v10 | 25 Apr 2023 | Apr 2023 | 2021 | |
| v11 | 24 Apr 2024 | Apr 2024 | 2022 | Carries Blue Book 2023's changes |
| v12 | 17 Apr 2025 | Apr 2025 | 2023 | First on the 2025 ITL areas |
| v13 | 10 Oct 2025 | Apr 2025 | 2023 | Correction: deflation and chain-linking at ITL3, mostly mining and quarrying |
| v14 | 23 Sep 2026 | Sep 2026 | 2024 | Every area inside eight ITL2 subregions suppressed |
| current | 13 Nov 2026 | Sep 2026 | 2024 | The completed file |

There was no edition in 2020. The dates and correction notes come from the dataset's own version list on the ONS site.

**What each file holds.** From v2 on, twelve tables: for each of ITL1, ITL2 and ITL3, a chained volume index (a), chained volume in pounds (b), current prices (c) and implied deflators (d). All run from 1998.

**What to read.** Every table in every file, into one long table: file, edition, geography level, area code and name, industry, year, measure, value, and any suppression marker. The Southampton work read only Table 3c from each edition's last file.

The Information, Notes, Notice and Correction sheets are read too, into a table of their own, one row per paragraph. Section 4 uses them. `readxl` returns some of these sheets empty, so they need a reader that takes the cell text straight from the file.

**Reading problems already known:**

- Older files put footnote markers on year headers ("20173" is 2017 with note 3).
- Older files list each industry twice (as "10-12" and as "CA"); newer ones write "CA (10-12)".
- Sheet names change ("Table3c", "Table 3c", "Table 2d" with a stray space).
- The industry list changes. At ITL3 the April 2025 edition merged finance (64) with insurance (65–66), merged 74 with 75, and split other manufacturing into 31–32 and 33. ITL2 and ITL1 carry more detail than ITL3 (99 and 108 rows against 63).
- The real-terms tables use a different reference year in different editions (2016, 2018, 2019, 2022, 2023), so real pound levels can't be compared across editions. Growth rates and re-based indices can.

**Corrections get their own comparison.** Each corrected file is compared with the one it replaced: how many cells changed, where, and by how much. These are the errors ONS caught itself, and they show what an error looks like in the data.

**Sister datasets, for later.** They were published alongside and have their own version histories. Not in the first build unless Dan wants them:

- Local authority by industry (one file per region, from December 2018). Useful for step 2, because local authorities are the building blocks of ITL areas.
- City and enterprise regions by industry (12 superseded files, including corrections for a missing combined authority and missing Scottish councils).
- Income components (14 superseded files, several corrections).
- Before December 2017: the income-approach tables (the ONS site still has the December 2016 edition; older ones should be in the National Archives). A different method and older geographies, and, from memory, fewer industries below NUTS1. What they hold isn't checked yet. Worth a paragraph on what exists; matching them is a separate job.

## 2. What a first look found

Rough checks on 18 November 2026, to size the work. They use current prices at ITL3, the last file of each edition from December 2018, and areas matched by name only. Every figure here gets redone properly in step 3.

**The geography changes are bigger than they look.**

- December 2018 and December 2019 use NUTS codes (UK...); from May 2021, ITL codes (TL...). Between the December 2018 and May 2021 editions the 179 areas carry over, except that Northern Ireland's codes change and the two Dorset areas change, by their names ("Bournemouth and Poole" and "Dorset CC" become "Bournemouth, Christchurch and Poole" and "Dorset"). Which edition made the Dorset change isn't checked yet.
- April 2025 moves to the 2025 ITL areas: 182 ITL3s and 46 ITL2s (from 179 and 41).
  - 122 ITL3 codes carry over, four of them renamed.
  - 36 more keep their name and get a new code.
  - About 21 old areas and 24 new ones really change.
- **A matching name doesn't prove a matching area.** South West Wales keeps its name, and its 2015 total falls from £6.5 billion to £5.3 billion between the April 2024 and April 2025 editions. Of the 154 name-matched areas, it's the only one that differs by more than 5%.

**Revisions are large and uneven across editions.** Each edition against the one before, for detailed industries, over the years both cover:

| Edition | Middle revision of a cell | Area-industries revised by more than 5% of their area's total GVA |
|---|---|---|
| Dec 2019 | 17.8% | 139 |
| May 2021 | 2.0% | 51 |
| May 2022 | 0.2% | 8 |
| Apr 2023 | 2.2% | 12 |
| Apr 2024 | 0% | 15 |
| Apr 2025 | 0% | 3 |
| Sep 2026 | 3.3% | 29 |

- Of about 10,300 area-industry series, 175 have had a single-edition revision worth more than 5% of their area's whole GVA, 31 more than 10%, and 3 more than 20%.
- **December 2019 looks like the odd one out.** 49 large revisions made in that edition were mostly undone in May 2021. Examples, £ million, in the December 2018, December 2019 and May 2021 editions:
  - East Lancashire, machinery and transport equipment, 2005: 715, then 1,967, then 664.
  - Mid Lancashire, same industry, 2001: 1,128, then 341, then 1,412. The mirror image of its neighbour.
  - Flintshire and Wrexham, same industry, 2017: 1,199, then 195, then 1,259.
  - Blackpool, other manufacturing, 2002: 11, then 324, then 11.
- **Mid and East Antrim's own story depends on the edition.** Food, drink and tobacco in 2017 is £347 million in December 2018, £1,644 million in December 2019 and £522 million in May 2021. The "£1 billion a year until 2016" in the Southampton report is the later editions' view; the December 2018 edition had about £350–590 million for 2013–2017.
- **Luton, land, water and air transport.** 2021 is −£164 million in April 2023 and +£592 million in April 2024. 2022 is £1,042 million, then £663 million, then £546 million.

**Inside the latest edition there are steps and spikes too.** One-year moves, £ million:

- Lambeth, wholesale, 2022: 1,490 to 3,396.
- Milton Keynes, motor trades, 2022: 940 to 2,456.
- Cambridgeshire, petroleum, chemicals and pharmaceuticals, 2015: 592 to 1,762.
- Cheshire West and Chester, research and development, 2015: 548 to 26.
- Wandsworth, petroleum, chemicals and pharmaceuticals, 2020: 100 to 681.
- Bath & North East Somerset and South Gloucestershire: rental and leasing is 16% of the area's GVA, 13 times its UK share.
- Energy in 2023 jumps in several areas at once (Perth and Kinross and Stirling, Warwickshire, Sunderland), which looks like prices rather than places.

**What the files say about themselves.** All 15 files' Information, Notes, Notice and Correction sheets were read.

- **None of them carries a warning against using the figures to study local economies.** If ONS says that, it's in the bulletins, the QMI or the local authority tables. Section 4 looks there.
- What they do say:
  - The latest year is provisional.
  - The implied deflators "are not true regional price indices, owing to the use of national prices in the deflation".
  - Volume components don't sum to totals.
  - From the April 2023 file, a note explains a "[u]" marker: "a figure has been suppressed due to low reliability. Implied deflators in table 3d have been suppressed because of unusual values in Current Price and Chained Volume Measure data." The April 2025 edition widens this to Tables 3a, 3b and 3d, and the first September 2026 file says "suppressed due to uncertainty". How many cells carry the marker isn't counted yet.
- The status label changes: the dataset landing page's hidden metadata description (what search engines show) still carries the first edition's wording, "Experimental estimates ... for NUTS1 and NUTS2 regions", though none of the 52 versions of the visible page do (checked in the documents step); by December 2019 the files say "National Statistics"; from April 2025, "accredited official statistics".

**What this means for the plan.** There are far more than two cases, and they're of different kinds. The useful output is a sorted list, not a top ten. A working set of kinds:

1. A real event: a plant opens or closes.
2. A booking rule: who counts as the producer, or which industry a firm is put in (Southampton).
3. An allocation rule: which of a firm's sites gets its value (the Lancashire mirror pair may be this).
4. Prices: energy, or deflators that move real and nominal apart.
5. A method change across a whole edition (December 2019 may be this).
6. An ONS error, corrected or not.
7. A geography break that only looks like a change.

Not checked yet: whether December 2019's reversals are documented in that edition's bulletin or methods notes. That's the first thing to look for in section 4.

## 3. Step 2 in detail: matching the areas

**The lookup.** Build one table that gives every area code in every file a stable identity.

- Use ONS's Open Geography lookups from local authority to ITL3, ITL2 and ITL1, for the 2021 and 2025 versions, and the NUTS 2016 equivalent.
- Link old and new ITL3s wherever they share a local authority. Each connected group is the smallest set of areas that covers the same ground in both geographies.
  - A group of one old and one new area is an unchanged area (most of them).
  - One old and several new is a split (from the names: the South Yorkshire three, Suffolk's four, Hertfordshire's two, Berkshire's two).
  - Two old and two new with different borders can only be compared as the pair (from the names: Cumbria; Camden, Westminster and the City).
  - Wales and the Highlands and Islands look messier. Some 2021 Scottish areas cut across council areas, so those need a finer lookup or hand coding.
- These groupings are read off the names so far. The lookup confirms or corrects them.
- ONS also publishes its own ITL3 2021 to ITL3 2025 lookup on the Open Geography Portal. Dan's earlier notes used it (`~/Code/RegionalEconomicTools/prepcode/misc_checks.R`, around lines 1300–1570) and found the same awkward cases by hand: Christchurch; Camden, Westminster and the City; Helensburgh and Lomond.
- **Check every match with the data,** as with South West Wales: compare each matched area's total for the same year across the edition where the geography changed, and flag any gap that's out of line with ordinary revisions.

**A second check, from the borders themselves.** Lookups and names are someone else's statement of what matches. The borders are the evidence. So the areas are also compared directly, in R, and the border check has the final say.

*The function Dan couldn't find.* It's `intersect_makelookup()`, at `~/Code/RegionalEconomicTools/functions/misc_functions.R` line 2652. There's an older copy at `~/Code/companieshouseopen/functions.R` line 824, and its comment says it came from the DanOlner/utilities repo on GitHub.

- It intersects two sets of zones, measures each overlapping piece, and works out what share of each smaller zone falls in each larger one.
- It then keeps the largest piece as the match, or every piece if `keepall = TRUE`.

*What to change.* A new version goes in `code/gva_vintages/functions_geography.R`, crediting the original.

1. **Measure both ways.** The old function assumes one set of zones is the larger. Between two years' ITL3s neither is. The new one gives, for every overlapping pair, the share of the old area inside the new one and the share of the new one inside the old.
2. **Tell slivers from real overlaps.** Two files rarely draw the same border identically, so thousands of tiny pieces appear.
   - Use the same kind of boundary file for every year (the same level of detail, clipped to the coast the same way).
   - Treat a piece as a sliver only if it's small both as a share of each area and in square kilometres, and thin: it disappears when shrunk inwards by a small distance (50 to 100 metres, to be set). A strip along a shared border vanishes; a block of land that changed hands, however small, doesn't.
   - Print the spread of overlap shares before fixing the cut-off. They should bunch near 0% and near 100%, with a clear gap between.
3. **Find the groups.** Link every pair with a real overlap, and take the connected groups. Each group is labelled: same area, split, merge, or tangled.
4. **Test each group's outer border.** Merge the old members and merge the new members; the two shapes must match, by the same test.
5. **Tidy up.** Fix invalid shapes first, work in one projected coordinate system, return a plain table, and drop the interactive `View()` calls.

Land area is the only measure (Dan, 18 November 2026). The question is whether the borders are the same, and that's a question about shapes. An earlier draft also weighed overlaps by jobs; that was dropped as more than the check needs. The data check on totals stays as the backstop for a small piece of land that carries a lot of activity.

*The rule for rejecting areas.*

- An area's series runs across a geography change only if its borders are the same before and after: nearly all of each version's land lies inside the other, and what's left over is slivers. The cut-off (99% is the starting point) is set after looking at the spread.
- **Any area that really overlaps a differently shaped area in another year is rejected.** It gets no single-area series across the break.
- A rejected area can still count inside a merged group, but only if the group's outer border passes the same test. A group that fails is dropped across the break altogether.
- Dan agreed this reading of "reject" on 18 November 2026. The stricter one, dropping rejected areas even from merged groups, was turned down.

*Where it's run.* For each pair of geographies the files use (NUTS 2016, ITL 2021, ITL 2025; and NUTS 2013 if the first edition used it), at levels 3 and 2, and level 1 as a check. Boundary files come from the Open Geography Portal; the exact files are still to be picked.

*Tests for the function itself.*

- Made-up squares with known overlaps must give the known shares.
- Known cases must come out right: Southampton as unchanged; the Dorset pair, South West Wales, and Camden and Westminster as changed.

*Four checks that must agree.* Codes and names, ONS's lookup, the borders, and the data totals. Any area where they disagree is listed in the report. One disagreement is expected to be informative: an area that keeps its code and name while its border moves.

ONS's own September 2026 release went out with eight ITL2 subregions suppressed after a fault in converting between old and new areas. So this is a step where the producers slip too.

**Current prices.** Sum the areas in a group. The same for industries: where the industry list changed, sum to the list every edition shares.

**Real terms.** Chained volume figures can't be summed, as Dan says. There's a standard way round it that's worth testing:

- For a group of areas, each year's real growth is the average of its members' real growth, weighted by their current-price GVA the year before. Chain those growth rates into an index.
- This is how chain-linked aggregates are built in the national accounts, and each file has what it needs (Tables a and c).
- **Test before use:** rebuild every published ITL2 from its ITL3s, and every ITL1 from its ITL2s, in each edition, and compare with what ONS published. If the rebuilt series match within rounding, use the method for merged groups and say so. If they don't, real-terms series stop at geography breaks and the report says that.
- The 2021 and 2025 corrections were both to real-terms figures at ITL3. Those editions are a useful hard case for the test.

**What comes out:** three sets of series, each labelled with how it was made.

- Unchanged areas: one unbroken series per edition, nominal and real.
- Merged groups: nominal by summing; real by chain-linking if the test passes.
- ITL1 (unchanged throughout) and ITL2 (31 of 41 codes carry over), handled the same way.

## 4. How the method changed: the documents

The data show that figures moved. ONS's own documents should say why, at least some of the time. This step builds a dated record of what ONS said about its method, and of every caution it gave about using the figures.

**Where to look.**

- **The files themselves.** The Information, Notes, Notice and Correction sheets of all 15 files (already read; see section 2).
- **The statistical bulletin for each edition.** "Regional gross value added (balanced), UK" for the first two editions, then "Regional economic activity by gross domestic product, UK". ONS keeps earlier versions of a bulletin when it's corrected; the editions with data to 2019 and to 2023 each have two superseded versions.
- **The QMI** (Quality and Methodology Information). ONS overwrites it, so past versions come from the Wayback Machine. It holds 24 captures of the balanced GVA QMI that differ from the one before, from September 2020 to August 2026, and two of the newer regional GDP QMI, from 2025. Some of those differences will be page furniture, not method text.
- **Other methods papers:**
  - "Development of a balanced measure of regional gross value added", which the early files point to;
  - ONS's "Plan of proposed actions to increase the quality and public value of regional gross value added statistics" (7 captures, 2020 to 2026);
  - the Blue Book articles on each year's national changes, because regional figures are fitted to national totals;
  - anything the Office for Statistics Regulation has published on these statistics.
- **The sister datasets' notes,** above all the local authority tables. If ONS warns anywhere against reading too much into small areas, it's likely to be there.

**A gap already known.** The Wayback Machine has no capture of the QMI before September 2020. For the December 2018 and December 2019 editions, the bulletins and the methods article are the record. December 2019 is the edition with the most to explain.

**How.**

1. List every capture of each page from the Wayback Machine's index, and keep one per distinct version. Download each once into `local/gva_vintages/docs/`, slowly, and cache it.
2. Turn each into plain text, and compare each version of a page with the one before. That gives a dated log of changes to the method text.
3. Read each document for four things, with an LLM filling a fixed form:
   - method changes: what changed, which years, industries and geography levels it affects, and the reason given;
   - changes to data sources;
   - errors ONS reports;
   - cautions about use, quoted word for word, with section, address and capture date.
4. Check every quotation by code against the stored text. Anything that isn't an exact match is thrown out.

**What comes out.**

- **A timeline:** each edition, with the method and source changes ONS documented for it.
- **A table of cautions:** every warning about reliability or use, word for word, by document and date, showing how the wording changed. This is where "these figures aren't good for examining local economies", or whatever ONS really says, gets pinned down.
- **A link to the data:** each edition's revision pattern set against what was documented for it. Each case in the search (section 5) is marked as documented, partly documented or not documented.

**Time.** Done 18 November 2026 ([gva_vintages_documents.md](gva_vintages_documents.md)). Fetching and comparing the pages took minutes of machine time (not measured exactly), and the reading was done in a Claude session. What needed Dan: a read of the quotations and of how the write-up uses them.

**What could go wrong.** Captures missing for the dates that matter; pages moved when ONS reorganised its site; bulletins that exist only as PDFs; and a method change that was made and never written down, which is itself a finding.

## 5. Step 3 in detail: the search

Everything is scored for every area, industry, year and edition, then ranked. The scores are simple on purpose.

**Across editions (the same year, measured again):**

- Size of each revision, in pounds and as a share of the area's total GVA. The share stops tiny industries dominating.
- The full history of each figure: every value a given area, industry and year has ever had.
- Reversals: revised one way, then back.
- Drift: revised the same way edition after edition (Southampton's 2022 has been cut in both editions since it first appeared: £1,907 million, then £1,439 million, then £931 million).
- Mirror pairs: one area's revision matched by an opposite one in a neighbour in the same industry (value moved between places), or in another industry in the same area (value moved between industries).
- Settling time: how many editions pass before a year's figure stops moving by more than, say, 2%.
- Effect on the headline: change in the area's total, its growth rate and its rank.

**Inside one edition (through time):**

- Standard deviation of annual growth, and of the industry's share of the area's GVA.
- Steps (a lasting change in level) and spikes (a one-year move that reverses), told apart.
- Extreme concentration: an industry's share of the area against its UK share.
- Negative GVA.
- Nominal and real moving apart, and area deflators that differ from the UK's for the same industry.
- Many areas jumping in the same industry in the same year, which points to prices or a national method change, not to places.

**Sorting the list.**

- Each high scorer gets a one-line description made by rule ("step up of £1.9 billion from 2016, first seen in the April 2024 edition, 29% of area total").
- Then each is sorted into the kinds in section 2, using the timeline and cautions from section 4, ONS's correction notices, and a quick news search for plant openings and closures.

**Guards against false finds:** geography breaks (step 2), industry-list changes, rounding in small cells, and the September 2026 suppressed file, which is used only to show the gaps.

## 6. Step 4: planning the Companies House work

Step 3 ends with a shortlist. For each case on it, a short case plan in the same form, written before any digging:

1. **What's to be explained:** area, industry, years, pounds, which editions.
2. **What kind it probably is,** and so what a firm's accounts could show. Company accounts can test a real event, a booking rule or an allocation rule. They can't say much about prices, method changes or geography breaks, so those cases get a paragraph and no dig.
3. **Candidate firms.** Two routes, as in Southampton:
   - firms in that industry with a registered office in the area at the time, from the companieshouseopen database;
   - firms registered elsewhere with people in the area, found from news, annual reports and BRES employment by industry. Southampton's candidate was the second sort, which is the harder one.
4. **How their accounts are filed.** This sets the time.
5. **The test:** the firm's GVA by year from its accounts, against the ONS series in each edition.
6. **What would count as a fit, and as a miss.**

**Time, from the Southampton run** (143 scanned PDFs: 68 minutes of OCR and 75 minutes of Haiku reading, about a minute per PDF in all):

| Kind of case | Machine time | What needs Dan's checking |
|---|---|---|
| Firms with machine-readable accounts already in the database | Minutes | The firms chosen, and the result |
| One group filing scanned PDFs: a first pass on the key year and latest year for each company | 20–40 minutes | Which companies go on to the second pass |
| The same, every year for the companies that matter (5–8 companies × 12 years, 60–100 PDFs) | 1–2 hours | The hand corrections to misread figures, each with its reason, and the write-up |

- Large multinationals mostly file scanned PDFs, and they're the firms most likely to be behind a big step. So expect most of the interesting cases to need OCR.
- The Southampton scripts (`02_ch_dig.R`, `03_read_accounts.R`, `ocr_pdf.sh` in `~/Code/companieshouseopen/analysis/southampton_cupertino/`) were written around one case. They now take a list of cases, in companieshouseopen's `analysis/gva_vintage_cases/` (19 November 2026), so each new case is mostly machine time.
- **What was dug, 19 November 2026:** ten cases and three new leads, 293 sets of accounts (about 16,000 pages).
  - **Machine time, measured:** four reading runs (OCR where needed, then Haiku) of 17, 15, 28 and 52 minutes, under two hours in all, about half a minute a set. Downloads weren't timed.
  - **Claude's session time:** the dig, its checks and both write-ups took one long session.
  - **What needs Dan:** reading [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md) and [gva_vintages_case_others.md](gva_vintages_case_others.md), the hand corrections in companieshouseopen's `overrides.csv`, and the firm names before anything goes public.

## 7. Step 5: the pipeline

Following the repo's pattern (code in `code/`, downloads and caches in gitignored `local/`, report in `docs/chunks/`).

**In this repo:**

| File | What it does |
|---|---|
| `code/gva_vintages/functions.R` | Download, file readers, area and industry keys, chain-linking, scoring, caching |
| `functions_geography.R` | The border comparison (the new `intersect_makelookup`), the grouping, and its tests. **Built** |
| `functions_documents.R` | Wayback listing and download, page and PDF text, version comparison, the quotation check. **Built** (no LLM reading form yet: the documents were read directly, with every quotation checked by code) |
| `01_download.R` | All 15 files, with retries (ONS rate-limits), plus the geography lookups. **Built** |
| `02_read_all.R` | Every table of every file into one long Parquet table; a table of what each file holds. **Built**, with the notes sheets (`ons_notes.csv`, read 23 November 2026) |
| `03_bres.R` | BRES jobs from Nomis by local authority, ITL3 and Great Britain. **Built** (added for the case checks) |
| `04_case_checks.R` | The ten cases: jobs, GVA per job, the finer industry split. **Built** |
| `05_corrections.R` | Each corrected file against the one it replaced. **Built** |
| `06_geography.R` | The lookup, the border check, the groups, the rejections, and the data check on every match. **Built** |
| `07_real_terms_test.R` | Rebuilds ITL2 and ITL1 real series from their parts and compares with published. **Built**: ITL1 rebuilds, ITL2 doesn't, so merged groups get current prices only |
| `08_series.R` | The matched series: unchanged areas, merged groups, common industries. **Built** |
| `09_documents.R` | Bulletins, QMI versions and methods papers: the timeline and the table of cautions. **Built** |
| `10_revisions.R` | Across-edition scores: UK revisions by industry, the provisional-year test, one documented fix checked in the data, and area revisions split into national and local parts, and mirror pairs. **Built** |
| `11_jobs_lag.R` | Does GVA follow BRES jobs a year late? Every ITL3 area and industry. **Built** (results in [gva_vintages_jobs_lag.md](gva_vintages_jobs_lag.md)) |
| `12_lag_illusion.R` | The GVA-per-job illusion the lag causes, and whether two- or three-year averages remove it; feeds [gva_vintages_lag_illusion.qmd](gva_vintages_lag_illusion.qmd). **Built** |
| `13_within_edition.R` | Through-time scores, including GVA per job against Great Britain (from `03_bres.R`), using three-year averages for GVA per job. **Built** |
| `14_candidates.R` | The ranked list with rule-made descriptions, suggested kinds, mirror partners, and kinds sorted by hand (`inputs/candidate_kinds.csv`, 74 candidates, 19 November 2026). **Built** |
| `15_cases.R` | Reads the firms' GVA from companieshouseopen's case dig (`analysis/gva_vintage_cases/` there, read-only), and compares it with ONS's series for the areas in `inputs/case_areas.csv`, in every edition, with research spending added back as national accounts do, and a same-year and next-year shape test. **Built** 19 November 2026; pharmaceuticals first, then the other nine cases |
| `16_spread.R` | How far each figure moves across editions, for the report's margin of error. **Built** 23 November 2026 |
| `00_run_all.R` | Runs everything in order and renders the reports. **Built** (renders the main report and the lag illusion note; `REFRESH <- TRUE` reruns cached steps) |
| `README.md` | Scripts, data and how to run |

- Report: `docs/chunks/gva_vintages/gva_vintages_firstlook.qmd`, rendered to HTML beside it. Written for a lay reader, methods in folded notes, like the Southampton report.
- Committed outputs in `docs/chunks/gva_vintages/outputs/`: the area lookup with each area's overlap shares and whether it was rejected, the revision summary by edition, the candidate list, the corrections comparison, the methods timeline and the table of cautions.
- The downloaded documents stay in `local/`. The committed tables hold short quotations with their addresses and capture dates.
- A work log beside the plan, as the IMD chunk has: [gva_vintages_worklog.md](gva_vintages_worklog.md) (from 23 November 2026).

**In companieshouseopen:** the case digging (`analysis/gva_vintage_cases/`), because it needs that project's database, API key and OCR set-up. It writes small tables of firm GVA by year to its `local/reports/`, which this repo reads, as the tradeable jobs chunk already does. Without those files the report still renders, with the case sections left out.

**Likely shape of the report:**

1. The puzzle: one number, eight values.
2. How often ONS re-measures, what it corrected, and what it says about its own method and its limits.
3. How big revisions are, by edition, industry and size of area, and how much of that ONS documented.
4. The kinds of change, with one worked example each.
5. The cases, with what company accounts show.
6. What it means for using regional GVA: which figures to trust, and how to say how sure we are.
7. Limits.

## 8. Order of work

Earlier versions of this list gave each step in working days. Those figures weren't measured, and didn't say whose time they were, so they've gone. Time is now given as measured machine time, a rough figure for Claude's session time, and what needs Dan's checking.

1. Download and read everything; corrections comparison. **Done** (the notes sheets on 23 November 2026).
2. Geography: the lookup, the border check with its tests, data checks, the real-terms test. **Done.**
3. The documents: fetch, compare, read, check. **Done** ([gva_vintages_documents.md](gva_vintages_documents.md)).
4. Scores and the ranked list. **Done** ([gva_vintages_search.md](gva_vintages_search.md)).
5. Sorting the shortlist into kinds, using the documents. **Done** 19 November 2026 (`inputs/candidate_kinds.csv`).
6. Case plans for Dan to pick from. **Done** ([gva_vintages_case_plans.md](gva_vintages_case_plans.md)).
7. Case digging in companieshouseopen (`analysis/gva_vintage_cases/`). **Done** 19 November 2026 for the ten cases and three new leads: [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md) and [gva_vintages_case_others.md](gva_vintages_case_others.md).
   - **Next:** register searches for the firms not yet found, which need companieshouseopen's database, then a second dig.
8. Report. **Drafted** 23 November 2026: [gva_vintages_firstlook.qmd](gva_vintages_firstlook.qmd), rendered beside it.
   - **Machine time:** under a minute to render (7 seconds).
   - **Claude's session time:** roughly one or two sessions.
   - **What needs Dan:** reading it, deciding what goes public (firm names included), and which questions go to ONS.

Steps 1–6 stand alone and give a report without any Companies House work. Step 3 doesn't depend on step 2, so the two can run side by side.

## 9. Decisions

**Decided by Dan, 18 November 2026:**

- **Which cases to dig.** Ten: the suggested eight in [gva_vintages_cases.md](gva_vintages_cases.md), plus the leasing near Bristol (case 15) and the Humber refineries (case 26). Their plans are in [gva_vintages_case_plans.md](gva_vintages_case_plans.md).
- **How wide "every issue" is.** The main dataset's 15 files first. The local authority files are added only if the geography step needs them. The pre-2017 income-approach tables are described, not matched. (Dan left this to the default.)
- **Named firms.** Naming candidate firms is fine. Dan reads everything before it goes public.
- **Where the case code lives.** In companieshouseopen, with this repo reading its outputs. (Left to the default.)
- **Contact with ONS.** None yet.
- **The chunk's name.** `gva_vintages`.
- **How strict "reject" is.** An area whose border changed gets no series of its own across the break, but can count inside a merged group whose outer border is unchanged.
- **What to measure overlaps by.** Land area only.

**Decided by Dan, 19 November 2026:**

- **Glasgow and North Lanarkshire.** Keep the strict rule: a 0.19 km² strip near Gartcosh moved between them in the 2025 boundaries, so across 2025 they count only as a pair, although ONS's lookups call both unchanged.

## Sources

- ONS, [Regional gross value added (balanced) by industry: all ITL regions](https://www.ons.gov.uk/economy/grossvalueaddedgva/datasets/nominalandrealregionalgrossvalueaddedbalancedbyindustry) and its [previous versions](https://www.ons.gov.uk/economy/grossvalueaddedgva/datasets/nominalandrealregionalgrossvalueaddedbalancedbyindustry/current/previous). The version dates and correction notices are from the dataset's version list, read 18 November 2026.
- ONS, [Regional gross value added (balanced) by industry: city and enterprise regions](https://www.ons.gov.uk/economy/grossvalueaddedgva/datasets/regionalgrossvalueaddedbalancedbycombinedauthoritycityregionsandothereconomicandenterpriseregionsoftheuk) and [Regional gross value added (balanced) per head and income components](https://www.ons.gov.uk/economy/grossvalueaddedgva/datasets/nominalregionalgrossvalueaddedbalancedperheadandincomecomponents), for the sister datasets' version histories.
- ONS, [Regional gross value added (balanced) QMI](https://www.ons.gov.uk/economy/grossvalueaddedgva/methodologies/regionalgrossvalueaddedbalancedqmi), [Regional economic activity by gross domestic product QMI](https://www.ons.gov.uk/economy/grossvalueaddedgva/methodologies/regionaleconomicactivitybygrossdomesticproductqmi) and the [plan of proposed actions](https://www.ons.gov.uk/economy/grossvalueaddedgva/methodologies/planofproposedactionstoincreasethequalityandpublicvalueofregionalgrossvalueaddedstatistics). The counts of past versions are from the Wayback Machine's index (web.archive.org), read 18 November 2026. The pages themselves haven't been read yet.
- ONS, [Regional economic activity by gross domestic product, UK](https://www.ons.gov.uk/economy/grossdomesticproductgdp/bulletins/regionaleconomicactivitybygrossdomesticproductuk/latest), the bulletin series.
- Dan's `intersect_makelookup()` and geography notes in the RegionalEconomicTools repo (paths in section 3).
- The Southampton report and its plan, in the companieshouseopen repo (paths above), for the method, the timings and the cached ONS files.
- Earlier chunk: [Uncertainty in regional GVA](../uncertainty_in_regionalGVA/), on sampling error from the Annual Business Survey.
