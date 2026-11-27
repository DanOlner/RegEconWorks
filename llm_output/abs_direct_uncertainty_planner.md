# Uncertainty direct from the ABS: data check and wrangling plan

Claude-drafted planning doc, 19 October 2026. Follows the idea in [ABS_uncertainty_journal.md](../docs/chunks/uncertainty_from_the_ABS/ABS_uncertainty_journal.md): stop grafting ABS error rates onto region-by-industry GVA and work with the ABS figures and their standard errors directly.

This first section covers (1) what the ABS publishes at ITL1, checked against the live ONS files today, and (2) a plan for a new data-prep script that produces the same kinds of tables the old work used, but staying inside the ABS. Questions for Dan are in section 4.

**Status, 19 Oct 2026:** the data-prep script is built and run. Section 6 covers what it does, the defaults chosen for the open questions, and what the checks found.

## 1. What the ABS gives us at ITL1 (checked 19 Oct 2026)

### Files

| Dataset | File (latest) | Released | Years | Geographies |
|---|---|---|---|---|
| Regional results, Sections A to S (values) | `absregionalsectionas2024.xlsx` | 4 June 2026 | 2008 to 2024 | 12 ITL1, England, GB, UK |
| Regional results, quality measures (SE and CoV) | `absregionalqualitymeasures2024.xlsx` | 4 June 2026 | 2012 to 2024 | 12 ITL1, England, UK (no GB) |
| Regional results, revisions and change on previous year | `absregionalsrevisionschanges2024.xlsx` | 4 June 2026 | revisions to 2023; YoY change 2008 to 2024 | 12 ITL1 + national, but broad sections only (no two-digit) |
| National quality measures | `absnationalqualitymeasures.xlsx` | 26 May 2026 | 2008 to 2024 | UK only, SE and CoV down to four-digit SIC, plus response rates by section and year |

**Yes, there is an extra year.** The 2024 regional results came out on 4 June 2026. The old script points at the 2023 edition (and at `current/` for the values file, which now serves 2024).

The values file has a new **"All Regions" sheet** with all 15 geographies stacked (24,990 rows), so we no longer need to loop over per-region sheets.

### Variables at ITL1

Only four, all £m at current prices:

- Total turnover
- Approximate GVA at basic prices (aGVA)
- Total purchases of goods, materials and services
- Total employment costs

Each has a standard error and a coefficient of variation (as a ratio) from 2012 onward. Values for 2008 to 2011 have no quality measures.

What is *not* there at ITL1:

- Employment counts. ONS removed these from the publication and point to BRES instead.
- Business counts.
- Any volume or deflated measure. Everything is nominal.
- Section K (finance), and the public parts of P and Q. Section A is support activities only, as before.

So any productivity-style measure (aGVA per worker) or real growth would mean stepping outside the ABS.

### Geography and sectors

- ITL1 codes are `TLC` to `TLN`, the same as the region-by-industry data. England is `TLB`, the UK is `UK`, and GB is `GB` (values file only).
- Each geography × year has 98 rows: the 78 two-digit divisions (01 is `01 (Part)`), 17 section rows (`A (Part)`, `B`, `C`, ..., `P (Part)`, `Q (Part)`, `R`, `S`) and three aggregates (`A to S (Exc K)`, `B to E`, `H to S (Exc K)`).
- Sections D, L and P are single divisions (35, 68 and 85) and are published *only* as section rows. So the two-digit rows alone are not a complete partition of the economy: they miss energy, real estate and education. The old `abs_gva_se_combo.csv` lacks these three too. The new script copies them down as division rows, giving 81 division-level sectors.
- The aggregates are spelled differently in the two files: `A to S (Exc K)` and `B to E` in the values file, `A-S (Exc K)` and `B-E` in the quality file. These need harmonising before joining. Every two-digit and section row has a matching quality row.

### Suppression and coverage

Cell markers are `[c]` (confidential), `[low]` (less than half the rounding unit) and `[x]` (not available).

Share of two-digit × 12-region cells (936 per year) where both value and SE are numeric:

| Year | Turnover | aGVA | Purchases | Employment costs |
|---|---|---|---|---|
| 2012 | 0.88 | 0.86 | 0.86 | 0.87 |
| 2016 | 0.88 | 0.88 | 0.86 | 0.89 |
| 2020 | 0.89 | 0.82 | 0.80 | 0.88 |
| 2023 | 0.87 | 0.82 | 0.81 | 0.86 |
| 2024 | 0.88 | 0.81 | 0.82 | 0.87 |

aGVA suppression has crept up over time. Section-level rows are much more complete: the whole-economy total and `B to E`, `F`, `G`, `I`, `J`, `L`, `N`, `Q` are 100% present with SEs, and the weakest are `D` (about 81%) and `E` (about 85%).

Two other things matter for later steps:

- **127 two-digit aGVA cells are negative** (2012 to 2024). The log-normal draws and `log(value)` slopes in the old code can't use them. The old code silently held them fixed or dropped them.
- **Typical CoVs, median across all cells:** turnover 8.6%, aGVA 10.0%, purchases 10.6%, employment costs 7.2%. For aGVA in 2024 the interquartile range is 6.5% to 18.4%, with the 95th percentile at 41%.

### Revisions between editions

Comparing the 2024 edition against `data/abs_gva_se_combo.csv` (2023 edition):

- 2012 to 2022 are identical in both values and SEs.
- **2023 was revised:** 93% of two-digit aGVA cells changed, with a median absolute revision of 1.7% and a 90th percentile of 11%. SEs also changed (median 3.8%).
- Suppression status flipped for about 50 cells.

This is ONS's planned revision. Technical report section 6.1 says it comes from late-responding businesses and corrections by respondents, and that each year's figures are revised once, in the following year's release. It is not a methods change:

- Earlier years don't move. 2012 to 2021 are identical between the 2022, 2023 and 2024 editions.
- 2022's revision (2022 edition → 2023 edition) was the same size: region × two-digit median 1.9%, 90th percentile 11.5%.
- UK-level two-digit revisions are nearly as big (2023: median 1.5%, 90th percentile 6.5%; motor vehicles, division 29, fell 32%). But regional cells also shift within their division: the UK division revision explains only 6% of regional revision variance for 2023 and 27% for 2022. That fits late returns from multi-site businesses being split across their own sites. ONS doesn't say whether the apportionment model is re-run.
- Compared with the 2023-edition SEs, 84% of region × two-digit aGVA revisions are within 1 SE and 93% within 2 SE (median 0.18 SE). Revisions are a separate error source that the published SEs don't include.

2023 also had a separate, unplanned correction. The original 2023 release (8 May 2025, `previous/v13`) contained "a processing error ... a methods problem in the system used to collect and process the business survey data" (ONS notices of 25 June and 18 September 2025). It was corrected on 18 September 2025 (`previous/v14`). The fix raised UK whole-economy aGVA by 0.72% (all four variables moved; employment costs +1.1%), touched 2023 only, and shifted region × two-digit cells by a median of 1.4% (90th percentile 7.9%). `data/abs_gva_se_combo.csv` matches v14 exactly, so the old chunk used corrected data.

Implications for the script: use v14, not v13, for any 2023-edition comparison; add a `provisional` flag for the latest year in each edition (2024 now); and consider widening uncertainty for the provisional year using the empirical revision distribution.

So each year's first published figure gets revised once, a year later. ONS keeps earlier editions on the dataset's "previous versions" page: v8 to v14 are `.xlsx` (2020 to 2023 editions) and v1 to v7 are older `.xls` files. That means a first-estimate-versus-revised history at two-digit level is buildable.

### Checks that shape the plan

1. **The regions sum to the UK.** At the `A to S (Exc K)` level, the 12 regions sum to the published UK figure within 0.0002% in every year, 2008 to 2024. Within-ABS shares and LQs therefore have a coherent denominator. We should use the published totals rather than summing visible cells, which undercount wherever cells are suppressed.
   - This is additive by construction, not balancing. Reporting-unit returns are apportioned to local units, keeping each business's own total, and the "UK" row in the regional file is the sum over all local units. Technical report section 5.8 adds that at the all-industry, all-region level "the regional data are constrained to equal the national total for each variable using a scaling factor, which is then applied to every local unit". That's one factor per variable, so it doesn't move value between regions. (Corrected 25 Nov 2026. I first called the regions "domains of one national sample", but Scotland and Northern Ireland are sampled separately; see [ABS_guide.md](../docs/chunks/uncertainty_from_the_ABS/ABS_guide.md).) Even so, the regional total doesn't quite match the national release: whole-economy aGVA differs from the national release by -0.4% to +0.6% in every year from 2008 to 2024, and by 0.9% within the same (original) 2023 vintage. This isn't explained anywhere I found; worth asking ABAPS@ons.gov.uk. At industry level the two differ by design, because national figures use reporting-unit classification and regional figures use local-unit classification. At two-digit level, the regions sum to the regional UK row within £4m (rounding) in all 651 cases where no region is suppressed.
   - So use the regional file's own UK row as the national denominator, not the national ABS publication.
2. **Sampling errors are effectively independent across divisions.** The published section SE divided by `sqrt(sum of division SE^2)` has a median of 1.004, with a 5th to 95th percentile range of 0.95 to 1.06 (n = 1,799 section × region × year cells with no suppressed divisions). This means:
   - SEs for any custom sector grouping can be built as `sqrt(sum(SE^2))`. That's a proper replacement for the old GVA-weighted mean of CoVs.
   - The independent draws across sectors in the Monte Carlo LQ code are justified.
3. **Regions are mildly negatively correlated within a division.** The UK SE divided by `sqrt(sum of 12 regional SE^2)` has a median of 0.935 (5th to 95th percentile 0.75 to 1.61). Treating regions as independent is slightly conservative for sums across regions. That's fine for now, but worth a sentence in the write-up.
   - **Update, 25 Nov 2026:** the correlation is all within England. England's SE vs its nine regions combined has a median of 0.93, but the UK's SE vs the four countries combined is 1.00, so the countries behave independently. For comparisons between English regions (differences, shares, LQs), independence slightly *understates* the uncertainty. Details in [ABS_guide.md](../docs/chunks/uncertainty_from_the_ABS/ABS_guide.md), section 5.
4. **The accounting identity nearly holds.** `turnover - purchases - aGVA` has a median of -0.5% of turnover (5th to 95th percentile -5.6% to +2.4%). If we treat aGVA ≈ turnover − purchases, the implied correlation between turnover and purchases errors has a median of 0.89, and only 2.3% of cells give an impossible |ρ| > 1. So we can back out approximate covariances and put SEs on ratios such as aGVA/turnover. Employment costs aren't in the identity, so the labour share needs an assumed correlation.
   - The identity is only approximate by design. The technical report's formula (section 8.1, "Calculation of approximate GVA in the ABS") is turnover + movement in stocks + own-staff capital work + insurance claims received + other subsidies received + business rates + Vehicle Excise Duty − purchases − Work Programme receipts − total net taxes (total taxes for service industries). aGVA is at basic prices, so product duties come off. That deduction is large in a few divisions: pooled UK 2012 to 2024, (turnover − purchases − aGVA) is 62% of turnover for tobacco (12), 23% for refined petroleum (19), 13% for beverages (11), 5% for gambling (92) and 3% for wholesale (46). Those divisions must be excluded from the covariance trick.
5. **The published CoV is SE/value, at varying precision.** In the 2024 edition, 2022 to 2024 are full precision (99.5% match SE/|value| exactly) and 2012 to 2021 are rounded to 2dp (97% match within rounding). The remaining mismatches are tiny or negative cells: ONS computes CoV from unrounded values and keeps the sign. Computing CoV ourselves from the SE loses nothing, but for cells of a few £m any CoV is noise.
6. **The old hard-coded cell ranges would silently drop 2024.** `A7:I1575` covers 16 years × 98 rows and `A7:M16471` covers 12 years. The new script should read to the end of each sheet.

## 2. Shapes the old work used

From [code/ABS_error_rates.R](../code/ABS_error_rates.R):

- `data/abs_gva_se_combo.csv`: `SIC, Description, Country_Code, Country_and_Region, Year, GVA, GVA_SE, gva_min95, gva_max95, CoV100`. Two-digit, aGVA only, 2012 to 2023.
- `data/itl1_cp_withestimatederrorratefromABS.csv` and `_cv_`: `ITL_code, Region_name, SIC07_code, SIC07_description, year, value, CoV100, SE, gva_min95, gva_max95`. This is the shape every downstream function expects (`simulate_LQ_with_CIs`, `simulate_slopes`, `plot_sector_gva_with_errors`, the pairwise heatmaps and the focal LQ and slope plots). The values were region-by-industry GVA using region-by-industry sector groupings, with ABS CoVs grafted on.

The new script should produce a table in that second shape, but with ABS values and ABS SEs, so the existing functions run on it unchanged.

## 3. Plan for the new script

Proposed name: `code/ABS_direct_dataprep.R`. It would do data prep only, with no plots. Analysis and plotting would go in separate scripts that read its outputs, so this doesn't turn into another 3,700-line file.

### Step 0: setup and caching downloads

- Put the URLs in a named list at the top. Use the dated edition paths where ONS provides them (for example `/2024/absregionalqualitymeasures2024.xlsx`). The values file only has `current/` plus `previous/vN`, so record its edition from the cover sheet.
- Download into `local/abs_raw/`, which is gitignored, and skip files that are already there. ONS's Cloudflare rate-limited me (error 1015) after a handful of requests today, so re-downloading on every run will be fragile.
- Read the release date from each Cover Sheet and carry it as an `edition` column.

### Step 1: read the values

- Read the "All Regions" sheet only, with `skip = 6` and `col_types = "text"`, to the end of the sheet.
- Rename the columns to `SIC_raw, SIC_description, ITL_code, Region_name, year, turnover, aGVA, purchases, employment_costs`.
- Pivot long to one row per SIC × geography × year × variable, with numeric `value` plus `value_flag` (`[c]`, `[low]`, `[x]` or NA). Keeping the flags lets us show the suppression itself.

### Step 2: read the quality measures

- Read the "Section Division by Region" sheet, columns 1 to 13 (14 and 15 are empty), with `skip = 6`, to the end.
- Pivot long to `SE` and `SE_flag` per variable. Drop the published CoV, since it's recomputed exactly in step 4.
- Harmonise the aggregate labels to the values-file spelling.

### Step 3: harmonise sector codes

- Add a `level` column: `total`, `aggregate`, `section` or `division`.
- Add `SIC_code`: the two-digit string for divisions (`"01"` from `01 (Part)`) and the letter for sections.
- Give every division its parent `section` letter. There's a working division-to-section mapping in this session's check scripts.
- Add a `partial_coverage` flag for A, 01, P and Q.
- Optionally, a small `data/abs_siclookup.csv` with short names for plot labels, like `regxind_siclookup.csv`. The ABS descriptions differ from the region-by-industry ones, so that file can't be reused directly.

### Step 4: join and derive

- Join values to quality on `SIC_raw × ITL_code × year × variable`.
- Derive:
  - `CoV100 = 100 * SE / abs(value)`
  - `min95` and `max95` as `value ± 1.96 * SE`
  - `has_se` (SE present and > 0)
  - `positive` (value > 0), needed for log-normal draws and log slopes.
- Keep values back to 2008 (with `has_se = FALSE`) but default all analysis to 2012 to 2024. As well as the SEs starting in 2012, purchases (and so aGVA) changed apportionment method. Technical report section 1.4 says the new method was introduced in 2015, "from the 2013 regional publication onwards". (Corrected 25 Nov 2026: I'd written "between 2011 and 2012" and can't trace a source for that.)

### Step 5: a "suppressed remainder" pseudo-sector

(Called "remainder" in the built code, to avoid confusion with regression residuals. Decided 19 Oct 2026, after testing the alternative below.)

**What it does, in plain English**

- ONS hides ("suppresses", shown as `[c]`) some region × sector figures, so nobody can work out an individual business's numbers. For aGVA, 12.9% of two-digit cells in the 12 regions are hidden (2012 to 2024).
- The hidden amounts still count in the totals ONS *does* publish. For example, manufacturing in the North East (section C) and the North East's whole-economy total both include them.
- So for each section, the combined size of its hidden cells is: published section total minus the visible two-digit cells in it. That's the **suppressed remainder**. We know what the hidden cells add up to, but not how that splits between them.
- Each remainder becomes one extra row, labelled e.g. "Suppressed remainder: section C", for that region, year and variable. Sometimes the section total is itself hidden (some of B, D and E). Then the leftover goes into a single whole-economy remainder row for that region-year instead.
- **Why bother?** Anything that adds sectors up is otherwise too small by the hidden amount: regional totals, national totals, shares, and LQ denominators. With remainder rows, sums match the published totals to within £7m (rounding). `add_location_quotient_and_proportions` builds its totals by summing whatever rows it's given, so it needs this.
- **Its uncertainty.** Sampling errors are independent across sectors (check 2), so variances add: `SE_remainder^2 = SE_section^2 - sum of visible SE^2`. When that comes out at or below zero (independence only holds approximately), the SE is set to NA, meaning it can't be derived, rather than zero, which would claim the remainder is known exactly. 531 of the 2,497 remainder rows from 2012 on have no SE; the simulation functions hold those fixed.
- **What it is not.** It isn't an estimate of any individual hidden cell. Remainder rows are there to make totals right. They shouldn't be plotted, ranked or given LQs as if they were real sectors: filter on `is_remainder` (legacy file) or `level == "remainder"` (long table).

**The alternative tested first: estimating hidden cells from neighbouring years**

The idea was to estimate a hidden cell from the same region × sector in the years either side, where it is published. Tested on aGVA, 12 regions × two-digit, 2012 to 2024, using `data/abs_itl1_long.csv`. The script is [code/ABS_direct_suppression_test.R](../code/ABS_direct_suppression_test.R) (sections 1 to 4); it prints results and writes nothing.

- **Suppression is persistent, so there often isn't a neighbouring year to use.** Of 1,634 hidden cells, only 45% have the same cell published in an adjacent year, and only 14% on both sides. 18% are never published in any year. Half sit in series hidden in at least 10 of the 17 years. Even allowing neighbours up to 3 years away, 41% of hidden cells have nothing to work from.
- **Where neighbours exist, the estimates are rough.** We can test this on published cells, where the true answer is known: estimate each from the years either side and compare. Interpolating the cell's share of its section misses by a median 9.5% (90th percentile 37%), and only half the estimates land within 1 SE of the truth. For series that are sometimes hidden (more like the real hidden cells), the median miss is 14%. So this adds roughly as much error again as the sampling error.
- **On the real hidden cells it's worse.** The neighbouring-year estimates for a section's hidden cells should add up to the known remainder. Only 46% come within ±20% of it (10th to 90th percentile of the ratio: 0.45 to 1.54).
- **A hybrid does best, but only covers some cases.** We hid the two smallest sectors in fully published sections and rebuilt them three ways:

  | Method | Median error | Within 1 SE |
  |---|---|---|
  | Neighbouring years alone | 14% | 49% |
  | Known remainder, split in proportion to neighbouring-year shares | 10% | 61% |
  | Known remainder, split equally | 30% | 25% |

  The remainder fixes the total and the neighbouring years give the split. But it only works where every hidden cell in a section-year has a neighbour within 3 years: 45% of section-years.

**Decision:** use remainder rows as the default, and don't attempt cell-level estimates. The hybrid split is a possible later option, as extra flagged columns, for analyses that need individual hidden sectors.

### Step 6: revisions layer

- Download the 2023 edition (`previous/v14`) of the values file, and the 2023 quality file, which is already linked.
- For year 2023: `revision = 2024 edition - 2023 edition` for all four variables, plus `revision / SE` as a rough score. This answers "how big are revisions compared to the sampling error?", which isn't something the old chunk could look at.
- Possible extension: loop back over v8 to v13 (`.xlsx`) for a first-versus-revised history from about 2019. The v1 to v7 `.xls` files have older layouts and would be more work. See question 4.

### Step 7: outputs

| File | Contents | Notes |
|---|---|---|
| `data/abs_itl1_long.csv` | Master long table: `edition, ITL_code, Region_name, level, section, SIC_code, SIC_description, partial_coverage, year, variable, value, value_flag, SE, SE_flag, CoV100, min95, max95, has_se, positive` | Roughly 66k rows for 12 ITL1 + UK, 2012 to 2024, all levels and four variables. Large but smaller than the 40MB `slopes_mc_raw_draws.csv` already committed. |
| `data/abs_itl1_aGVA_legacyshape.csv` | Divisions (plus residuals if switched on), aGVA, 12 regions, 2012 to 2024, in exactly the old columns: `ITL_code, Region_name, SIC07_code, SIC07_description, year, value, CoV100, SE, gva_min95, gva_max95` | Drop-in input for the existing simulation and plot functions. |
| `data/abs_itl1_ratios.csv` | Ratios with approximate SEs (step 8) | Optional, see question 5. |
| `data/abs_itl1_revisions.csv` | Step 6 output | |

Alongside these, a helper `abs_legacy_shape(df, variable = "aGVA", level = "division")` would push turnover, purchases or employment costs through the same functions. One wart: the bounds columns would still be called `gva_min95` and `gva_max95` for compatibility. A later tidy-up could rename them in the functions.

The old files (`abs_gva_se_combo.csv` and the `itl1_*` files) stay untouched, because the existing chunk depends on them.

### Step 8: ratios with SEs

- **aGVA/turnover and purchases/turnover.** Use the delta method, with covariances implied by the identity:
  - `Cov(T,P) = (SE_T^2 + SE_P^2 - SE_G^2) / 2`
  - `Cov(G,T) = SE_T^2 - Cov(T,P)`
  - `Var(G/T) ≈ (G/T)^2 * (SE_G^2/G^2 + SE_T^2/T^2 - 2*Cov(G,T)/(G*T))`
  - Clip the implied ρ to [-1, 1] and flag the cells where clipping was needed.
  - Exclude the duty-heavy divisions (11, 12, 19, 92, and check 46), where aGVA is far from turnover − purchases.
- **Employment costs/aGVA** (a labour-share proxy) and **aGVA − employment costs**. There's no identity to lean on here, so show sensitivity to an assumed correlation (ρ = 0, 0.5, 0.9) or bound it. Interpretation caveats:
  - aGVA − employment costs is gross operating surplus (before depreciation, interest, dividends and corporation tax). It also contains business rates, VED and subsidies received, since aGVA keeps all three.
  - Employment costs exclude payments to working proprietors, so the owners' earnings in sole traders and partnerships sit in the "profit" residual. Self-employment-heavy sectors will look less labour-intensive than they are.
  - It can go negative. In libraries and museums (91), employment costs are 433% of aGVA, pooled 2012 to 2024.

### Step 9: checks built into the script

These would be `stopifnot` calls or printed diagnostics:

- 98 SIC rows per geography × year in the values data.
- The regions sum to the UK at `A to S (Exc K)` within 0.01%.
- Every 2012+ value row has a quality row (GB excepted).
- The recomputed CoV matches the published CoV.
- 2012 to 2022 aGVA and SE match `data/abs_gva_se_combo.csv` exactly. This passed today, and a failure would mean ONS has revised further back.
- The division-to-section quadrature ratio, printed as a diagnostic so a future edition that breaks the independence assumption gets noticed.

## 4. Questions and decisions

Decisions from Dan, 19 Oct 2026, except question 2, which is still open.

1. **Nominal or real?** The ABS is current prices only; the old growth slopes and pairwise year heatmaps used chained-volume region-by-industry values.

   **Decided: nominal.** Stick to what the survey actually measures. How hard "real" is gets picked apart later, as its own topic. Growth results need labelling as nominal growth.
2. **Main sector unit (open).** The question is which "building block" sector to use for comparisons (LQs, growth, telling regions apart). It's a trade-off between detail and certainty. Here's what each option means for aGVA, 12 regions, 2012 to 2024 (figures from section 5 of [code/ABS_direct_suppression_test.R](../code/ABS_direct_suppression_test.R)):

   | Level | Sectors | Hidden ([c]) | Median CoV | Year-on-year changes distinguishable from noise (95%) |
   |---|---|---|---|---|
   | Two-digit divisions | 81 (78 + D, L, P) | 12.9% | 9.9% | 23% |
   | Sections | 17 | 3.5% | 5.7% | 28% |
   | Whole economy | 1 | 0% | 1.5% | n/a |

   - **Two-digit divisions** give the most detail, and each has its own survey SE. But one cell in eight is hidden, so time series have gaps and some sectors (energy, mining, tobacco, refining) are mostly missing in some regions. Cells are small, so a quarter have CoVs above 17%. Most year-on-year movements in a region × sector can't be told apart from sampling noise.
   - **Sections** are far more complete and about twice as precise. But they hide a lot. Manufacturing (C) lumps 24 divisions together, from food to aerospace, so a region's distinctive manufacturing strengths disappear into an average. Precision doesn't buy as much as it sounds, either: even at section level, only 28% of year-on-year changes are distinguishable.
   - **Custom groupings** sit in between: groups of divisions chosen to fit a question, like the region-by-industry bins or a "cluster". SEs can be built properly by adding variances (check 2). But the grouping is itself a choice that needs justifying. And a group containing a hidden cell needs the remainder treatment or is incomplete.
   - **Practical implication.** This needn't be either/or. The long table holds every level, so an analysis can lead with sections for headline comparisons and drill down to divisions with the uncertainty shown. The legacy-shape file (and so the old simulation functions) currently uses divisions; switching it to sections is a small change to `abs_legacy_shape()`.
3. **Suppressed cells (step 5).** Tested estimating hidden cells from neighbouring years first. It doesn't work well enough: there's often no neighbouring year, and where there is, the estimates are rough.

   **Decided: remainder rows**, explained in plain English in step 5.
4. **Revisions.** **Decided: as built.** That's the planned revisions to 2022 and 2023 plus the 2023 error correction.
5. **Ratios (step 8).** **Decided: later.**
6. **England and UK rows.** **Decided: keep both** in the long table. The legacy-shape file stays ITL1 only.

## 5. Later, from the journal (not this script)

- **ITL2/ITL3 extrapolation.** Scaling SEs down a geography level needs:
  - business or local-unit counts by ITL2 × SIC × size band (UK Business Counts on Nomis is the IDBR-based source);
  - the ABS sample design (stratification and any census strata), from the ABS technical report.

  The national quality file's response rates by section and year are a useful input too: about 75 to 80% before COVID, 53% in 2019, 69.9% in 2024.
- **A caveat to carry through.** Regional ABS figures come from apportioning reporting-unit returns to local units with an employment-based model (see [abs_v_regbyindustry.md](abs_v_regbyindustry.md), section 5). The published SEs cover sampling error, not that apportionment model. The gap will matter more at ITL2 and ITL3.

## 6. Build status (19 Oct 2026)

### Files

- [code/ABS_direct_functions.R](../code/ABS_direct_functions.R): readers (work on the 2022, 2023 and 2024 editions), SIC harmonising, the D/L/P copy-down, suppressed remainders, derived columns, the legacy-shape helper and edition comparison.
- [code/ABS_direct_dataprep.R](../code/ABS_direct_dataprep.R): downloads (cached in `local/abs_raw/`, gitignored), joins, checks, outputs. Runs in about 20 seconds once the files are cached.
- [code/ABS_direct_suppression_test.R](../code/ABS_direct_suppression_test.R): the neighbouring-years test behind step 5, and the sector-level trade-off figures in question 2. Reads `data/abs_itl1_long.csv` and prints results only.
- [code/ABS_direct_correlation_test.R](../code/ABS_direct_correlation_test.R) (added 25 Nov 2026): where the regional SE correlation sits (England vs its regions, UK vs the four countries), behind check 3 and section 5 of [ABS_guide.md](../docs/chunks/uncertainty_from_the_ABS/ABS_guide.md). Section 3 compares the regional file's UK whole-economy SE with the national file's (guide section 4).
- [code/ABS_direct_sic_reclassification_test.R](../code/ABS_direct_sic_reclassification_test.R) (added 25 Nov 2026): how much aGVA changes two-digit division between national (business SIC) and regional (site SIC) figures. It's behind "Site SIC vs business SIC" in section 4 of the guide. Reads `data/abs_itl1_long.csv` and prints results only.
- [code/ABS_direct_pairwise_test.R](../code/ABS_direct_pairwise_test.R) (added 25 Nov 2026): the old growth-grid rule (95% CIs don't overlap) against a proper test of the difference between years, and the within-England correlation per pair of regions. It's behind sections 2 and 3 of [ABS_viewers_plan.md](../docs/chunks/uncertainty_from_the_ABS/ABS_viewers_plan.md), the plan for rebuilding the three site viewers on ABS data. Prints results only.
- [code/ABS_viewer_functions.R](../code/ABS_viewer_functions.R) (added 25 Nov 2026) holds the shared viewer code:
  - year-pair statistics and the colour scales;
  - the hanging-triangle plots;
  - joint LQ draws across years;
  - meta-regression slopes.

  [docs/chunks/uncertainty_from_the_ABS/viewer_options.qmd](../docs/chunks/uncertainty_from_the_ABS/viewer_options.qmd) uses it to draw every display option in the viewers plan on ABS data.
- The LQ viewer (added 25 Nov 2026):
  - [code/ABS_viewer_dataprep.R](../code/ABS_viewer_dataprep.R) writes `docs/chunks/uncertainty_from_the_ABS/viewers/data/lq_inputs_aGVA.js` (211 KB, under 2 seconds). It holds values, SEs and flags at section and division level, plus the units that make the LQ totals match the published ones.
  - The page is `docs/chunks/uncertainty_from_the_ABS/viewers/lq/index.html`. It draws its Monte Carlo samples in the browser (`viewers/shared/lq_sim.js`).
  - [code/ABS_viewer_lq_check.R](../code/ABS_viewer_lq_check.R) runs that JavaScript in node, through `code/ABS_viewer_lq_check.js`, and compares it with the same calculation in R. It prints results only and takes about 15 seconds.
- Outputs:
  - `data/abs_itl1_long.csv` (17 MB): all four variables, 12 ITL1 + England + UK, 2008 to 2024, all SIC levels plus remainder rows.
  - `data/abs_itl1_aGVA_legacyshape.csv` (1.5 MB): 91 sectors (78 two-digit, the D/L/P copies and 10 remainder types), 12 regions, 2012 to 2024. It has the old columns plus `is_remainder` and `provisional`.
  - `data/abs_itl1_revisions.csv` (3 MB).

### How the section 4 decisions show up in the code

1. Nominal: nothing is deflated.
2. Sector unit (still open): the legacy-shape file uses two-digit divisions; every level is in the long table.
3. Remainder rows are on (`include_remainders <- TRUE`). Suppressed two-digit cells are dropped from the legacy-shape file, so its sums match the published totals.
4. Revisions: the planned revisions for 2022 and 2023 and the 2023 error correction. Going further back means adding editions to the `abs_files` table, though older `.xls` layouts may need reader changes.
5. Ratios (step 8) are not built.
6. England and UK are kept in the long table. ABS region names are kept ("East of England", not "East").

### What the checks found

- Every check passes:
  - 98 rows per geography × year.
  - Every 2012+ value row has a quality row.
  - The regions sum to the UK within 0.0002%.
  - Divisions plus remainders add up to the published whole-economy totals within £7m (rounding).
  - The section-vs-quadrature ratio has a median of 1.004.
  - 2012 to 2022 match `abs_gva_se_combo.csv` 100% for both values and SEs.
  - There are no back revisions to earlier years.
- **Remainder SEs.** 531 of the 2,497 remainder rows from 2012 on have no derivable SE (set to NA, so simulations hold them fixed):
  - 381 are section remainders where the visible two-digit variances already exceed the section variance. The median overshoot is 4%, consistent with independence only holding approximately, and these remainders are small (a median 3.2% of the section).
  - 94 are section remainders where a visible cell has a suppressed SE.
  - 56 are whole-economy remainders.
  
  Where an SE is derivable, remainder CoVs are higher than for ordinary two-digit cells (median 14% vs 9%). A possible fallback for the NA cases is to borrow the section's CoV.
- **Smoke test.** `simulate_LQ_with_CIs` and `simulate_slopes`, extracted unchanged from `ABS_error_rates.R`, run on the legacy-shape file. For example, 2024 fabricated metal LQs run from West Midlands 2.36 (95% interval 2.21 to 2.54) to London 0.10. The pre-existing `rlnorm` NA warnings are harmless: `ifelse` evaluates draws for rows without SEs and then discards them. The only missing outputs are:
  - five tobacco LQs, where every visible regional value is 0;
  - 15 slope series with fewer than three positive years.

### LQ viewer build (25 Nov 2026)

This is the first of the rebuilt site viewers: [docs/chunks/uncertainty_from_the_ABS/viewers/lq/index.html](../docs/chunks/uncertainty_from_the_ABS/viewers/lq/index.html). It opens straight from disk, with no server needed. It isn't linked from the site index yet, and isn't committed. The design and phase notes are in sections 6 and 7 of [ABS_viewers_plan.md](../docs/chunks/uncertainty_from_the_ABS/ABS_viewers_plan.md).

**Pipeline: R builds the data, the browser draws the samples.**

- **R builds the inputs.** [code/ABS_viewer_dataprep.R](../code/ABS_viewer_dataprep.R) writes `viewers/data/lq_inputs_aGVA.js` (211 KB) in under 2 seconds. It holds:
  - values, SEs and flags for every region × industry × year, at section and division level;
  - an 'other' unit per region-year and a 'hidden' unit per industry-year, so that drawn totals match the published ones;
  - revision sizes for the provisional-year note.

  It's a script that sets a global rather than JSON, so the page works from `file://`. The input builder is `lq_inputs()` in [code/ABS_viewer_functions.R](../code/ABS_viewer_functions.R).
- **The page draws the samples.** `viewers/shared/lq_sim.js` makes 1,000 joint draws of every unit, log-normal and mean-centred, with the MA(1) link between years. It then works out LQs, changes and probabilities within each draw. That takes 0.1 to 0.3 seconds per view, and the worst case (3-year windows with ρ₁ = 0.45) is 0.26 seconds.
- **Why not precompute.** Start and end years, 3-year averages, two levels, two views and two ρ₁ values give too many combinations: about 35 MB to store, against 211 KB of inputs.
- **R stays the reference.** `lq_window_draws()` in R does the same calculation. [code/ABS_viewer_lq_check.R](../code/ABS_viewer_lq_check.R) runs the page's JavaScript in node, through `code/ABS_viewer_lq_check.js`, at 4,000 draws each, and compares the two:
  - central LQs match exactly;
  - P(LQ > 1) and P(rose) are within 3 Monte Carlo SDs for 99.3 to 100% of cells (99.7% expected);
  - 95% ranges agree to about 1.5%;
  - the same cells are left out in both.

**What the page does.**

- **Quantile dots by default,** captioned "Each dot is 1 of 20 equally likely outcomes". The dots are the 2.5th, 7.5th, … 97.5th percentiles of the draws. Blue is above 1 and orange below, with "chance above 1" per row.
- **Error bars toggle.** The thick part is ±1 SE (16th to 84th percentiles) and the thin part the 95% range; the point is the LQ from the published values. The bars sit under the dots rather than replacing them.
- **Sections (17) or divisions (81).** Divisions are the finest detail the ABS publishes for regions.
- **Two views:** one industry across all 12 regions, or one region across all industries.
- **From and To sliders.**
  - Change in LQ gets its own panel of quantile dots, with "chance it rose" counted within draws. Blue means it rose, orange that it fell.
  - The start year's LQ shows as a tick on the LQ panel.
  - Dragging one slider past the other pushes the other along.
- **One year or 3-year average.** A 3-year point is the LQ of the three years' average values, labelled by its window (for example 2022–24).
- **The provisional year.** When 2024 is in view, a note says it's provisional, with how much the latest year moved when it was last revised.
- **Other controls:** sort by LQ, change, or region or SIC order, and the year-to-year error correlation (0 by default, or 0.45).
- **Reading the numbers:**
  - hover and keyboard-focus tooltips;
  - a table view;
  - links that keep the current view (`?view=…&level=…&sector=…&from=…&to=…`).
- **Display:** light and dark mode, and on phones the change panel stacks under the LQ panel.
- **Colours.** Dots use step 4 of each arm (#368BCF, #CC6D08), the same as the bake-off. The pair passes the dataviz colour-blindness check on both the light and dark surfaces.

**Choices made along the way (open to change).**

- **Defaults:** division 25 (fabricated metals), all regions, 3-year averages from 2012–14 to 2022–24 (using 2 years where a cell can't use the third), ρ₁ = 0, sorted by LQ.
  - The default was one year, 2012 to 2024, until 25 Nov 2026. Links without `avg` now mean 3-year averages, and one-year links carry `avg=1`. Switching from the 2012–14 window to one year starts From at 2012, not 2014.
  - "3-year, or 2 if one's missing" became the default on 26 Nov 2026. Links without `flex` now mean that; plain 3-year links carry `flex=0`. See "3-year windows that fall back to 2 years" below.
- **Robust axis.** A few very uncertain rows used to stretch the axis (to +900% for Yorkshire and the Humber's film and TV), squashing everyone else. Now each row's dots can widen the axis only so far beyond its central value. The limit is 1.25 × the median row's 95% spread, and at least ×1.5 either way. Dots beyond the axis are counted at its edge ("8▸").
- **Dot size per row.** Each row uses the biggest dot size, down to 2.6 px, whose columns fit the row height. Dots only overlap if even that doesn't fit.
- **Hidden rows are compact,** with a note saying which year and why (suppressed, too small to publish, not available).
- **No-SE cells** (25 division cell-years) show the published value only, without dots.
- **SEs for the 'other' and 'hidden' units.**
  - They come from the variance difference, sqrt(parent SE² − visible SE²), as with the remainder rows.
  - Where that isn't positive, they come from the median CoV of the visible cells.
  - CoV is capped at 100%, so tiny units can't throw extreme draws. 32 units hit the cap.
  - Units that are negative or zero are held fixed. At division level, that's 2 'other' and 11 'hidden' units, where the suppressed cells net to a loss (for example motor vehicles 2023).

**What the build found.**

- **The bake-off's denominators were wrong.** `lq_draws()` summed the visible regions, so a hidden region made the UK industry total too small and everyone else's LQ too high. The new inputs use the published UK totals, with the hidden part drawn as a remainder.
  - In 2023, in division sectors with a hidden region, the median LQ moves by −6%, and 59% of those LQs move by more than 5%.
  - Sectors with nothing hidden are unchanged.
- **ONS suppresses some UK values themselves.**
  - This happens in 78 of 1,053 division industry-years and 8 of 221 section industry-years.
  - Most are tiny sectors where every region is hidden too (coal, metal ores, tobacco), but there are also single years such as food products 2024 and chemicals 2023.
  - Those LQs use the visible regions only, and the page marks them with †.
- **Some LQs can't be estimated.** Where negative cells almost cancel the rest, the UK total gets near zero in some draws. Libraries and museums in 2012 is an example: visible regions sum to −£21m against a UK value of £38m, and the LQ draws run from −170 to +250. Cells are left out ("can't be estimated") when the UK industry total isn't positive in every draw, or the LQ itself goes non-positive.
- **Revisions to the provisional year,** 12 regions, aGVA:

  | Level | Year revised | Median move | 90th percentile | Moved more than 1 SE |
  |----|----|----|----|----|
  | Division | 2022 | 1.9% | 11.5% | 16% |
  | Division | 2023 | 1.7% | 10.5% | 16% |
  | Section | 2022 | 1.7% | 6.7% | 17% |
  | Section | 2023 | 1.5% | 6.9% | 17% |

  Revisions are uncertainty the dots don't show. The page's method notes say so.
- **To check:** London's manufacturing (section C) LQ rises about 30% from 2023 to 2024, with "chance it rose" over 99%. 2024 is provisional, and I haven't looked into why.

**Checks run.**

- **R against JS,** as above.
- **Smoke test in headless Chrome.** It covered 610 views: both levels, every industry and every region, under five year settings (2012 to 2024; 2023 to 2024 with ρ₁ = 0.45; 3-year 2012–14 to 2022–24; a single year; 3-year with error bars). There were no console errors, and no NaN, undefined or Infinity in the chart or table.
- **Controls test.** It covered:
  - sliders crossing;
  - section ↔ division keeping the industry (25 → C → 25);
  - 3-year mode moving the slider minimum to 2014;
  - region view drawing 81 rows;
  - keyboard focus showing the tooltip.
- **Screenshots** checked by eye in light, dark and phone layouts.
- **Where the browser tests live.** They ran from a throwaway puppeteer-core script outside the repo, using the installed Chrome. Add it to the repo if they need to be rerunnable.

**Machine time.** Data prep takes under 2 seconds, the R check about 15 seconds, the browser smoke test about 2 minutes, and each page draw 0.1 to 0.3 seconds.

**Not built yet:**

- rank probabilities (plan section 5.2);
- the hanging triangle of LQ change on click;
- the comparator grid for a focal region (plan section 5.3);
- the growth page;
- a link from the site index or the chunk page.

### LQ viewer: grouping and rankings (25 Nov 2026)

**One region's divisions are grouped by section.** This is the default sort for "one region, all industries" at division level.

- Sections are ordered by the average of their divisions' LQs, weighted by each division's UK aGVA for the window. With nothing hidden, that weighted average equals the section's own LQ.
- Hidden divisions are left out of the average, and the section's header says how many. With many hidden, the average rests on few divisions: in Northern Ireland, mining's 3.19 comes from one division of five.
- Within a section, divisions run from highest LQ to lowest, with hidden ones last. They were first built in SIC order, which turned out to be a misreading of what was wanted.
- Each section's header is a shaded band, with the section average drawn as a ◆ on the LQ axis and labelled, for example "1.77 average, from 17 of 24 divisions". This makes the order visible: the markers step left down the page. On phones the marker and label move to a second line when they would run into the section name. Text-only headers made the ordering hard to check by eye.
- The drawn order was checked by reading it back from the page, across every region under four year settings (48 views). Sections always ran from the highest average down, and divisions within each from the highest LQ down.
- The other sorts (LQ, change, SIC order) still give one flat list. Switching view or level carries a default sort over to the new view's default, and keeps any other sort.

**Rankings in the Industry list (divisions only).** Four options sit above the divisions, with a "How many" selector (3, 5, 10 or 20; 5 by default). Each shows the top or bottom n divisions, with all 12 regions under each.

- **Most and least concentrated:** the SD across regions of log LQ, so LQs of 2 and 0.5 count as equally far from 1, as they look on the chart's log axis. The SD of raw LQ gives almost the same least-concentrated list. Its most-concentrated list leans to divisions with one very high LQ, bringing in motor vehicles and beverages, and drops paper and publishing.
- **Most and least uncertain:** the mean across regions of log(97.5th ÷ 2.5th percentile). Only cells with draws count, so hidden cells, cells with no SE and cells that can't be estimated are left out.
- Both rank on the To window. A division needs at least 6 regions with an LQ (or a range) to be ranked. For 2024 that leaves out 10 of 81, including the most concentrated ones in reality (coal, oil and gas, metal ores, tobacco), because ONS hides most of their regions. The note above the chart lists them.
- In 2024, the most concentrated are fishing, mining support, paper, pharmaceuticals and other transport equipment. The least concentrated are food and beverage services, education, building services, employment activities and land transport. The most uncertain are libraries and museums, membership organisations, mining support, creative arts and film/TV. The least uncertain are retail, food products, gambling, residential care and education.
- Within each division, regions follow the Sort control. A ranking's † and * go on the division's header rather than on every region row.
- Choosing sections and then divisions again brings the ranking back, if the section wasn't changed in between.

**Checks.**

- **Smoke test:** 685 views, now including every ranking at n = 3 and 20 under all five year settings, and each region-view sort. There were 0 errors and no NaN, undefined or Infinity in the chart or table.
- **Controls test:** the view, level, ranking and sort changes above all landed on the expected URL and row counts.
- **Draw time:** the heaviest view (20 most uncertain, 3-year windows, change, ρ₁ = 0.45) draws 240 rows in 0.37 to 0.48 seconds.
- **R reference check:** rerun, still passes. `lq_sim.js` now also returns the window's UK totals, for the weights.
- **Screenshots** checked by eye on desktop and phone. On phones, group subtitles wrap onto a second line.

### LQ viewer: leaving out London (25 Nov 2026)

**Why.** London warps everyone else's LQs. It's 26.5% of ABS aGVA in 2024, so it pulls the UK's industry shares a long way towards its own. A "Compare with: UK excluding London" switch treats the other 11 regions as their own economy, and works out LQs within it.

**How big the effect is (2024, published values).** Within one industry, leaving London out multiplies every other region's LQ by the same factor, (S/G) ÷ (S′/G′). So their order doesn't change; the line at 1 moves. Across industries the factors differ, so one region's industries reorder.

| | Sections | Divisions |
|----|----|----|
| Factor on other regions' LQs | ×0.75 to ×1.37 | ×0.60 to ×2.62 |
| Biggest rises | Information and communication ×1.37 (London 46% of UK), professional ×1.24 | Publishing ×2.62 (London 72%), information services ×2.36, advertising ×2.09 |
| Biggest falls | Agriculture ×0.75, manufacturing ×0.78 | Motor vehicles ×0.60 (London's aGVA is negative), paper, fishing, machinery |
| Other regions' LQs that cross 1 | 35 of 177 | 112 of 645 |

**What it needs: the rest-of-UK total for each industry.** No London data is needed in principle: the LQs are ratios within the 11-region geography. But ONS doesn't publish an "11 regions" industry total, so it has to be built, in one of two ways:

1. **Sum the 11 regions.** This works when all 11 are published.
2. **UK total minus London.** This works when London is published, and keeps any hidden non-London regions in, because the published UK total includes them.

The all-industry total for the rest of the UK is always known: it's the sum of the 11 published region totals.

My first scoping note said "London's own value has to be published". That was wrong as a general statement, and Dan caught it: London's value only matters through route 2.

**Where both routes fail.** London is never hidden at section level, so sections are always exact. At division level London is hidden in 9 to 16 of 81 divisions a year, 156 division-years in all:

- 1 is fine: London is the only hidden region, so route 1 works.
- 41 have no published UK value either. The whole-UK page already uses the visible regions there, and the rest-of-UK version uses the visible non-London regions, with the same † caveat.
- **114 are a real gap:** London and at least one other region are hidden, and all that's known is their combined value.

The section table can't separate London's part in any of the 114. In every case London has two or more hidden divisions in the same section. That is ONS's secondary suppression, which hides extra cells so a hidden one can't be worked out by subtraction.

In 2024 the gap includes divisions where London matters most: film and TV, telecoms, pharmaceuticals, scientific R&D and gambling.

**Options for the gap, and the choice.**

- **Leave them out (chosen).** Those division-years get a row note: "Rest-of-UK total not known in 2024: London and another region hidden". Over all years that loses 749 of 11,583 non-London division cell-years (6.5%).
- **Sum the visible non-London regions (rejected).** The total would be too small and the LQs too high, by up to about 50% for telecoms 2024.
- **Draw within limits from the published totals (not built, possible later).** London's region and section totals, and the other hidden regions' totals, limit how much of the hidden value is London's. Across the 101 usable cases, the ex-London LQ would be pinned to within a median ×1.23 (p75 ×1.62, p90 ×2.46), and to within ×1.1 for 35. But it's ×2.4 for film and TV 2024, and ×7 to ×18 for coke, air transport and water transport, so those would still be left out. It also assumes hidden values aren't negative.

**How many divisions drop out, by year setting.** One bad year in a window loses the whole window, and a change needs both windows.

| Setting | Divisions left out (of 81) |
|----|----|
| One year | 5 to 13 a year (13 in 2024) |
| 2024 vs 2012 | 21 |
| 3-year, 2022–24 | 18 |
| 3-year, 2012–14 vs 2022–24 (the default) | 24 |
| Any setting, sections | 0 |

**What was built.**

- **`viewers/shared/lq_sim.js`:** `windowDraws(years, n, rho, exclude)`. The left-out region's cells leave the industry totals, and its all-industry total leaves the grand total. Where it's hidden and no other region is, the industry's hidden remainder (which is its value) comes out too. Two new flags: 7 for "rest-of-UK total not known" and 8 for the left-out region's own cells. With `n = 0` it returns central LQs only, cheaply.
- **`code/ABS_viewer_functions.R`:** the same `exclude` argument for `lq_window_draws()`, so R stays the reference.
- **The page.**
  - A "Compare with: Whole UK / UK excluding London" switch, with `exlon=1` in links. Whole UK stays the default.
  - London's rows go. In the region list, London is greyed out as "(left out)". If London was the region on show, the view moves to Yorkshire and the Humber, and a note says so.
  - Rankings run over 11 regions. Section averages are weighted by rest-of-UK aGVA.
  - Titles and the legend say "compared with the UK excluding London".
  - The tooltip and table add each cell's LQ against the whole UK, from the published values, so the effect can be read row by row.
  - The "How this is worked out" section has a new "Leaving out London" part.
- **Notes now sit in a fold.** "Notes on this view (n): 2024 is provisional · London left out · …" is closed by default, and its summary line names each note in a few words. Dan asked for this as the notes were getting long, and it's the pattern for future pages.

**Choices made without asking (open to change).**

- London only, rather than "leave out any region". The code takes any region, so a general version, including the usual "this region against the rest of the UK", only needs a different control.
- London's own LQ against the rest of the UK isn't shown. It's well defined, but it's outside the 11-region geography.

**Checks.**

- **R against JS,** three new leave-London-out cases (division 2024; division 2012–14 vs 2022–24 with ρ₁ = 0.45; section 2024 vs 2015):
  - central LQs identical;
  - probabilities within 3 Monte Carlo SDs for 99.6 to 100% of cells;
  - 95% ranges within about 1.5%;
  - the same cells left out.
- **Hand calculation** from the published numbers (new section 4 of `ABS_viewer_lq_check.R`): (x / T_r) ÷ (rest-of-UK industry total ÷ sum of the 11 region totals). It matches the page exactly for 628 division and 177 section cells in 2024.
  - A first version used UK − London everywhere, and differed by up to 0.22%. That came from an existing rule: where no region is hidden, an industry's total is the sum of the 12 regions, which differs slightly from the published UK value. With route 1 used where all 11 are published, the match is exact.
- **Same factor within each industry:** the ratio of ex-London to whole-UK LQ varies across regions by at most 4×10⁻¹⁶, over 64 divisions.
- **Browser tests:**
  - the switch, London's rows, the greyed-out region option, the move off London with its note, the tooltip's two LQs, the notes fold, and telecoms 2024's row notes;
  - smoke test: 959 views, now with two leave-London-out settings across every view, 0 errors and no NaN, undefined or Infinity;
  - screenshots checked in light, dark and phone layouts.

**Machine time.**

- **Leaving London out costs the same as the whole UK.** A 3-year view with a change takes about 0.6 to 0.7 seconds on its first draw either way (0.57 s against 0.60 s for Yorkshire and the Humber's divisions). Switching back and forth after that is instant (0.01 to 0.03 s), because both are cached.
- **The 3-year default is slower to open** than the earlier one-year default (about 0.6 s rather than 0.1 to 0.3 s).
- **The R check** now takes about 50 seconds with its 8 cases.
- **The browser smoke test** takes about 5 minutes.

### LQ viewer: 3-year windows that fall back to 2 years (25 Nov 2026)

**Why.** With London left out, a 3-year window loses a division if the rest-of-UK total is unknown in any one of its three years. At the default windows, that left out 21 to 24 divisions. Dan asked for a "3-year, or 2 if one's missing" option, to get some back.

**How it works.** A third "Each point is" option: "3-year, or 2 if one's missing". It was added as an option on 25 Nov 2026, and became the default on 26 Nov at Dan's request. Plain "3-year average" (`flex=0` in links) uses only cells with all three years.

- A cell can use a year if it's visible that year and, with London left out, its rest-of-UK total is known. A cell that can use only two of its window's three years uses those two. One that can use fewer is left out, as before.
- **All four parts of the LQ use the same two years:** the cell, its region's total, the industry total and the all-industry total. Otherwise the ratio would mix periods. So it's the LQ of those two years' combined values.
- It works per cell, so it also recovers cells that ONS hides in one year of three, with or without London. Each set of years' totals is worked out once and shared by every cell that uses that set.
- **Marking the 2-year rows.** They were first marked with ‡ after the row name. Once the option became the default, Dan asked for a clearer indicator, so ‡ was replaced by a small outlined "2y" badge.
  - The badge sits just left of the panel's percentage: on the LQ panel when its window used two years, and on the change panel when either window did.
  - A legend key explains it.
  - On phones the percentage column is 6px wider (56px) so a badge fits beside ">99%". If a badge would run into a count of off-axis dots, it moves above the percentage instead.
- **Saying which years.** The tooltip says which years were used and why the other was skipped, for example "2022–24 uses 2022 and 2023 only: 2024 is hidden". So do the row's screen-reader label and the table's note column. A "2y: 2-year averages" note in the fold says how many rows use two years.
- The dots for these rows come out a little wider, as fewer years are averaged.
- Within a change, each window chooses its own years, so a row can use 3 years at one end and 2 at the other.

**What it gets back (divisions, 2012–14 vs 2022–24).**

| | Cells with a 2022–24 LQ | …and a change | Divisions with any LQ | Divisions left out for the rest-of-UK total |
|----|----|----|----|----|
| Whole UK, 3-year | 706 | 662 | 78 | – |
| Whole UK, 3 or 2 | 817 (111 on 2 years) | 785 | 78 | – |
| No London, 3-year | 556 | 530 | 60 | 21 |
| No London, 3 or 2 | 684 (128 on 2 years) | 647 | 70 | 11 |

- **Sections:** 11 more cells with an LQ and 20 more with a change, with or without London.
- **Telecoms with London left out:** 7 of 11 regions now have an LQ, against none before.
- **The 21 here vs the 24 in the last entry:** the 24 counted divisions with an unknown-total year in either window. The 21 counts divisions where a region's LQ is lost for that reason. In the other 3, every region with a missing year is hidden anyway, so those cells are flagged hidden rather than for the total.

**The code.** `lq_sim.js` was restructured, with the R mirror changed to match:

- `yearDraws()` draws one year and returns that year's cells and totals.
- `windowDraws(years, n, rho, exclude, minYears)` records which years each cell can use, sums the totals once for each set of years, and works out each cell's LQ from its own set.
- `lq_window_draws(..., min_years)` in R does the same, grouping cells by which years they use.

With `minYears` left at the window length, it's the plain 3-year window.

**Checks.**

- **The rework didn't change the plain windows.** JS against R gives the same results as before the rework for all 8 earlier cases: the same cells left out (186, 186, 266, 173, 10, 327, 416, 27), identical central LQs, and the same probability agreement. The node timings fell, by a fifth to two-thirds depending on the case.
- **The new path agrees with R.** Two new cases (2022–24 vs 2012–14 with 2 of 3; and the same with London left out and ρ₁ = 0.45) gave identical central LQs and probabilities within 3 Monte Carlo SDs for 99.7 to 99.9% of cells. Section 5 of the check script looks at the 2-year cells alone: JS and R pick the same ones (110 whole UK, 128 no London), with identical central LQs and every probability within 3 SDs.
- **The hand calculation and the same-factor check** (section 4) still pass. The count of division cells left out for the rest-of-UK total in 2024 went from 78 to 80, because the order of checks changed slightly: a cell whose total is unknown and whose value isn't positive is now flagged for the total. Both are left out either way.
- **Browser:** the option and its link setting, 2-year rows and their tooltip, the note, and switching to one year turning the fallback off. Screenshots were checked on desktop and phone. On phones the button reads "3-year, or 2", to fit.
- **The new default (26 Nov):** the page opens on "3 or 2", with no `flex` in the link. "3-year average" adds `flex=0`. One year drops it, and going back restores the default. An old `flex=0` link opens plain 3-year.
- **The 2y badges:** checked by eye in light, dark and phone layouts. Badges, legend key, note and screen-reader label all appear together; Yorkshire and the Humber with London left out has 17 badges across 9 rows.
- **Reruns after the default change:** the smoke test passed (1,233 views, 0 errors, no NaN, undefined or Infinity), now with plain-3-year settings marked `flex=0` and two settings on the new default. The section-order readback passed too (48 views).
- **Smoke test:** 1,233 views, now with two "3 or 2" settings (whole UK; and London left out with ρ₁ = 0.45) across every view. There were 0 errors and no NaN, undefined or Infinity. It takes about 7 minutes.
