# Regional GVA across editions: code

R scripts for the chunk planned in [docs/chunks/gva_vintages/gva_vintages_plan.md](../../docs/chunks/gva_vintages/gva_vintages_plan.md). So far they cover:

- reading every published file;
- the first checks on the ten cases (results in [gva_vintages_case_checks.md](../../docs/chunks/gva_vintages/gva_vintages_case_checks.md));
- ONS's documents on its method (results in [gva_vintages_documents.md](../../docs/chunks/gva_vintages/gva_vintages_documents.md));
- the start of the revisions scores.

Also built: the corrections, the geography matching, the matched series and the search (results in [gva_vintages_search.md](../../docs/chunks/gva_vintages/gva_vintages_search.md)). The main report is still to come.

## Running it

Everything runs from the project root. The quickest way is `Rscript code/gva_vintages/00_run_all.R`, which runs every script below in order (each in its own R session, logs in `local/gva_vintages/logs/`) and renders the report. Or one at a time, in order:

```
Rscript code/gva_vintages/01_download.R      # ONS files and lookups (a few minutes the first time; ONS rate-limits)
Rscript code/gva_vintages/02_read_all.R      # every table of every file (under a minute)
Rscript code/gva_vintages/03_bres.R          # BRES jobs from Nomis (a few minutes the first time)
Rscript code/gva_vintages/04_case_checks.R   # the ten cases: jobs, GVA per job, finer industries
Rscript code/gva_vintages/09_documents.R     # ONS bulletins, QMIs, methods papers and past versions (about 15 minutes the first time; the Wayback Machine is slow)
Rscript code/gva_vintages/10_revisions.R     # UK revisions by industry; the provisional-year test
Rscript code/gva_vintages/11_jobs_lag.R      # does GVA follow jobs a year late? (under a minute)
Rscript code/gva_vintages/12_lag_illusion.R  # the GVA-per-job illusion and averaging; ITL3 boundaries for the maps
quarto render docs/chunks/gva_vintages/gva_vintages_lag_illusion.qmd
```

`09_documents.R` needs `pdftotext` (from poppler; `brew install poppler` on a Mac) for two PDFs.

Downloads are kept and reused; delete a file in `local/gva_vintages/` to fetch it again. `options(gv.refresh = TRUE)` reruns anything cached with `cached()`.

## Where things go

- `local/gva_vintages/` (gitignored): the ONS files (`ons/`), each read into Parquet (`ons_long/`), the geography lookups (`geography/`), the Nomis downloads (`bres/`), the jobs tables built from them, and the documents (`docs/`: every page and PDF as fetched, their paragraphs, and paragraphs sorted by topic for reading).
- `docs/chunks/gva_vintages/outputs/` (committed): the list of ONS files with their editions and correction notices, the case-check tables, the documents register, what changed between versions of each document, the checked quotations, UK revisions by industry, and the provisional-year test.
- `code/gva_vintages/inputs/` (committed, written by hand): `doc_quotes.csv`, every quotation the write-up uses, with the document it comes from (`09_documents.R` checks each one word for word and stops if any isn't found); `candidate_kinds.csv`, the kinds of the top candidates sorted by hand, with evidence (read by `14_candidates.R`); and `case_areas.csv`, which firms go with which areas and industry blocks in each case (read by `15_cases.R`).

## Data used

All open, downloaded by the scripts:

- ONS, *Regional gross value added (balanced) by industry: all ITL regions*: all 15 files, current and previous versions, found through the dataset's own version list.
- ONS Open Geography Portal: local authority (2023) to ITL 2021, and local authority (2024) to ITL 2025 lookups.
- Business Register and Employment Survey, open access, from Nomis: NM_172_1 (2009–2015) and NM_189_1 (2015–2024), employment by SIC 2007 division, for local authorities, ITL3 2021 areas (as a check) and Great Britain.
- ONS Open Geography Portal: ITL3 (January 2021) ultra-generalised boundaries, for the maps.
- ONS documents: every edition of the bulletin and its superseded versions, the two QMIs, methods papers, Blue Book articles, small-area GVA pages, and the regulator's 2017 assessment. Past versions of pages ONS overwrites, and two PDFs that have moved, come from the Wayback Machine. The list is at the top of `09_documents.R`.

## Scripts

| Script | What it does |
|---|---|
| `functions.R` | Paths, caching, ONS version list and downloads, the file reader, industry keys and their SIC divisions, geography lookups, Nomis downloads |
| `01_download.R` | Every ONS file and the two lookups; writes `outputs/ons_versions.csv` |
| `02_read_all.R` | Every table sheet of every file into one long table (version, level, measure, area, industry, year, value, any flag); gives each file its edition and role; writes `outputs/ons_files.csv`, and every line of the files' notes sheets to `outputs/ons_notes.csv` |
| `03_bres.R` | BRES jobs by local authority, ITL3 (2021 and 2025 areas, built from local authorities and checked against Nomis) and Great Britain. Also ITL3 2021 areas for 2009–2015 from the older dataset, with councils merged since 2019 mapped to their successors (`bres_itl3_2009_2015.parquet`) |
| `04_case_checks.R` | For the ten cases: jobs by SIC division, GVA per job against Great Britain in every edition, and the finer industry split at ITL2 and ITL1 |
| `functions_documents.R` | Wayback Machine listing, polite fetching, page and PDF text as paragraphs, version comparison, topic search, the quotation check |
| `functions_geography.R` | Boundary files, overlaps measured both ways with a part-by-part sliver test, groups, the outer-border test, tests on made-up squares |
| `05_corrections.R` | Each corrected file against the one it replaced (`corrections_summary.csv`, `corrections_largest.csv`) |
| `06_geography.R` | Areas matched across the four geographies at levels 1–3: borders, codes and names, ONS's lookups, data totals; the reject rule; known cases checked (`geo_groups.csv`, `geo_areas.csv`, `geo_pieces.csv`, `geo_share_spread.csv`). About 2.5 minutes |
| `07_real_terms_test.R` | Rebuilds ITL2 from ITL3 and ITL1 from ITL2 by chain-linking, in every file (`real_terms_test.csv`, `real_terms_test_worst.csv`) |
| `08_series.R` | Units of area and blocks of industry that line up across editions, and current-price series for each (`series_units.csv`, `series_blocks.csv`, `series_checks.csv`; `local/gva_vintages/series.parquet`) |
| `09_documents.R` | Fetches the documents and their past versions, compares versions, sorts paragraphs by topic, checks the quotations; writes `doc_register.csv`, `doc_changes.csv`, `doc_quotes.csv` |
| `10_revisions.R` | UK revisions by industry (`uk_revisions.csv`); the provisional-year test (`latest_year_test.csv`); the tobacco fix of May 2021 checked in the data; area revisions split into national and local parts (`area_revision_scores.csv`; `local/gva_vintages/area_revisions.parquet`) |
| `00_run_all.R` | Runs 01–14 in order, stopping at the first failure, then renders `gva_vintages_lag_illusion.qmd`. `REFRESH <- TRUE` reruns cached steps too |
| `13_within_edition.R` | Steps, spikes, concentration and three-year GVA per job in the latest edition (`within_edition_scores.csv`) |
| `14_candidates.R` | The ranked list of candidates with descriptions, suggested kinds, mirror partners and the kinds sorted by hand from `inputs/candidate_kinds.csv` (`candidates.csv`, `candidate_dossier.csv`) |
| `15_cases.R` | The firms' GVA from their accounts against ONS's series for their areas, in every edition (`case_firm_years.csv`, `case_firm_vs_ons.csv` for the two editions compared, `case_firm_vs_editions.csv` for all of them, `case_shape.csv`). Reads companieshouseopen's `local/reports/gva_vintage_cases/data/firm_years.csv` (or the folder in `GV_CH_CASES`); without it, it writes nothing |
| `16_spread.R` | How far each figure moves across editions: the range of each area-industry-year's value, and of its share of the UK industry, as a share of its latest value, by level, for whole areas and by industry block (`spread_summary.csv`, `spread_by_block.csv`). Read by the main report |
| `11_jobs_lag.R` | Whether areas' GVA shares follow their BRES jobs shares in the same year or the next: regressions by sector and edition, clean jobs steps, and the share of each move made in the step year (`jobs_lag_*.csv`). Results in [gva_vintages_jobs_lag.md](../../docs/chunks/gva_vintages/gva_vintages_jobs_lag.md). Also saves its panel for script 12 |
| `12_lag_illusion.R` | GVA per job relative to Great Britain four ways (single year, two- and three-year averages, jobs matched to GVA's timing); overshoot at clean jobs steps against stable cells; bounces and one-year extremes; by-area tables and ITL3 2021 boundaries for maps (`lag_illusion_*.csv`). Read by `docs/chunks/gva_vintages/gva_vintages_lag_illusion.qmd` |

## Things worth knowing

- **Editions and versions.** A version's publication date is the date the one before it was replaced, from ONS's version list. The edition is set by the last year of data a file holds; the final file of each edition is the one used for comparisons.
- **Industry keys.** Newer files write `CA (10-12)`; older ones have `CA` plus a duplicate `10-12` row. Keys are the letter codes, and the duplicates are dropped after their SIC ranges are recorded.
- **BRES vintages.** Nomis keeps a separate series for each vintage of local authority boundaries, and they disagree: the April 2021 series has different 2015–2019 totals (status 'T') and no Scottish figures for 2023–2024. Everything uses the April 2023 series. From it, West and East Cumbria (2021 areas) can only be built as one combined area, and three Scottish council areas that cross ITL3 borders are put in one ITL3 each.
- **Nomis ITL3 2021** figures exist only for 2022–2024 (earlier years are status 'Q', not available). They're used to check our build, which matches to within 0.02% of jobs.
