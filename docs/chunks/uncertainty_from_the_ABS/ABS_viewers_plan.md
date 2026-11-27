# ABS viewers: rebuilding the three pages, and better ways to show real change

Plan written 25 November 2026. It builds on [ABS_guide.md](ABS_guide.md), [abs_firstpass.qmd](abs_firstpass.qmd) and the data plan, [abs_direct_uncertainty_planner.md](../../../llm_output/abs_direct_uncertainty_planner.md).

## Summary

- **What we're doing.** We're rebuilding the three viewers on the [RegEconWorks site](https://danolner.github.io/RegEconWorks/) in this chunk:
  - [growth grids](https://danolner.github.io/RegEconWorks/growth_errorgrids_viewer/);
  - [LQ error bars](https://danolner.github.io/RegEconWorks/lq-errorbars-viewer/);
  - [triangle plots](https://danolner.github.io/RegEconWorks/triangle-plot-viewer/).
- **The data changes.** The new pages use ABS values and ABS SEs directly, from `data/abs_itl1_long.csv`. The old pages used region-by-industry GVA with ABS CoVs grafted on. They stay as they are, because the published chunk links to them.
- **The main idea.** Replace the yes/no "distinguishable at 95%" colours with one continuous colour scale. It shows three things at once:
  - which way a difference goes;
  - how big it is;
  - how sure we are of its direction.

  The same scale works for growth between years, for LQs between regions and for LQ change over time.
- **Recommended growth page.** Each region's time series sits directly above a "hanging triangle" holding every pair of years. Each diamond in the triangle sits under the midpoint of its two years, so the series and the comparisons share one x-axis. That means no hover is needed.
- **The old grid's test was also too strict.** It treated "95% CIs don't overlap" as the test.
  - On two-digit ABS data, that rule calls 31% of year pairs different. A proper 95% test of the difference calls 43%.
  - A further 29% of pairs are between 80% and 97.5% likely to have moved in the direction shown. The old grid shows all of them as plain grey.
- **How it gets built.**
  - R does all the statistics.
  - The pages load small JSON files, one sector at a time, and draw them with D3.
  - The Quarto write-up uses the same numbers.
- **What's next.** Start with a static bake-off of the candidate displays on four or five test cases, so Dan can pick before any page is built (section 7).

## 1. What the three pages do now

All three are image viewers. JavaScript swaps between PNGs made by [code/ABS_error_rates.R](../../../code/ABS_error_rates.R).

| Page | Question | Data and method | What it shows |
|---|---|---|---|
| `growth_errorgrids_viewer` | For one sector, in which ITL1s can we tell one year from another? | Region-by-industry chained-volume GVA, 2012 to 2023, with ABS CoVs grafted on. Two years "differ" if their 95% CIs don't overlap (`plot_pairwise_year_heatmap_direction`). | 12 square year × year grids per sector. Hovering on a region pops up that region's time-series PNG, found using eyeballed pixel coordinates (`panel_coords.js`). There are 73 grids and 876 time-series images, 131 MB in all. |
| `lq-errorbars-viewer` | For one sector, which ITL1s are specialised, and how sure are we? | Current-price region-by-industry GVA with grafted SEs. 500 log-normal Monte Carlo draws (`simulate_LQ_with_CIs`). | One PNG per sector: each region's LQ in 2023, with its 2.5th to 97.5th percentile range. There's also a 2017 vs 2023 view with the two years side by side. |
| `triangle-plot-viewer` | For one ITL1, in which sectors is it above or below each other ITL1? | A z-test on the LQ difference using the Monte Carlo SDs (`plot_focal_LQ_year_comparison`). The slopes version does the same with growth slopes (`plot_focal_split_coloured`). | A sector × region grid. Each cell is split into two triangles, for two years or for 90% and 95% CIs, coloured higher, not separable or lower. It shows the top and bottom 15 sectors by count of significant differences. |

The `docs/miscimages` folder behind these pages is 178 MB.

## 2. What changes with ABS-direct data

- **Cash values only.** Nominal was decided on 19 October. UK whole-economy aGVA rose 86% in cash terms from 2012 to 2024, so nearly every long-span difference will show as "up". Section 4.6 suggests a "share of the UK sector" view that takes most of that out.
- **Thirteen years with SEs.** 2012 to 2024 gives 78 pairs of years per series. The old grid had 12 years and 66 pairs.
- **Sector level is still open** (question 2 in the data plan). The pages can carry both sections and two-digit divisions, with a toggle. The toggle is also a good way to show the trade-off between detail and precision.
- **Hidden cells.** Cells ONS hides (`[c]`) show as gaps in the series and as crossed-out diamonds. Remainder rows go into LQ denominators but are never shown as sectors.
- **2024 is provisional.** Mark it on every chart.
- **Four variables.** Start with aGVA. Turnover, purchases and employment costs can follow with the same code.
- **Correlations between sampling errors:**
  - **Across sectors:** independent (data plan, check 2).
  - **Across regions:** the within-England correlation is real but tiny for any one pair of regions. The implied correlation between two English regions has a median of −0.027 (interquartile range −0.048 to −0.007). That raises the SE of a difference between two regions by about 1.4%. It only matters in sums over many regions. So the pages can ignore it for pairwise comparisons, with a note saying so. This answers the "consider whether the LQ simulation should allow for it" item in section 7 of the guide.
  - **Across years:** positive for consecutive years, and not published by ONS. Section 2.1 explains why, and how the plan handles it.
- **What "real" means here.** A "real" difference is one that sampling error can't explain. The published SEs leave other errors out, such as the site-splitting model, site SIC changes, method changes and revisions (guide sections 3 and 4).
  - **Persistent errors.** Some of these, such as how a big firm's output is split between regions, probably repeat from one year to the next. Those mostly cancel in changes over time, but not in levels or LQs.
  - **Breaks.** A method change or a reclassified site shows up as a "real" jump. Plan a short list of known breaks to mark on the series:
    - the purchases apportionment change from the 2013 data (technical report §1.4), which feeds into aGVA;
    - the 2023 error correction found in the revisions work.

### 2.1 Why consecutive years are correlated, and the pattern to use

The ABS sample design (technical report §3.2) has three relevant features:

- businesses with 250 or more employees are surveyed every year, so they add no sampling error;
- smaller businesses are "generally selected for two years and there is a year-to-year overlap of half the sample";
- nobody stays in for a third year.

So consecutive years share half their sampled businesses, and years two or more apart share none.

- **Adjacent years.** The sampling errors in consecutive years should be positively correlated (call it ρ₁).
  - A rough guess is ρ₁ = 0.3 to 0.45. That's half the sample shared, times how much a business's results persist from year to year.
  - ρ₁ can't go above 0.5 with this pattern.
- **Years two or more apart.** The correlation should be close to zero.
- **Not AR(1).** The old `simulate_slopes(rho = )` option used AR(1), which carries correlation to every gap between years. That's the wrong shape for the ABS.
- **What it does to changes.** Positive ρ₁ makes year-on-year changes more precise than independence assumes: at ρ₁ = 0.45, their SE is 74% of the independent one. For gaps of two or more years, independence is about right.
- **What to do about it.** We don't know ρ₁, so the pages offer two settings:
  - 0, which is what the published SEs alone imply;
  - 0.45, labelled "allow for sample overlap between consecutive years".

  We should also ask ONS (section 9).

## 3. What's weak about the growth grid

1. **A hard cut-off.** Each cell is one of three colours.
   - A pair that's 96% likely to have moved looks identical to one that's 99.99% likely.
   - A pair that's 97% likely looks the same as a coin flip: both grey.

   The grid can't say "probably up".
2. **The wrong test.** "Two 95% CIs don't overlap" is much stricter than a 95% test of the difference (Schenker and Gentleman 2001).
   - With equal SEs, non-overlap needs a gap of 3.92 SEs. That's 2.77 SEs of the difference, which makes it roughly a 99.4% test.
   - The overlap rule adds the two SEs. The SE of a difference is the square root of the sum of their squares, which is smaller.
3. **No sense of size.** The colour shows direction only, so a 3% rise and a 60% rise look the same.
4. **Series and grid are apart.** The series only appears in a hover pop-up, placed by eyeballed pixel coordinates. The square grid also shows every pair twice, as a mirror image.
5. **Correlation between years is ignored.** That's cautious for adjacent years only.
6. **Many comparisons.** There are 78 pairs per series, and the two-digit data has 906 region × sector series with SEs. A few pairs per series will pass any fixed cut-off by chance. A fluid display copes with this better than a binary one:
   - real change shows as a coherent block;
   - chance shows as isolated cells.

How the old rule compares with a proper test, for aGVA in the 12 regions, 2012 to 2024. These figures come from section 1 of [code/ABS_direct_pairwise_test.R](../../../code/ABS_direct_pairwise_test.R).

| Share of year pairs | Two-digit (906 series) | Sections (204 series) |
|---|---|---|
| Called different by the old rule (95% CIs don't overlap) | 31% | 47% |
| Called different by a 95% test of the difference, no correlation between years | 43% | 58% |
| Same test, consecutive-year correlation 0.45 | 44% | 60% |
| 80% to 97.5% sure of the direction (grey in the old grid) | 29% | 22% |
| Under 80% sure | 29% | 19% |

How the share called different depends on the gap between the years:

- **Adjacent years.** At two-digit level, 22% of year-on-year changes are called different, rising to 32% with ρ₁ = 0.45.
- **Five or more years apart.** 55% are called different, mostly because of cash growth.

## 4. Options for showing real change without a cut-off

### 4.1 First, the statistic

The statistic comes before the picture. For a region × sector series and a pair of years *i* < *j*:

- **Change.** Work on the log scale: *d* = ln *V*ⱼ − ln *V*ᵢ, shown as a % change, e^*d* − 1.
- **SE of the change.** *se* = √(σᵢ² + σⱼ² − 2ρ σᵢ σⱼ).
  - σₜ² = ln(1 + CoVₜ²) is the same log-normal setup as the existing Monte Carlo code.
  - ρ = ρ₁ for adjacent years and 0 otherwise.
  - Whether to centre on the median or the mean of the log-normal is a small detail to settle in phase 0.
- **Probability of direction.** *pd* = Φ(*d* / *se*), the chance that the later year really is higher.
  - It's 1 minus the one-sided p-value. A two-sided 95% test is *pd* above 0.975 or below 0.025 (Makowski and others 2019).
  - Reading it as "the probability it went up" assumes no prior lean either way. The page should say so.
- **Likely range.** e^(*d* ± 1.96 *se*) − 1, plus narrower 50% and 80% ranges for shading.
- **No value.** A pair gets no value, shown as a crossed-out diamond, if either year is hidden, has no SE or isn't positive.

This is all closed-form and fast. The whole test script, all 906 two-digit series included, runs in 1.7 seconds.

### 4.2 The candidates

**A. Probability of direction only.** Colour each cell by *pd* on a smooth diverging scale: orange for falls, grey at 0.5, blue for rises.

- For: one number, and it directly fixes the cut-off.
- Against: it says nothing about size. A 2% rise measured precisely looks like a 50% rise measured precisely. Big samples push everything to the ends of the scale.

**B. Size and certainty in one colour.** Hue shows direction, the depth of colour shows the size of the % change, and the colour fades to grey as certainty falls.

- Value-suppressing uncertainty palettes (VSUPs; Correll, Moritz and Heer 2018) do this in steps. The more uncertain a cell is, the fewer colours it can take, so uncertain cells can't be over-read. In their study, people gave uncertainty more weight with VSUPs than with ordinary two-way colour maps.
- There are two versions:
  - **B1, VSUP proper.** The fade follows the SE of the change (the width of the likely range).
  - **B2, fade by confidence.** The fade follows confidence in the direction, |2*pd* − 1|, which runs from 0 (coin flip) to 1 (certain).

  B2 matches the question "did it really move?" more directly, so it's my first choice. A strong colour then means a big change we're sure of. A pale tint means a small change we're sure of. Grey means we can't tell which way it went.
- For: one cell shows size and certainty, and uncertain cells fade into the background.
- Against: the two-way legend takes a moment to learn. The hues must be colour-blind safe (blue and orange are).

**C. "At least" view.** Colour each cell by the smallest change the data support. For a rise, that's the bottom of its 90% range; for a fall, the top. It's zero if the range crosses zero. A cell then reads as "grew by at least 8%".

- For: plain English, cautious, and shows size.
- Against: it still has a hard zero, and it depends on which range is chosen.

**D. Changes from a chosen year.** Pick a base year, then show every other year's % change from it as a shaded interval that fades towards its ends (density strips; Jackson 2008). This is one row of the grid, done properly.

- For: the easiest single thing to read, with no colour to decode.
- Against: it only shows one base year at a time. It suits the click-through detail better than the overview.

**E. Smoothed underlying trend.** Fit a smooth curve that knows each year's SE. For example, use `mgcv::gam` on ln *V* with weights 1/σ² and the scale fixed at 1. The SEs are then the noise, and only extra wiggle counts as real. Show where the trend is probably rising or falling as a coloured strip under the x-axis.

- For: it answers "which periods?" directly, rather than going pair by pair. It damps one-year blips and handles the many-comparisons problem by design.
- Against:
  - it's a modelling choice;
  - with 13 points, how smooth the curve should be is only weakly pinned down;
  - it will round off sharp breaks such as 2020, which was a real one-year drop.

  It's better as an overlay than as the main view.

**F. Plausible series (ensembles and hypothetical outcome plots).** Draw 20 to 50 series that are consistent with the SEs and ρ₁, either as faint lines or animated one at a time. Animated draws are called hypothetical outcome plots, or HOPs (Hullman, Resnick and Adar 2015). Real changes persist across draws, and noise jiggles. Kale and others (2019) found HOPs helped untrained viewers judge trends in ambiguous data better than error bars.

- For: intuitive, with no legend.
- Against: animation doesn't print, static ensembles get cluttered, and the draws are centred on the estimates rather than the truth.

**The series itself.** Swap the single 95% ribbon for nested 50%, 80% and 95% bands, fan-chart style. Add a line of text: overlapping bands don't mean "no change", so read changes from the triangle.

| | Shows size | Shows certainty without a cut-off | Needs a model | Works in print | Best role |
|---|---|---|---|---|---|
| A. Probability of direction | No | Yes | No | Yes | Alternative colour mode |
| B. Size and certainty (VSUP) | Yes | Yes, B2 directly | No | Yes | **Main overview** |
| C. "At least" | Yes | Partly (hard zero) | No | Yes | Possible text summary |
| D. Changes from a chosen year | Yes | Yes | No | Yes | **Click-through detail** |
| E. Smoothed trend | Of the trend | Yes | Yes | Yes | Optional overlay, phase 2 |
| F. Plausible series | Yes | Yes | No | Static only | Optional toggle on the series |
| Old 95% overlap rule | No | No | No | Yes | Comparison mode only |

### 4.3 Recommendation

- **Overview:** B2 on a hanging triangle under each region's series (section 4.4).
- **Detail:**
  - Clicking a diamond highlights its two years on the series and prints a line such as "2015 → 2023: +18% (likely range +6% to +31%); 99% likely an increase".
  - Clicking a year shows D, the changes from that year.
- **Toggles:**
  - colour mode: B2, A, or the old 95% rule (the last shows what the cut-off throws away);
  - consecutive-year correlation: 0 or 0.45;
  - level: two-digit or section;
  - measure: £m cash or share of the UK sector.
- **Optional extras:**
  - F as faint draws on the series;
  - E as a strip in phase 2, if the bake-off shows it's worth having.

### 4.4 The hanging triangle

The diamond for years *i* and *j* sits at x = (*i* + *j*)/2, in row *j* − *i*. Following the two diagonals up from any diamond leads to its two years. This is the layout of linkage-disequilibrium plots in genetics (for example Haploview; Barrett and others 2005).

```
 £m │       ╭─╮                        series: line + nested 50/80/95% bands
    │  ╭──╮╭╯ ╰╮       ╭──╮
    │──╯  ╰╯   ╰───────╯  ╰──
    └─┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──
     12 13 14 15 16 17 18 19 20 21 22 23 24
       ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆      1 year apart
          ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆      2 years apart
             ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆  ◆      3 years apart
                         ...
                         ◆                     12 years apart (2012 → 2024)
```

How to read it:

- **Rows.** The top rows are short-run changes and the bottom rows are long-run ones.
- **Patterns.** A real step change, such as 2020 in land transport, shows as a V of coloured diamonds opening downwards from the step. Noise shows as scattered single diamonds.
- **Gaps.** A hidden year shows as a V of crossed-out diamonds.
- **Nothing lost.** Every pair from the old grid is there, once.
- **Size.**
  - At 50 px per year, the triangle is about 650 × 300 px.
  - In a 12-region overview with ~280 px panels, it's about 22 px per year and 130 px tall.
- **Comparing regions.** Each panel's y-axis can be free, because the triangle shows % changes, which compare fairly across regions of very different size.

### 4.5 Growth page layout

```
[Sector: search ▾]  [Level: two-digit | section]  [Measure: £m cash | share of UK sector]
[Colour: size + certainty | certainty only | old 95% rule]  [Consecutive-year correlation: 0 | 0.45]
[Legend: two-way wedge, direction × size, fading to grey as certainty falls]

┌ East ──────────────┐ ┌ East Midlands ─────┐ ┌ London ────────────┐
│ series + bands     │ │ series + bands     │ │ series + bands     │
│ ◆◆◆◆◆◆◆◆◆◆◆◆       │ │ ◆◆◆◆◆◆◆◆◆◆◆◆       │ │ ◆◆◆◆◆◆◆◆◆◆◆◆       │
│  ◆◆◆◆◆◆◆◆◆◆◆       │ │  ◆◆◆◆◆◆◆◆◆◆◆       │ │  ◆◆◆◆◆◆◆◆◆◆◆       │
│     ...            │ │     ...            │ │     ...            │
└────────────────────┘ └────────────────────┘ └────────────────────┘
   ... all 12 regions, 3 per row (one per row on a phone)

Click a panel → one large region view: click a diamond for the pair, click a year for changes from it
[Selected: "2015 → 2023: +18% (likely +6% to +31%); 99% likely an increase"]   [Link to this view]
```

### 4.6 Cash and relative growth

Cash growth answers "did this region's sector grow?", but in cash terms, almost everything grew. The second measure is the region's **share of the UK sector**: region ÷ UK, same sector, same year.

- **Prices cancel.** Price changes common to the whole sector mostly cancel, so a change in share reads as "grew faster or slower than the sector nationally".
- **Its SE.** Use the published UK row as the denominator, with its own SE, and assume the region's errors are independent of the other regions'. Then var(ln share) ≈ CoV²_region + CoV²_UK − 2·SE²_region / (*V*_region × *V*_UK).

  This works even when another region's cell is hidden, because the UK row still includes it.
- **The link to LQs.** This share is the top half of an LQ. An LQ is this share divided by the region's share of the UK total.

## 5. Applying the same idea to LQs and growth slopes

### 5.1 Fix the statistics first

- **Compare within each draw.** The triangle plots tested LQ differences with z = (LQ_a − LQ_b) / √(sd_a² + sd_b²), which treats the two LQs as independent. They aren't: both use the same UK sector total and the same UK total.
  - The Monte Carlo draws already hold the joint distribution. So make each comparison inside each draw and count. For example, P(LQ_a > LQ_b) is the share of draws where it's true.
  - The same goes for P(LQ > 1), LQ change between years, and ranks.
- **Draw the years together.** Change in an LQ between years needs the years drawn jointly, with the ρ₁ pattern. One simple way:
  - set each year's error to *e*ₜ = *a*·*z*ₜ + *b*·*z*ₜ₋₁, where the *z*s are independent standard normals;
  - this gives ρ₁ = *ab*/(*a*² + *b*²) and zero beyond one year.

  The old code drew each year on its own. That's right for gaps of two or more years and cautious for adjacent ones.
- **Rank by expected counts.** "Count of significant differences" is a count with a cut-off. The version without one is the expected count: the sum over comparators of P(focal > other). It keeps the same ranking idea. (Gelman and Stern 2006 explain why counting "significant" results misleads: the difference between significant and not significant is not itself significant.)
- **Growth slopes.** The old combined SE added the OLS SE and the Monte Carlo SD in quadrature. That probably double counts, because the OLS residuals already include the sampling noise.
  - The principled version is a random-effects meta-regression: ln *V*ₜ = *a* + *b*·*t* + *u*ₜ + *e*ₜ. The variance of *e*ₜ is known from the ABS SEs, and the variance of *u*ₜ is estimated.
  - `metafor::rma.mv` takes a full known covariance matrix, so ρ₁ can go in too.
  - Each region then has a slope and an SE. Comparisons between regions can treat them as independent (section 2).

### 5.2 Replacing the LQ error-bar page

For one sector, the page has three parts:

1. **LQ by region.**
   - Show each region's LQ as a shaded interval, or as a quantile dotplot. A quantile dotplot has 20 dots, each an equally likely value (Kay and others 2016; Fernandes and others 2018).
   - Draw the LQ = 1 line, and label each region with P(LQ > 1), for example "97%".
   - Sort by LQ.
2. **Rank probabilities.** A 12 regions × 12 ranks grid, with each cell shaded by the probability that the region holds that rank. This shows what claims like "we're the third most specialised region" are worth (Goldstein and Spiegelhalter 1996; Marshall and Spiegelhalter 1998).
3. **Change over time.** Click a region to see its LQ over time, with the same hanging triangle as the growth page. That replaces the 2017 vs 2023 view. The code comments had already flagged that view as possibly misleading, because its intervals were built to compare regions within a year, not years.

### 5.3 Replacing the triangle page

For one focal region and one year:

```
[Region: search ▾]  [Year: 2012 ──●── 2024]  [Measure: LQ | growth slope]  [Sort: LQ | expected count | change]

                      LQ (likely range)  P(LQ>1)  Change since [2015 ▾]  East  E Mids  London  ...  W Mids
Mfr fabricated metals  1.9 ▕▒▓█▓▒▏          99%      ◆                     ■     ■       ■            ■
Mfr furniture          3.6 ▕ ▒▓█▓▒ ▏        99%      ◆                     ■     ■       ■            ■
...
(cell colour = the same two-way scale: which way the focal region differs, by how much, how sure)
```

- **Cells.** Rows are sectors and columns are the 11 other regions. Each cell has one colour on the same scale as the growth page: hue for which way the focal LQ differs, depth for the size (log LQ ratio), and fade for confidence of direction.
- **Extra columns on the left:**
  - the focal region's LQ with its range;
  - P(LQ > 1);
  - LQ change since a chosen base year, in the same colour scale.
- **Rows.** Show every sector, scrolling, with an optional filter for the top and bottom 15.
- **Year.** A slider replaces the two triangles per cell. The base-year column carries the change over time.
- **Growth mode.** The same grid, using meta-regression slopes and P(focal slope > other).

### 5.4 One picture throughout

All three pages then share one colour scale with one meaning: which way, how much, how sure. Anything over time uses one detail view: series plus hanging triangle. Learn it once and it reads the same everywhere.

## 6. Build

### 6.1 Where things live

```
code/ABS_viewer_functions.R    pairwise stats, joint draws, slopes, LQ inputs
code/ABS_viewer_dataprep.R     reads data/abs_itl1_long.csv, writes the data below
code/ABS_viewer_lq_check.R     LQ page's browser numbers against R (with ABS_viewer_lq_check.js)
docs/chunks/uncertainty_from_the_ABS/
  ABS_viewers_plan.md          this file
  viewer_options.qmd           phase 0 bake-off (static), rendered to HTML
  viewers/
    shared/viewer.css          colour roles (light and dark), controls, tooltip
    shared/lq_sim.js           LQ Monte Carlo draws in the browser
    data/lq_inputs_aGVA.js     values, SEs, flags, 'other' and 'hidden' units (built)
    lq/index.html, lq.js       LQ page (built, first draft)
    data/series/<variable>/<sector>.json   values, SEs, flags and year-pair stats, 12 regions + UK (planned)
    data/focal/<variable>/<region>.json    sector × comparator stats for every year (planned)
    growth/index.html          (planned)
    lq-focal/index.html        (planned)
```

- **The old pages** and `docs/miscimages` stay untouched.
- **The site index.** `scripts/generate-index.sh` only lists `docs/chunks/*/index.html` and `docs/*viewer*/index.html`. So the new pages need links from this chunk's own page, or a small change to the script.

### 6.2 R does the statistics, the browser draws

- **One source of truth.** The write-up's static figures and the pages use the same numbers, and the checks run in R.
- **Precomputed choices.** The few values offered (ρ₁ of 0 or 0.45, two-digit or section, cash or share) are all precomputed, so the browser only looks them up.
- **The alternative.** We could compute everything live in JavaScript; the closed-form formulas would cover growth, shares and LQs. That would allow a smooth ρ₁ slider, but it splits the statistics across two languages. I don't recommend it for now.
- **The exception: the LQ page draws in the browser (25 Nov 2026).**
  - **Why.** The page has start and end year sliders, 3-year averages, two SIC levels, two views and two ρ₁ values. Precomputing every combination would be about 35 MB. The inputs are 211 KB, and 1,000 joint draws take 0.1 to 0.3 seconds in the browser.
  - **How R stays the source of truth.** R builds the inputs, including the 'other' and 'hidden' units below. `lq_window_draws()` in R does the same calculation. `code/ABS_viewer_lq_check.R` runs the page's JavaScript in node and compares:
    - central LQs match exactly;
    - P(LQ > 1) and P(rose) agree within Monte Carlo error for 99.3 to 100% of cells (99.7% expected);
    - 95% ranges agree to about 1.5%.
  - **Denominators fixed on the way.** `lq_draws()` summed the visible regions, so a hidden region shrank the UK sector total. The new inputs use the published totals, with hidden cells drawn as a remainder. In 2023 this moves the median division LQ by −6% in sectors with a hidden region, and 59% of those LQs by more than 5%. Sectors with nothing hidden are unchanged.
- **Size.** This is a rough estimate, not yet measured: about 100 to 150 KB per sector file, and 10 to 15 MB in total for aGVA. Each page view loads one sector. That compares with 178 MB of PNGs now.
- **Libraries.**
  - D3, pinned to an exact version, for the triangle and grids.
  - Tom Select 2.4.6 for the search box, as on the old pages.
  - Plain JavaScript with no build step.
- **Local testing.** Browsers block `fetch` on `file://`, which is why the old page loaded `panel_coords.js` as a script. The LQ page does the same (`lq_inputs_aGVA.js` sets a global), so it opens straight from disk. Pages that fetch JSON need a small server, such as Quarto preview or `python3 -m http.server`.
- **Permalinks.** Use URL parameters, as before. Use SIC codes rather than the old "safe names", for example `?sector=25&level=division&region=TLE`.
- **Colours.** Blue for rises and higher, orange for falls and lower, with neutral grey for "can't tell". These are the Okabe-Ito blue (`#0072B2`) and orange (`#E69F00`) from the `uncertainty_in_regionalGVA` triangle plots (changed from blue and red on 25 Nov 2026, for colour-blind readers).
  - **How the arms are built.** Both share the dataviz blue ramp's lightness steps. The orange shifts slightly towards red-orange as it darkens, so it doesn't turn brown. The values are fixed in `ABS_viewer_functions.R`.
  - **Checks.** Every matched pair, including the pale tints the fading scales produce, passes the dataviz colour-blindness check (protan ΔE 15 to 24).
  - **Direction.** The old triangle pages used orange for higher; these use blue for higher, to match the growth pages.
- **Phones.** Panels stack one per row.

### 6.3 Static versions for the write-up

- Build the diamonds with `geom_polygon`; the old triangle code already builds polygons this way.
- Shade the intervals with ggdist, and stack series over triangle with patchwork.
- For the two-way colour scale, either build it by hand (blend towards grey by confidence) or use a VSUP scale:
  - `multiscales`: experimental and GitHub-only;
  - `ggincerta`: on CRAN, but check it before relying on it.

## 7. Phases and checks

**Phase 0: bake-off (static, in R).** Draw candidates A, B1, B2 and C on the hanging triangle, with the old rule alongside for reference, plus E and F on the series. Use test cases the original chunk wrote about, now in ABS cash terms:

- fabricated metals (25) in Yorkshire and the Humber and in the East Midlands;
- land transport (49) in London, for the 2020 break;
- computer programming (62) in the West Midlands;
- food and beverage services (56), as a noisy case.

The output is `viewer_options.qmd`. Dan picks the display, and the colour scale gets settled here.

**Phase 0 done, 25 Nov 2026:** [viewer_options.qmd](viewer_options.qmd), rendered to `viewer_options.html`. The functions are in [code/ABS_viewer_functions.R](../../../code/ABS_viewer_functions.R), ready for phase 1. It renders in about 2 minutes. What it found:

- **The hanging triangle works.** Real changes show as shapes and noise as speckle.
- **B2 carries the most of the colourings.** A saturates on long spans. B1 is washed out at typical two-digit CoVs.
- **E fails on one-year shocks.** It misses London's 2020 land transport drop even with a very flexible smooth, so I'd drop it.
- **Default ρ₁ = 0 is the safer choice.** In simulation, assuming 0.45 when the truth is 0 gives 15% false alarms on next-door pairs. Assuming 0 when the truth is 0.45 just makes those pairs cautious.
- **LQs.** Comparing within joint draws gives the same 95% call as the old z-test for 97% of region pairs.
- **Slopes.** The old combined slope SE is about 25% larger than the meta-regression's.

**Phase 1: data export.** Write `ABS_viewer_functions.R` and `ABS_viewer_dataprep.R` and the JSON files. This includes the joint LQ draws with the ρ₁ pattern and the meta-regression slopes.

**Phase 2: growth page.**

**Phase 3: LQ sector page.**

**LQ page, first draft, 25 Nov 2026:** [viewers/lq/index.html](viewers/lq/index.html). It merges the sector page with a simpler version of the focal page:

- **Display and views.**
  - Quantile dots by default ("each dot is 1 of 20 equally likely outcomes"), with error bars as a toggle: ±1 SE thick, 95% thin.
  - Sections or divisions.
  - One industry across all regions, or one region across all industries.
- **Years.**
  - Start and end year sliders, with change shown as its own quantile dots plus P(rose).
  - One year or 3-year averages.
  - A note that the latest year is provisional, with the sizes of past revisions.
- **Handling difficult cells.**
  - The axis is robust to very uncertain rows. Dots beyond it are counted at the edge.
  - Cells are left out where negative values push the UK total near zero ("can't be estimated").
- **Testing.** Smoke-tested in headless Chrome: 610 views across both levels, every industry and region, and five year settings. No errors, and no NaN in the chart or table.
- **Not yet built:** rank probabilities, the hanging triangle on click, and the comparator grid of section 5.3.

**Phase 4: focal region page.**

**Phase 5: write-up.** Static figures in the chunk, links from the chunk page, and the index.

**Checks:**

- **Pairwise numbers.** The shares in section 3 are reproduced from the JSON.
- **Calibration by simulation.**
  - Simulate series with a known truth (flat, one step, steady growth) and ABS-like SEs and ρ₁.
  - When nothing changes, about 5% of pairs should pass the two-sided 95% line, against about 0.6% under the old rule.
  - Single strong diamonds should appear about as often as chance predicts.
  - When there is a step, the V should be clear.
- **LQs.**
  - Compare within-draw probabilities with the old z-test.
  - Compare the closed-form and Monte Carlo SEs for a few sectors.
  - Check how many draws are enough: probabilities near 0.5 need more draws than ranges do.
- **Old against new.** Run the test cases both ways and list where the conclusions change.
- **Smoke tests.** Every page loads every sector without errors. There's no NaN in the JSON. Hidden cells appear as crossed out.

**Time:**

- **Machine time.** The pairwise statistics for every series take under 2 seconds (measured). LQ draws haven't been measured. The old `simulate_LQ_with_CIs` loops over draws and years in dplyr; a matrix version should be much faster. Measure both in phase 1.
- **My session time, roughly:**
  - phase 0: about an hour;
  - phases 1 to 4: a few hours in total, mostly building pages and checking them in a browser;
  - phase 5: short.
- **What Dan checks:**
  - pick the display from phase 0;
  - check that the colour scale reads as intended;
  - spot-check the test cases against what he knows of those sectors;
  - choose the ρ₁ default and how the pages are linked;
  - try the pages on a phone.

## 8. Decisions for Dan

1. **Which display.** My recommendation is B2 on the hanging triangle, with D on click and F as an optional toggle. Add E only if the bake-off shows it's worth having.
2. **Default consecutive-year correlation.**
   - 0 is what the published SEs alone imply, and it's cautious for adjacent years.
   - About 0.45 is what the sample design suggests.

   I'd default to 0, keep the switch visible, and ask ONS.
3. **Default growth measure.** I'd default to cash, which is what the survey measures, with share of the UK sector one click away.
4. **Sector level.** Carry both levels. Which is the default ties to open question 2 in the data plan.
5. **Variables beyond aGVA,** and when.
6. **Linking the pages.** Either link from the chunk page or extend `generate-index.sh`.
7. **Keep an "old 95% rule" colour mode?** I'd keep it, because it shows what the cut-off hides.

## 9. Questions for ONS

These would add to the ABAPS list in section 7 of the guide.

11. Can ONS supply SEs of year-on-year change, or the correlation between consecutive years' estimates, for regional aGVA? The two-year rotation implies a positive correlation.
12. Has the two-year, half-overlap rotation applied throughout 2012 to 2024?

## Sources

- ONS, [Annual Business Survey technical report: January 2024](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/methodologies/annualbusinesssurveytechnicalreportjanuary2024): §3.2 (sample rotation) and §1.4 (purchases apportionment change).
- Schenker, N. and Gentleman, J. F. (2001). On judging the significance of differences by examining the overlap between confidence intervals. *The American Statistician* 55(3), 182–186.
- Correll, M., Moritz, D. and Heer, J. (2018). [Value-suppressing uncertainty palettes](https://dig.cmu.edu/publications/2018-vsup.html). CHI 2018. D3 module: [uwdata/vsup](https://github.com/uwdata/vsup).
- Hullman, J., Resnick, P. and Adar, E. (2015). Hypothetical outcome plots outperform error bars and violin plots for inferences about reliability of variable ordering. *PLOS ONE* 10(11).
- Kale, A., Nguyen, F., Kay, M. and Hullman, J. (2019). [Hypothetical outcome plots help untrained observers judge trends in ambiguous data](https://idl.uw.edu/papers/hops-trends). *IEEE TVCG* 25(1). doi:10.1109/TVCG.2018.2864909.
- Kay, M., Kola, T., Hullman, J. and Munson, S. (2016). When (ish) is my bus? User-centered visualizations of uncertainty in everyday, mobile predictive systems. CHI 2016.
- Fernandes, M., Walls, L., Munson, S., Hullman, J. and Kay, M. (2018). Uncertainty displays using quantile dotplots or CDFs improve transit decision-making. CHI 2018.
- Jackson, C. H. (2008). Displaying uncertainty with shading. *The American Statistician* 62(4), 340–347. doi:10.1198/000313008X370843.
- Makowski, D., Ben-Shachar, M. S., Chen, S. H. A. and Lüdecke, D. (2019). [Indices of effect existence and significance in the Bayesian framework](https://pmc.ncbi.nlm.nih.gov/articles/PMC6914840). *Frontiers in Psychology* 10, 2767.
- Gelman, A. and Stern, H. (2006). The difference between "significant" and "not significant" is not itself statistically significant. *The American Statistician* 60(4), 328–331.
- Goldstein, H. and Spiegelhalter, D. J. (1996). League tables and their limitations. *JRSS A* 159(3), 385–443.
- Marshall, E. C. and Spiegelhalter, D. J. (1998). Reliability of league tables of in vitro fertilisation clinics. *BMJ* 316, 1701–1704.
- Barrett, J. C., Fry, B., Maller, J. and Daly, M. J. (2005). Haploview: analysis and visualization of LD and haplotype maps. *Bioinformatics* 21(2), 263–265.
- R packages: [multiscales](https://github.com/clauswilke/multiscales) (experimental), ggincerta, ggdist, mgcv, metafor.
- Own checks: [code/ABS_direct_pairwise_test.R](../../../code/ABS_direct_pairwise_test.R). Section 1 covers the old rule against a proper test; section 2 covers the within-England correlation per pair. It runs on `data/abs_itl1_long.csv`.
