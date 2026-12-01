# Plan: the step system in this repo, tested on ABS location quotients

*Drafted by Claude Code (Claude Fable 5.2) on 27 November 2026, at Dan's request. **Status: Dan answered the eight questions the same day (section 9), and stages 0 and 1 are built (section 10). The ABS chunk has entries for its first three steps and no scripts. None of the new tests in section 5 has been run.***

*The plan below is as first written, except where a line starts "**Decided**" or "**Done**". Section 9 has Dan's answers, and section 10 says what's built.*

## In short

- **Four jobs.** (1) Bring the step system over from whole_economy_thinking in a form any chunk can use. (2) Test it by rebuilding the ABS location quotient (LQ) uncertainty work as steps, in `uncertainty_from_the_ABS_steps`. (3) Tidy the folders towards that repo's lean layout. (4) Build the site locally.
- **The helper comes over as it is.** It's about 1,060 lines of R in `code/shared/`, and it already knows nothing about tradeable jobs. I'd copy it, change nothing, and build three small ABS steps with it before touching it (section 1).
- **The ABS case will then ask for about eight changes** (section 2). The biggest: a claim that turns out false should be recorded as a result, not as a broken step. The helper can't tell those apart yet.
- **For how ideas build on each other, I'd add two fields to a step's entry and stop there** (sections 3 and 4). `rival` says what else could explain the result and what it would predict. `needs` says which earlier claims must have held. Boxes of their own for conclusions are a later option that reuses the same picture.
- **The test case comes out as about 30 steps in six bands** (section 5): sources, structure, how ONS makes the data, decisions, the LQs, and how valid the ranges are. Most rebuild results the first chunk already has. Ten are new tests whose result nobody has seen.
- **The first build is three steps.** Fetch the workbooks, read the values sheet by sheet, read them again from the "All Regions" sheet, and test that the two agree.
- **Folders** (section 6). The top level already matches whole_economy_thinking. The differences are one level down. The new chunk uses the lean layout from its first file, old chunks stay where they are, and seven small clean-ups are safe now.
- **Local build** (section 7). The report pages are already built on your machine. Only the landing page list is built on GitHub, and that Action has pushed a commit back once, in March. One script and a check-only Action remove the pull.
- **Eight questions for you** are in section 9.

## 1. What comes over, and how

### What the system is

The rules are in [checkable_code_pathway_plan.md](https://github.com/DanOlner/whole-economy-thinking/blob/master/llm_output/checkable_code_pathway_plan.md) (`~/Code/claude/whole_economy_thinking/llm_output/`), and the reading behind them is in [robust_check_pipelines_landscape.md](robust_check_pipelines_landscape.md). In brief:

- A chunk's code is a chain of small steps. Each has one script, one job, and an entry in `code/<chunk>/steps.yml`.
- A step declares every file it reads and writes. Nothing passes between steps in memory.
- A check records a pass or a fail. A failed check stops the steps that read from it.
- An analysis step's claim, what's expected and what would show it's wrong are committed before its script.
- Who wrote a step and who has checked it are separate facts. A person's check is tied to one version of the step.
- A page shows every step, what it depends on, its checks and where it stands.

### The files

All in `code/shared/` there. I ran its tests today: 44 of 44 pass, in 5 seconds.

| File | Lines | What | Needs changing to move? |
|:---|---:|:---|:---|
| `step.R` | 457 | The helper every step calls | No. Paths come from the chunk's name |
| `build_steps_page.R` | 250 | Builds the page from `steps.yml` and the records | No. Repo links come from `steps.yml` |
| `graph.R` | 169 | Draws the dependency picture as SVG | No |
| `test_step.R` | 170 | The helper's tests, run in a temporary folder | No |
| `check_commits.R` | 11 | Has every stage been committed? | Only the example chunk name in its usage message |
| `README.md` | 123 | How to write a step | Example names |

The layout it expects is the one this repo's chunks already use: `code/<chunk>/`, `docs/chunks/<chunk>/` and the gitignored `local/<chunk>/`. Its packages (`yaml`, `jsonlite`, `readr`, `ggplot2`) are installed here.

### Two copies

Copying makes a second copy, and the two will drift.

- **Now:** copy it, and write the commit it came from (`cbe0636`) at the top of `code/shared/README.md`. Keep a short list there of every change made here, so each can be taken back to whole_economy_thinking.
- **A copy in each repo is right for reproducibility.** A released chunk should contain the helper that built it, and Zenodo archives the repo as it stands.
- **After band 1 of the test case,** decide where the master copy lives. My lean is a small repo of its own that each research repo pulls a copy from. I wouldn't decide before the helper has been through a second, different chunk. That's what this test is.
- **Decided, 27 November:** this repo's copy is the prototype now. Changes are made here first and listed in `code/shared/README.md`, to be taken back to whole_economy_thinking.

### What makes it reusable

- **The helper knows nothing about any chunk.** Anything specific to a chunk lives in its `steps.yml` and its own code.
- **Every extra is optional:** routes, bands, the commit gates, and the new fields in sections 2 and 4.
- **A scaffold script, `code/shared/new_chunk.R <name>`.** It writes the starting files for a step chunk: `steps.yml`, `00_run_all.R`, a README, `index.qmd`, `steps.qmd`, a plan file and a `chunks.yml` entry. The ABS chunk would be made with it, which tests it. It replaces `docs/chunks/chunk_template/`, which is still the February template.

### Order

1. Copy `code/shared/` unchanged and run its tests here.
2. Scaffold the ABS chunk.
3. Build the first three steps (section 5.4) with the helper as it is.
4. Look at the page together. Then make the helper changes in section 2, one at a time, each when a step needs it.

## 2. What the ABS case asks for that tradeable jobs didn't

Tradeable jobs was models and equations. This is published data, documents about how it's made, and a string of judgement calls. That's why it's a good second test.

| What the ABS case needs | What the helper does now | Change | First step that needs it |
|:---|:---|:---|:---|
| A claim can turn out false without the step being broken | Every check must pass, or the step fails and blocks the next | Keep checks for soundness; record the claim's verdict separately (2.1) | 01b |
| Downloads from a URL that can serve a different file later | `step_input()` records a local file's md5 | `step_download()` (2.2) | 00a |
| No file read inside a function | Can't see it. The other plan left this open "for a real case" | Functions take paths and data. They never fetch or write (2.3) | 00a, 01a |
| Columns keep their types between steps | CSV forgets them. The reader passes types by hand | Types and key recorded on write, applied on read (2.3) | 01a to 01e |
| Choices run every way | A step can do it by hand. The card only lists the choice | `step_choices()` and fixed yardsticks (2.4) | 03a |
| Claims whose evidence is a document | A `reference/` table, by convention | A `reading` kind of step that checks each quote (2.5) | 02a |
| Tests of the chunk's functions | None | Tests are a step (2.6) | 01d |
| Code that isn't R (the LQ page's JavaScript) | `step_code()` sources R files only | `step_uses()` records any code file's md5 | 04d |
| A result too big to commit often (the 17 MB long table) | CSV to `outputs/`, anything else to `local/` | Decide at 01e: split by variable, or keep it in `local/` with a committed summary | 01e |

### 2.1 A false claim is a result

- **Now.** A step's `wrong_if` is written as checks. If the claim turns out false, a check fails, the step shows as failing, and nothing downstream runs. In tradeable jobs that never came up, because both claims held.
- **Here the question is open:** "is it possible, how valid, what issues?" Some claims should fail. "English regions' sampling errors are independent" is false, and that's a finding.
- **The change:**
  - `step_check()` stays for soundness: the inputs are as expected, the sums hold, the output is well formed. A failure means the step is broken, and the gate shuts.
  - A new `step_verdict()` is called once in an analysis step. The script works it out from the limits in the entry. It's recorded as **holds**, **fails** or **unclear**, and it never blocks.
  - `expect` already says what counts as holding, and `wrong_if` what counts as failing. Anything between is unclear. So the three fields stay as they are.
  - The page shows two separate things for a step: where its checking stands, as now, and which way its claim went.
- **`needs`.** A step's entry can list earlier claims that must have held. If one didn't, the step stops and says which. Section 3 says why this matters.

### 2.2 Downloads

- **It's Excel only.** The ABS comes as workbooks from ons.gov.uk. I checked both APIs today. The ONS API lists 339 datasets and none is the ABS. Nomis has BRES, UK Business Counts and the old Annual Business Inquiry, but not the ABS.
- **Seven workbooks, 14 MB,** all cached in `local/abs_raw/`: regional values for the 2022, 2023 (original and corrected) and 2024 editions, regional quality measures for 2024, and the national values and quality measures.
- **Two things can go wrong.** The current edition's values file is only at `current/`, so that URL will serve the 2025 edition after next year's release. And ONS rate-limits: a blocked download comes back as a small text file.
- **`step_download(url, name)`** fetches a file once into `local/<chunk>/raw/`, checks it's the kind of file expected, and records the URL, the date, the md5 and the size. If the file later differs from the committed record, a check fails and names it. That's how we'd learn ONS had changed something.
- **Only the fetch step touches the network.** Every other step can be rerun offline.
- **Decided, 27 November: commit the workbooks,** and have the helper say whether a file can be committed. `step_download()` now does both. A file is kept in `data/<chunk>/` if its licence lets a copy be passed on and it is within GitHub's limit of 100 MiB for one file. Otherwise it goes to `local/<chunk>/raw/`, and the step says why. `Rscript code/shared/can_commit.R <licence> <file>` answers the same question for any file. The expected md5 is given by the step, so a changed file fails a check until someone accepts it.

### 2.3 The interface between steps

This is the "inputs, outputs and functions fully validated" core. It's worth having whatever we decide about arguments.

- **Outputs.** `step_write(x, name, key = ...)` stops if the key isn't unique or has gaps, and records each column's name and type.
- **Inputs.** `step_read()` applies the recorded types, so a code such as `01` can't come back as the number 1.
- **Rows.** A check that rows in equal rows out plus rows dropped, with each drop named. It's the Wales plan's funnel, for any step.
- **Functions.** They take paths and data and return data. They don't download, write or use globals, so a step's script does all the reading and writing through `step_` calls. The first chunk's `ABS_direct_functions.R` is nearly there: its readers take a path, and only `get_abs_file()` downloads.

### 2.4 Choices run every way

- **Yardsticks fixed in advance.** For any decision that changes LQs:
  - the median change in the central LQ;
  - the share of LQs that move by more than 5%;
  - the median ratio of the 95% range's width;
  - the share of cells whose range changes from spanning 1 to not, or back.
- **A step runs its default and each alternative,** and writes one table of alternatives against yardsticks for its card.
- **`step_choices()` checks that every alternative named in the entry is in that table,** so an alternative can't be only words.
- Fixing the yardsticks first stops the measure being chosen to suit the result.

### 2.5 Claims that rest on a document

Much of what we know about how the ABS is made comes from ONS's technical report, not from data. Section 7 of [ABS_guide.md](../docs/chunks/uncertainty_from_the_ABS/ABS_guide.md) lists three statements in the first chunk's planner that had to be corrected against that report, and one in another note that still stands uncorrected. Claude wrote all four.

- **A `reading` step.** Its input is a table typed by hand: the statement in plain words, the source, the section, the exact quote, the link, the date read, and who typed it.
- **Its check is mechanical.** It fetches each source once, turns it into text, and tests that each quote is there word for word. That catches a quote that was made up or has drifted, and a page ONS has edited since.
- **What it can't check** is whether the statement is a fair reading of the quote. That's a person's check, recorded as `assured_by`.
- **Each statement names its trace in the data,** if it has one: the step that tests something the statement implies. "English regions aren't sampling strata" implies England's SE is below its regions' combined, and 02c tests that. Where there's no trace in open data, the table says so. The apportionment model is the main case.

### 2.6 Tests of functions are a step

- A prep step runs each function on a small typed-in case with a known answer, as checks.
- When a function file changes, that step goes stale and the page shows it. There's no second test system to keep.
- Examples: the label harmoniser on every label in both files, the division-to-section mapping against ONS's published SIC 2007 structure, and the LQ function on a two-region, two-industry economy worked by hand.

## 3. What this is like, and where it isn't a programming problem

### What it's like

| It's like | What we take | What we leave |
|:---|:---|:---|
| `targets`, Make, Snakemake | A graph of steps. A step is out of date when a hash changes | Skipping up-to-date steps and tracking single functions. Worth it only if rebuilds get slow. `targets` has no claims, verdicts or person's checks, so the helper would still sit on top. It isn't installed here |
| Functional programming | A step is a function from declared files to declared files: the same inputs and code give the same outputs. Functions have no side effects. One step writes each file, raw files are never edited, and a rerun changes nothing | Purity inside a step's script. It can be plain top-to-bottom code |
| Loose coupling | Steps know each other only through named outputs and their keys. One job a step | Nothing |
| Design by contract | Checks before (the inputs are as expected), after (the output is well formed) and throughout (sums that must hold) | A contract language. A check should read as one line of R |
| Data validation tools (pointblank, validate, Great Expectations) | Key, types and row counts recorded with every output | The tools themselves, for now |
| Unit tests | Functions tested on small cases with known answers | A separate test runner |
| Preregistration | The claim committed before the script | Nothing |
| Multiverse analysis, the "m-value" | Choices run every way against fixed yardsticks | Sampling hundreds of specifications |
| Provenance records (W3C PROV, RO-Crate) | The record: what was read, what ran, what was written, who checked | The standard formats. A record could be exported to one later |
| Lean blueprints | Status on a dependency picture, and "holds, along with everything it rests on" | Formal proof |
| Assurance cases, from safety engineering | A conclusion rests on named claims, and each claim on evidence | The notation and its tools |
| The Aqua Book's roles | Who produced and who assured, kept apart | Nothing |
| Double-entry bookkeeping | Reaching a number by two routes: 01b, 01f, 04c and 05c | Nothing |

### Where it isn't a programming problem

A pipeline picture says which file feeds which script. An argument says which claim rests on which. They overlap, but they aren't the same:

- **A step can rely on a claim without reading a file from it.** The LQ draws treat industries as independent because 02b held. They read nothing 02b wrote.
- **A step can read a file without relying on its claim.** That's plumbing.
- **Some claims have no code.** "The published SE doesn't cover apportionment" rests on a quote.
- **A conclusion rests on several claims and on no single script.**

Three ways to handle it:

| Option | What | Cost |
|:---|:---|:---|
| A. Validation only | Inputs, outputs and functions validated (2.3). Claims stay as three text fields | None beyond section 2 |
| B. Two fields on the step's own box | `rival` and `needs` (section 4). `needs` links are drawn on the same picture in a second line style, and the gate enforces them | Small: two fields, one more thing `step_start()` reads, one line style |
| C. Boxes of their own | B, plus entries with no script: `kind: conclusion`. Each has a statement and a `needs` list. Its status is worked out: it holds only if everything it needs holds, and it counts as checked only when all of those are | A new kind for the page builder, and a rule for the status |

**I'd do B now, and C when band 2 is finished.** That's the first point where several claims add up to something. I wouldn't build a separate argument map: it would be a second system to keep in step with the first.

**The test for "too messy":** if writing a step's `needs` and `rival` takes longer than writing its checks, drop them for that step. Both are optional.

## 4. Sharpening a claim

There are many systems for this. They mostly agree on a few moves, so I'd keep the three fields that are built and add the moves that cost one line each.

| System | The move worth taking |
|:---|:---|
| Popper's falsification; Mayo's severe testing | Say what would show the claim is wrong. Then ask: if it were wrong, would this test probably have shown it? |
| Platt's strong inference; Chamberlin's multiple working hypotheses | Name the rival explanation, and pick a test where the two predict different results |
| Equivalence testing | For a claim that two things match, set the tolerance from what would matter downstream, not from what will pass |
| Toulmin's model of an argument | A claim has grounds, something that licenses the step from grounds to claim, and conditions where it wouldn't hold. Here those are the checks, `needs`, and `wrong_if` with `rival` |
| Heuer's analysis of competing hypotheses | Evidence that fits every hypothesis is worth nothing. Look for what tells them apart |
| Preregistration | Fix the decision rule before seeing the result |

I'd leave out formal logic, numeric probabilities on arguments, and full matrices of evidence against hypotheses. Each needs upkeep that would crowd out the checking.

### Seven rules

1. **One claim, with a number in it.** "The two sheets agree" becomes "no cell differs".
2. **Name the rival** and what it would predict.
3. **Ask whether the test could fail.** In tradeable jobs' step 01a, three of six equations came out exactly right by construction and tested little. Catching that before the run is the point of this rule.
4. **Three outcomes, set in advance:** holds, fails, unclear. Keep the unclear zone narrow.
5. **Truth from outside the code,** in this order of strength:
   - a published figure, or a sum that must hold;
   - a second route to the same number;
   - a simulation where the truth is known;
   - a quoted document;
   - the first chunk's file, which only shows the plumbing is the same.
6. **Say what we'd do either way.** If both outcomes lead to the same next step, the test isn't worth a step.
7. **Say what was already known.** This chunk rebuilds existing work, so most results are known and their limits can't be set blind. The entry says so, in a `known_before` field.

So a step's entry gains three optional fields: `rival`, `needs` and `known_before`.

### How Claude helps

- **Drafting.** You give the question in your words, and Claude drafts the entry.
- **A gadfly pass before you commit.** A fresh session that hasn't seen the drafting argues against the claim with a fixed prompt, kept in the repo as `code/shared/claim_review.md`: this test can't fail, the rival predicts the same, the limit was picked to pass. Its objections go in the chunk's log with what changed. This is point 13 of the landscape note.
- **Not Claude's to set:** how big a difference matters. That's the judgement the limits encode.

### A worked example: your apportionment point

The loose version: splitting multi-site firms' returns by employment breaks independence between regions. Sharpened, as a first draft for you to change:

```yaml
- id: 02d_multi_region_firms
  kind: analysis
  question: >-
    One return from a business with sites in several regions feeds every one of those regions'
    figures. Does that show up as regions' sampling errors moving together?
  claim: >-
    Divisions with more multi-site business have a higher ratio of England's SE to its nine
    regions' SEs combined. (1 means independent, above 1 means they move together.)
  expect: >-
    Across divisions, the rank correlation between that ratio (its median over 2012 to 2024) and
    local units per enterprise is 0.3 or more.
  wrong_if: The rank correlation is 0.1 or less. Between 0.1 and 0.3 is unclear.
  rival: >-
    The ratio varies because small divisions have noisy SEs. Then its spread grows as divisions
    get smaller, with no trend against local units per enterprise.
  known_before: >-
    Partly. The first chunk's guide gives the ratio for four divisions (26, 47, 52 and 78) and
    notes four small ones far above 1 (01, 02, 03 and 14). The limits were set knowing those.
  depends_on: [00a_fetch, 02c_regions_within_england]
```

- **Either way.** If it holds, the issues list flags divisions by which way our ranges err when English regions are compared: a little too wide where regions' errors move together, and a little too narrow where they move apart. If it fails, the correlation within England is treated as the same for every division.
- **To confirm when it's drafted properly:** the measure of multi-site business. Local units per enterprise is from UK Business Counts on Nomis. The share of aGVA in businesses with 250 or more employees is another candidate.

And `needs`, on the step that draws the LQ ranges:

```yaml
- id: 04b_lq_ranges
  needs: [02b_industries_independent]   # the draws treat industries as independent
```

## 5. The test case: LQs with uncertainty from the ABS

Your question: "Is it possible to create LQs with uncertainty ranges from the ABS? How valid are those uncertainty ranges? What issues are there?"

### 5.1 The question as three conclusions

| | Conclusion | Rests on |
|:---|:---|:---|
| C1 | **Possible.** A region × industry × year LQ can be given a range from the published values and SEs alone | Bands 1, 3 and 4 |
| C2 | **Valid, within limits.** For sampling error, and under assumptions that are written down, the 95% ranges cover the truth about 95% of the time | 02b, 02c, 04c, 05a to 05d |
| C3 | **Issues.** A list of what the ranges leave out, with a size wherever we can give one | Band 2, 05b, 05e |

C3's list so far, from the first chunk's notes:

- the apportionment model, which is not sized;
- site industry against business industry: 4% to 6% of aGVA changes division;
- revisions: a median of 1.7%;
- the correlation within England: a ratio of 0.93;
- hidden cells: 13% of region × division cells;
- coverage: about two-thirds of GVA, in current prices only.

### 5.2 It's a rebuild, so say what's known

- **Seventeen steps rebuild something the first chunk has.** Their claims are marked `known_before`, with the file the result is in. For those, the claim fixes the decision rule and the check from outside the code is the evidence. Matching the first chunk shows only that the plumbing is the same.
- **Ten steps are new.** Their claims would be written and committed blind: 01b, 02a, 02d, 02g, 03d, 04c, and 05a to 05d.
- **Three are partly new:** 01d, 01f and 03e.
- **I haven't run any of the new ones,** and shouldn't before their claims are committed.

### 5.3 The steps

The limits in the claims below are first drafts for you to change. Where a claim shows a range, outside the range is unclear or fails, to be set in the entry. "Known" means the first chunk has the result.

**Band 0: sources**

| Step | Job | Claim or main check | Truth from outside the code | |
|:---|:---|:---|:---|:---|
| `00a_fetch` | Download the seven workbooks and the two APIs' dataset lists. Record each file's link, md5, size and cover-sheet release date | Each is a workbook. Release dates and sheet names are as typed in `reference/sources.csv`. Neither API lists the ABS | The cover sheets and the API lists | Known |

**Band 1: structure** (your a)

| Step | Job | Claim or main check | Truth from outside the code | |
|:---|:---|:---|:---|:---|
| `01a_values_by_sheet` | Read the 15 geography sheets of the 2024 values file into one long table | 15 geographies × 17 years × 98 industry rows × 4 variables. Every cell is a number or one of `[c]`, `[low]`, `[x]` | The Notes sheet's list of markers | Known |
| `01b_values_all_regions` | Read the "All Regions" sheet into the same shape | **It holds the same cells as the 15 sheets: no cell differs** | Two routes through one workbook | **New** |
| `01c_quality` | Read the SEs and CoVs | 14 geographies (no GB), 2012 to 2024. The published CoV is SE ÷ value, within rounding | The file's own two measures | Known |
| `01d_industry_labels` | One lookup from every label in both files to a level, code and section | Every label maps. Division to section agrees with ONS's SIC 2007 structure | ONS's SIC 2007 structure | Partly new |
| `01e_join` | Values with their SEs | The key is unique. Every value row from 2012 has an SE row. Counts of cells hidden in one file but not the other | None | Known |
| `01f_adds_up` | Test every sum the tables imply | **Where nothing is hidden, parts add to their published total within rounding:** divisions to section, sections to total, nine regions to England, three countries to GB, twelve regions to UK | Sums that must hold | Partly new |
| `01g_editions` | Read the 2022 and both 2023 editions | Years before the latest are identical between editions. The latest year is revised once | Three editions | Known |

**Band 2: how ONS makes the data** (your b)

| Step | Job | Claim or main check | Truth from outside the code | |
|:---|:---|:---|:---|:---|
| `02a_what_ons_says` | The table of statements about how the ABS is made, each with its quote (2.5) | **Every quote is in its source, word for word** | ONS's technical report, QMI and Notes sheets | **New** |
| `02b_industries_independent` | A section's SE against its divisions' SEs combined | The median ratio is between 0.98 and 1.02 | ONS: the sample is drawn by detailed industry | Known |
| `02c_regions_within_england` | England's SE against its nine regions'. The UK's against the four countries' | England's ratio is below 0.97. The countries' is between 0.98 and 1.02 | ONS: English regions aren't sampling strata | Known |
| `02d_multi_region_firms` | Do divisions with more multi-site business show regions' errors moving together? | The example in section 4 | UK Business Counts | **New** |
| `02e_site_industry` | The regional file's UK row against the national figure, by division | At least 4% of aGVA changes division every year | The national values file | Known |
| `02f_scaling` | The regional file's UK SE against the national file's. One factor on every cell leaves LQs unchanged | The median SE ratio is between 0.9 and 1.1. LQs are unchanged to rounding error | The national quality file; algebra | Known |
| `02g_hidden_stay_hidden` | Can any hidden cell be worked out from the published totals around it? | **None can, to within rounding** | The tables' own sums | **New** |

Statements with no trace in open data are listed by 02a, not tested: the apportionment model, imputation, and half the sample being kept from one year to the next.

**Band 3: decisions, each run every way** (your c)

| Step | Job | Claim or main check | Truth from outside the code | |
|:---|:---|:---|:---|:---|
| `03a_uk_total` | Which UK total goes under an LQ: the regional file's UK row, the sum of visible regions, or the national release | Summing visible regions raises LQs wherever a region is hidden. The UK row doesn't | A hand calculation | Known |
| `03b_hidden_cells` | Remainder units, dropping the cells, or filling from neighbouring years | The remainder makes sums match published totals. Filling from neighbours misses by a median of more than 5% | Published cells hidden on purpose, then rebuilt | Known |
| `03c_industry_detail` | Sections or divisions | Counts hidden and typical CoV at each level | None | Known |
| `03d_draw_shape` | Log-normal or normal draws. Negative and zero cells | **The two give 95% ranges within 5% of each other's width where the CoV is under 20%** | A second route | **New** |
| `03e_dependence` | Independent regions, or England's correlation built in. The year-to-year link at 0 or 0.45 | How far the ranges move | None | Partly known |
| `03f_windows` | One year, three, or three falling back to two | Cells recovered by each | None | Known |

**Band 4: the LQs**

| Step | Job | Claim or main check | Truth from outside the code | |
|:---|:---|:---|:---|:---|
| `04a_lq_central` | LQs from the published values | Equal to a hand calculation | A hand calculation | Known |
| `04b_lq_ranges` | Joint draws of cells, region totals and UK totals, giving ranges | Equal to the first chunk's within Monte Carlo error | None | Known |
| `04c_lq_by_formula` | The same ranges from a formula, with no draws | **Within 5% of the draws' width where every CoV in the LQ is under 20%** | A second route | **New** |
| `04d_browser` | The LQ page's JavaScript against R | Central LQs equal. Probabilities within 3 Monte Carlo SDs | A second implementation | Known |

**Band 5: how valid are the ranges?**

| Step | Job | Claim or main check | Truth from outside the code | |
|:---|:---|:---|:---|:---|
| `05a_coverage` | Make up an economy of businesses with known LQs. Sample it the way the ABS does. Run our method on each sample | **When the method's assumptions hold, its 95% ranges cover the true LQ 93% to 97% of the time** | A simulation with known truth | **New** |
| `05b_coverage_broken` | The same, with regions sharing one sample and multi-region businesses split by employment | **How far coverage falls.** The limit is to be set before the run | The same simulation | **New** |
| `05c_sections_two_ways` | A section's LQ range from its own SE, and built from its divisions' draws | **The two widths agree within 10%** | A second route | **New** |
| `05d_noise_matches` | Is the year-to-year scatter in a series about what its SEs say? | **To be drafted.** Real change and noise are hard to tell apart, so the unclear zone is wide | The series themselves | **New** |
| `05e_revisions` | Revisions in units of the SE | A size for the issues list. It isn't sampling error | Two editions | Known |

**Band 6: conclusions.** C1 to C3 as boxes with no script, if option C is taken.

### 5.4 The first three to build

| Step | Why it's a good first one | What it teaches about the system |
|:---|:---|:---|
| `00a_fetch` | Small, and everything else reads from it | Downloads, files that can change, and the one step that needs the network |
| `01a_values_by_sheet` | A prep step with plain checks | Functions that take paths; keys and column types |
| `01b_values_all_regions` | A real claim with a clear outcome that nobody knows | The three commits. And the verdict question straight away: if one cell differs, is the step broken, or is that a finding? |

One thing I noticed while listing the sheets: all four cached values files have an "All Regions" sheet, though the comment in `read_abs_values()` says older editions don't. I listed the sheets and read no cells.

### 5.5 Good ones to build next

- **`01f_adds_up`, `02a_what_ons_says` and `02g_hidden_stay_hidden`.** Each is cheap and has a clear outcome, and two are new. 02g also protects us: nothing we publish should let a hidden cell be worked out.
- **`02d_multi_region_firms`,** your example, once 02c is rebuilt.
- **`05a_coverage`** is the biggest piece and the most direct answer to "how valid?". It needs a short plan of its own for the made-up economy and how it's sampled.
- **One step in author mode.** The landscape note suggested you write the key lines of one judgement-heavy step and an agent session writes another, then compare how well you can explain each a week later. I'd suggest `03a_uk_total` for you and `03b_hidden_cells` for the agent.

### 5.6 Functions: a new copy here

**Decided otherwise, 27 November.** Dan: "let's continue to test integrating functions from elsewhere, noting it may need its own new validation steps, and whether any exist for the original function". So:

- **The first chunk's functions stay where they are,** in `code/ABS_direct_functions.R` and `code/ABS_viewer_functions.R`. Steps load them from there.
- **Each borrowed file is listed in `steps.yml`** under `borrowed`, with whether it has tests of its own. `ABS_direct_functions.R` has none. `ABS_viewer_functions.R` has `ABS_viewer_lq_check.R` for its LQ draws, which prints and records nothing.
- **Where a function has no tests, this chunk writes them as steps** before relying on it (2.6).
- **New functions live in the new chunk.**
- **This is itself part of the test of the system:** what does a chunk need in order to trust code it didn't write?

What I'd first suggested, kept for the record:

In tradeable jobs you chose one copy of the functions, in the first chunk's folder. Here I'd do the opposite, for three reasons:

- **They're small.** The readers are about 350 lines. Tradeable jobs' models were about 3,000.
- **Reading each function on its way in is the point of the rebuild.**
- **The first chunk's files sit loose in `code/`, mix reading with downloading, and would have to move anyway.**

So functions go into `code/uncertainty_from_the_ABS_steps/functions_*.R` one at a time, as steps need them, each noting where it came from. The first chunk keeps its files, and its outputs in `data/` are what the new steps are compared with. When the new chunk is done, the first is marked superseded and the LQ page's R reference becomes the new functions.

The chunk's own plan and build log would live in `docs/chunks/uncertainty_from_the_ABS_steps/`, started from this section.

## 6. Folders

### Where things stand

The top level here already has the same folders as whole_economy_thinking. The differences are one level down:

| Here | Lean layout |
|:---|:---|
| 13 loose scripts in `code/`, from two chunks | `code/<chunk>/` |
| `data/`: nine CSVs, 63 MB, shared by the older chunks | Results in `docs/chunks/<chunk>/outputs/` |
| `local/abs_raw/`, `local/imd_raw/`, `local/wage_profit_raw/` | `local/<chunk>/` |
| Three old viewers at the top of `docs/`, with 178 MB of images in `docs/miscimages/` | Inside their chunk |
| `chunks.yml` still holds the template's two placeholder entries | One entry a chunk |
| Four chunks with reports but no `index.html`, so they aren't on the landing page | A chunk's front page is `index.html` |
| `docs/chunks/chunk_template/` is the February template | The scaffold script (section 1) |

### A step chunk's layout

```
code/shared/                               the helper, page builder, tests
code/uncertainty_from_the_ABS_steps/
  steps.yml                                one entry a step
  00_run_all.R, README.md
  00a_fetch.R, 01a_values_by_sheet.R ...   the steps
  functions_*.R                            functions, with no reading or writing inside
  reference/                               facts typed by hand, each with its source
docs/chunks/uncertainty_from_the_ABS_steps/
  index.qmd, steps.qmd                     front page and step page, with their .html
  uncertainty_from_the_ABS_steps_plan.md   plan and build log
  outputs/                                 committed results
  steps/<id>/                              each step's record, picture and small tables
local/uncertainty_from_the_ABS_steps/      gitignored
  raw/                                     downloads
  handoff/<id>/                            anything too big or not a table
```

That's three folders a chunk, and it can't be fewer: `docs/` is what the site serves, and `local/` is what git ignores.

**Decided, 27 November:** a fourth, `data/uncertainty_from_the_ABS_steps/`, for downloads that can be kept in the repo. `local/<chunk>/raw/` is then only for those that can't. They go in `data/` and not under `docs/` because `docs/` is what the site serves.

### Safe now

None of these changes a path that anything reads.

1. **`chunks.yml`:** replace the placeholders with the real chunks.
2. **`code/tradeable_jobs/`:** delete its 48 files. The chunk's pages left on 25 November and the code stayed behind. Nothing outside the folder refers to it, and it's in whole_economy_thinking and in this repo's history.
3. **`code/__pycache__/`:** two compiled Python files are tracked. Untrack them.
4. **`scripts/sync-chunks-to-docs.sh`:** delete. It copies from a top-level `chunks/` folder that no longer exists.
5. **`renv/`:** delete. It holds only a `.gitkeep`. Add a package table to the README, as the other repo has.
6. **`data/README.md`:** it describes a file that isn't there. Rewrite it to list what is.
7. **`CLAUDE.md` and the README:** bring over the "working in chunks" and "chunks built as steps" rules and the layout table. Start `llm_output/build_log/` for work that isn't one chunk's.

Also, not in git: the 38 MB `.RData` in the repo root can go.

**Done, 27 November:** all seven. The `.RData` is left for Dan, since it isn't in git and deleting it couldn't be undone.

### With the rebuild

- **The new chunk uses the lean layout from its first file,** including its own downloads in `local/uncertainty_from_the_ABS_steps/raw/`.
- **The first ABS chunk's loose scripts stay where they are** until the new chunk supersedes it. Moving them now would break:
  - their own `source()` lines, and the two reports that read them;
  - a script in the wage and profit shares chunk (`04_abs_crosscheck.R`) that refers to them;
  - links in five notes and plans;
  - the GitHub links on the LQ page.

### Leave

- **`uncertainty_in_regionalGVA` and everything it reads:** `ABS_error_rates.R`, its files in `data/`, the three old viewers and `docs/miscimages/`. It's released with a DOI and its web addresses are public.
- **`gva_vintages`, `imd_uncertainty` and `wage_profit_shares`.** They already have their own code folders.
- **`docs/.nojekyll`.** Adding it would speed up deployment. But GitHub currently turns the markdown files under `docs/` into web pages (`ABS_guide.html` is live), and that would stop.

## 7. Building the site locally

### What happens now

I checked the repo's Pages settings and its recent runs today.

- **Report pages are built on your machine.** You render each `.qmd` and commit the `.html`. Nothing remote builds them.
- **GitHub serves `docs/` from `master`.** After each push, GitHub's own deployment takes about 75 to 80 seconds (74 and 81 on the last two pushes). Nothing is committed back.
- **The one thing built remotely is the landing page,** `docs/index.html`. The "Update docs index" Action runs `scripts/generate-index.sh` and commits only if the list changed. That's the pull you'd have to make.
- **It has pushed that commit once,** on 3 March 2026. After this morning's push it found nothing to change, and your branch and the remote are level.
- **The same script run here gives exactly the committed file,** in under a tenth of a second.
- **A second Action writes the version, date and DOI after a release.** It has to wait for Zenodo, so it stays remote, with one pull per release.

So the wait after a push is deployment, which no local step replaces. The pull only happens when a chunk or viewer is added to the landing page.

### Proposal

One script, `scripts/build-site.sh`:

```
bash scripts/build-site.sh                  # rebuild the landing page
bash scripts/build-site.sh <chunk> ...      # run those chunks' steps, or render their pages, then the landing page
bash scripts/build-site.sh --check          # stop with an error if the landing page is out of date
bash scripts/build-site.sh --serve          # serve docs/ at http://localhost:8000, as GitHub will
```

- **For a step chunk** it runs `code/<chunk>/00_run_all.R`, which runs the steps and renders both pages. For an older chunk it renders the `.qmd` files in the chunk's folder.
- **The Action becomes check-only.** It runs `--check` and fails if the landing page is stale. It never commits, so there's never anything to pull.
- **`--serve` is the local preview.** The pages have their resources embedded, so opening a file directly works too.

I wouldn't turn the repo into one Quarto website project. A full render would rerun every chunk's code, and it would change the look and the addresses of pages that are already public.

whole_economy_thinking has the same two Actions, so the same change would work there.

**Done, 27 November, with one difference.** `scripts/build-site.sh` is built as above. The Action is removed, not made check-only: Dan asked whether removing it was fine, and it is. What's lost is a warning on GitHub if the landing page is pushed stale. `--check` does the same test by hand.

## 8. Order of work, with stops

Machine times are measured where I have them. Session times are rough.

| Stage | What | Machine time | Session time | What you check |
|:---|:---|:---|:---|:---|
| 0 | The seven safe clean-ups, and the local build script | Landing page under a second | About half an hour | The list of deletions before they're made. That the landing page is unchanged |
| 1 | Copy the helper, run its tests, write the scaffold script, scaffold the chunk | Helper tests 5 seconds | About half an hour | The `CLAUDE.md` wording |
| 2 | Entries for 00a, 01a and 01b. You commit the claim. Build. You commit. Render the page | Downloads not measured: the fetch waits between files for ONS's rate limit. The first chunk's whole data prep ran in about 20 seconds once cached | About an hour | The claim's wording. The page. Whether the pace suits |
| 3 | Decide the helper changes from what stage 2 showed. Build the verdict, then types and keys | Seconds | About an hour | The decision on verdicts (question 3) |
| 4 | The rest of band 1, then band 2. Reading steps arrive at 02a | Not measured | Two or three sessions | Each claim before its script. The statements table against ONS's report |
| 5 | Bands 3 and 4: the rebuild. Choices arrive at 03a | The first chunk's LQ check took 30 to 50 seconds | Two or three sessions | The yardsticks. One step in author mode, if you want it |
| 6 | Band 5, the conclusions and the chunk's front page | Not measured: the simulation is new | Its own plan first | The made-up economy's design |

Each stage stops for you. Within a stage, each step has the three commit points from the other repo: the claim, the built step, and the check.

## 9. Questions, and Dan's answers

Dan answered on 27 November 2026. He said that a number with no answer means the recommendation stands.

| | Question | Answer |
|:---|:---|:---|
| 1 | **Scope.** Is `uncertainty_from_the_ABS_steps` the LQ line only? | "Yes keep scope to this one ABS LQ example." |
| 2 | **Two copies of the helper.** Copy it with its source commit noted, and decide later whether it gets a repo of its own? | "Copy over here and we'll treat this one as the prototype now, combined with the modular folder method." |
| 3 | **Verdicts** (2.1). A claim turning out false is a result, and blocks later steps only if they `need` it? | No answer, so yes |
| 4 | **Arguments** (section 3). A, B or C? | No answer, so B now and C after band 2 |
| 5 | **Functions** (5.6). A new copy in the new chunk? | No. "Let's continue to test integrating functions from elsewhere, noting it may need its own new validation steps, and whether any exist for the original function (no in this case, so we need to do that all ourselves but leave that code where it is)." |
| 6 | **The ONS workbooks.** Keep them in `local/`, or commit them? | "Yes keep and commit - add a method for telling the user, based on license and github file size limits, if it's possible." |
| 7 | **The clean-ups** (section 6). All seven? | Yes |
| 8 | **The Action** (section 7). Check-only? | Yes to the recommendations, and "So yes fine to remove the github action?" It is, and it's removed (section 7) |

Carried over from the other repo: Dan commits at each of the three points and is asked to, and agent sessions write the steps apart from any he takes in author mode.

**Still open,** in the chunk's own plan: the spot-check cells for step 01a, where the long tables are kept, and which step Dan takes in author mode.

## 10. What's built

Built on 27 November 2026, after Dan's answers. The log, with results and mistakes caught, is [build_log/2026-11-27_step_system_transplant.md](build_log/2026-11-27_step_system_transplant.md).

| Stage | State |
|:---|:---|
| 0. Clean-ups and the local build | Done. `scripts/build-site.sh` builds a chunk's pages and the landing page in 8 seconds for the new chunk |
| 1. The helper, the scaffold and the chunk | Done. `code/shared/` is copied and has 71 passing tests. `new_chunk.R` made the ABS chunk's starting files |
| 2. The first three steps | Entries drafted for `00a_fetch`, `01a_values_by_sheet` and `01b_values_all_regions`. Dan read them and the sources table on 27 November ("both look good to me") and will commit next. No script is written |
| 3 to 6 | Not started |

**Where the build differs from the plan:**

- **`step_download()` came before the first three steps,** not after. Section 1's order said to build three steps with the helper unchanged. But step 00a needs it, and Dan asked for the commit advice.
- **The Action is removed,** not made check-only (section 7).
- **Functions are borrowed, not copied** (5.6).
- **A fourth folder for a chunk:** `data/<chunk>/` (section 6).
- **A step can say one of its checks is waiting for a person,** and the page marks its box "needs a person". This wasn't in the plan. Dan asked for it when he put off typing the spot-check cells for step 01a. The entry and the step have to agree, so the mark can't be left on once the person's part is done.
- **A bug in the helper as it came** was found and fixed: a rerun that changed nothing could rewrite a record whose notes held several values, which made a committed step look uncommitted. The fix should go back to whole_economy_thinking.

**The chunk's own plan and log:** [uncertainty_from_the_ABS_steps_plan.md](../docs/chunks/uncertainty_from_the_ABS_steps/uncertainty_from_the_ABS_steps_plan.md).

## What I read and checked

- **whole_economy_thinking,** at commit `cbe0636`:
  - `llm_output/checkable_code_pathway_plan.md` and `llm_output/build_log/2026-11-26_shared_step_helper.md`;
  - `docs/chunks/tradeable_jobs_steps/tradeable_jobs_steps_plan.md`, `steps.qmd` and `index.qmd`;
  - `code/shared/` (its `step.R` and README in full), `code/tradeable_jobs_steps/steps.yml` and step 01b's script;
  - `CLAUDE.md`, the README and `chunks.yml`.
- **This repo:**
  - [robust_check_pipelines_landscape.md](robust_check_pipelines_landscape.md) and [abs_direct_uncertainty_planner.md](abs_direct_uncertainty_planner.md);
  - [ABS_guide.md](../docs/chunks/uncertainty_from_the_ABS/ABS_guide.md);
  - `code/ABS_direct_dataprep.R` and `code/ABS_direct_functions.R` in full, and the headers of the other `ABS_*` scripts;
  - the folder listings, `chunks.yml`, the two workflows and `scripts/`.
- **Run today:**
  - the helper's tests in the other repo (44 of 44);
  - the landing page generator, into a scratch file (identical to the committed page);
  - the sheet names of the seven cached workbooks;
  - the ONS API's and Nomis's dataset lists;
  - this repo's Pages settings and last four Action runs, through `gh`;
  - four addresses on the live site.
- **Not done:** I didn't open the rendered `steps.html`, and I read `build_steps_page.R` and `graph.R` only in outline. The numbers in section 5 that describe the ABS are from the first chunk's notes, and I didn't recompute them.
