# Plan: ABS location quotients with uncertainty, step by step

*Drafted by Claude Code (Claude Fable 5.2) for Dan Olner, 27 November 2026. **Status: just started.** The chunk is set up and its first three steps have entries. No step has a script yet: the first claim is waiting for Dan to read and commit. The build log is section 4.*

## In short

- **What this chunk is.** The ABS location quotient (LQ) work from [the first ABS chunk](../uncertainty_from_the_ABS/abs_firstpass.qmd), rebuilt as small steps that each declare what they read and write, record their checks, and can be checked one at a time.
- **The question** is Dan's: "Is it possible to create LQs with uncertainty ranges from the ABS? How valid are those uncertainty ranges? What issues are there?"
- **The full plan is elsewhere.** Section 5 of [steps_system_and_abs_lq_plan.md](../../../llm_output/steps_system_and_abs_lq_plan.md) has the three conclusions the chunk works towards, about 30 steps in six bands, and which results are already known. Section 9 has Dan's decisions.
- **It is also the test of the step system.** The helper in `code/shared/` came from whole_economy_thinking, and this repo's copy is now the prototype. What the chunk teaches about the helper is logged in [llm_output/build_log/](../../../llm_output/build_log/).

## 1. What this chunk is for

The first ABS chunk was built quickly, mostly by Claude Code. It has plans, a guide to how the ABS is made, a report and an LQ page, but no record of which results a person has checked. This chunk doesn't change the question. It changes how the answer is reached, so that:

- each result can be traced to one small script and the files it read;
- each check leaves a pass or a fail on the record;
- a reader can see which steps a person has checked, and at which version;
- Dan goes through every element himself, and can say why it works.

**Scope** (Dan, 27 November 2026): this one example, the LQs. The growth pages and the other viewers stay in the first chunk.

## 2. The steps

The whole list is in section 5.3 of the main plan. The first three have entries in [`steps.yml`](../../../code/uncertainty_from_the_ABS_steps/steps.yml):

| Step | Kind | Job | Result known before? |
|:---|:---|:---|:---|
| `00a_fetch` | prep | Fetch the seven ABS workbooks and two lists of datasets. Say whether a copy of each can be kept in the repo | Mostly. Whether ONS has changed a file since October isn't |
| `01a_values_by_sheet` | prep | Read the 2024 values workbook one geography sheet at a time | Yes |
| `01b_values_all_regions` | analysis | Read the same workbook's "All Regions" sheet, and test that no cell differs | No |

### Functions from the first chunk

Dan decided on 27 November 2026 to keep using functions from where they already are, as in the tradeable jobs chunk, and to note for each whether it has tests of its own.

- **`code/ABS_direct_functions.R`** (the readers, the industry labels, the remainder rows) has no tests of its own. Its tests are written here.
- **`code/ABS_viewer_functions.R`** has one for its LQ draws: `code/ABS_viewer_lq_check.R` compares them with the page's JavaScript and with hand calculations. It prints its results and records nothing, so steps here will redo it with recorded checks.

How it works:

- **The functions stay in `code/ABS_direct_functions.R` and `code/ABS_viewer_functions.R`.** A step loads a file with `step_code()`, which records its md5. If the file changes, every step that used it goes stale.
- **`steps.yml` lists each borrowed file** under `borrowed`: where it lives, whether it has its own tests, and which steps here test it.
- **A borrowed function is tested here before it is relied on.** For the reader, `read_abs_values()`, that's three things: step 01a's checks on shape and markers, step 01b's second route to the same cells, and a handful of cells typed by a person from the open workbook.
- **New functions live in this chunk,** in `code/uncertainty_from_the_ABS_steps/functions_*.R`. The first is the reader for the "All Regions" sheet.
- **One thing in the borrowed file that steps don't call:** `get_abs_file()` downloads. Steps fetch with `step_download()`, so every download is declared.

### Downloads

Dan decided on 27 November 2026 to keep the ONS workbooks in the repo. `step_download()` puts each file in `data/uncertainty_from_the_ABS_steps/` if its licence lets a copy be passed on and it is within GitHub's limit for one file, and says so. Otherwise it goes to the gitignored `local/uncertainty_from_the_ABS_steps/raw/` and the record says why. The expected md5 of each workbook is in [`reference/sources.csv`](../../../code/uncertainty_from_the_ABS_steps/reference/sources.csv), from the copies the first chunk fetched.

## 3. Questions, and answers

Dan's answers to the main plan's eight questions are in its section 9. Open for this chunk:

1. **The spot-check cells for step 01a.** Would you type about ten cells from the open 2024 values workbook into `reference/values_spot_check.csv`? It's the one check on the reader that comes from outside any code. If you'd rather not, Claude Code can read them by a third route, and the table will say so.

   **Answered, 27 November 2026:** "Yep I can do that." The table is set up with twelve cells' positions and an empty `shown` column for Dan to fill. How the cells were chosen is in the build log below.

   **Then, the same day:** Dan will do it later, and asked for the step's box to be marked as waiting for a human check. Step 01a's entry now has `waiting_for`, and the page marks its box "needs a person". The step will run without the spot check until the cells are typed.
2. **Where the long tables are kept.** Steps 01a and 01b each make a table of about 100,000 rows. The entries keep them in the gitignored `local/` folder, with their md5 on record, and not as committed CSVs of about 7 MB each. The joined table at step 01e would be the one that's published.
3. **Who writes each step.** Agent sessions, unless you take one in author mode. The main plan suggests `03a_uk_total` for that.

## 4. Build log

Dated entries in time order. Each names the commit it went into, and says what was done, what the results were and what mistakes were caught.

### 27 November 2026: the chunk is set up, with entries for its first three steps

*Not yet committed.*

**Done:**

- **The chunk's files,** made by `code/shared/new_chunk.R`: `steps.yml`, `00_run_all.R` and a README in `code/uncertainty_from_the_ABS_steps/`, and `index.qmd`, `steps.qmd` and this plan here. It also added the chunk to `chunks.yml`.
- **Entries for `00a_fetch`, `01a_values_by_sheet` and `01b_values_all_regions`,** drafted by Claude Code. No script is written.
- **`reference/sources.csv`:** the nine files step 00a will fetch, each with its link, its licence and where the licence is stated. The seven workbooks have the md5 of the first chunk's cached copy.
- **Both pages render** from the entries alone.

**Found while writing the sources table:**

- **The workbooks carry no licence line.** The cover and Notes sheets of three of them say only "Source: Annual Business Survey (ABS)". The licence is from [ONS's terms and conditions](https://www.ons.gov.uk/help/termsandconditions): "All content is available under the Open Government Licence v3.0, except where otherwise stated".
- **The corrected 2023 edition's cover sheet still says 8 May 2025,** the date of the original release. So the cover date can't tell the two apart. Their md5s differ.
- **All four cached values workbooks have an "All Regions" sheet.** The comment in `read_abs_values()` says older editions don't.

**Not known yet:** nothing in section 5 of the main plan has been run. In particular, step 01b's result isn't known.

**Waiting for Dan:** read the three entries and the sources table, change what you want, and commit. Then the scripts for `00a` and `01a` can be written, and `01b` after them.

### 27 November 2026, later: the spot-check table

*Not yet committed.*

**Done:** [`reference/values_spot_check.csv`](../../../code/uncertainty_from_the_ABS_steps/reference/values_spot_check.csv), with the positions of twelve cells in the 2024 values workbook: the sheet, the row number in Excel, the industry code, the year and the column. The `shown`, `typed_by` and `typed_on` columns are empty, for Dan to fill from the open workbook.

**How the cells were chosen.** Claude Code picked them to cover:

- twelve different sheets, including England, Great Britain and the United Kingdom;
- years from 2008 to 2024, and all four variables;
- every kind of industry row: the whole-economy total, a group of sections, a section, a division, and two "(Part)" rows;
- five places where the first chunk's table has a marker or a negative value: one `[low]`, one `[x]`, two `[c]` and one negative. They were drawn at random from that table. Which cell is which isn't written in the file, so that what's typed is what the workbook shows.

**How the row numbers were found.** A script read only the label and year columns of each sheet, to find each cell's row. It didn't read the value columns. The row number is there to help find the cell, and the step won't rely on it: it will match on sheet, industry code, year and variable.

**One thing seen on the way, and not hidden:** while checking the sheet's layout I printed two rows of the North East sheet, so I have seen eight values there. None of the twelve cells is in those rows.

**Waiting for Dan:** type the twelve cells. The commit above is still waiting too.

### 27 November 2026, later again: Dan's read of the entries, and a mark for a person's part

*Not yet committed.*

**Dan read `steps.yml` and `reference/sources.csv`:** "both look good to me". He'll commit next. That commit is what puts step 01b's claim in the history ahead of its script.

**The spot check will be done later,** so the step needed a way to say that one of its checks is waiting for a person. Dan asked for the box to be marked.

**Done:**

- **`waiting_for` in step 01a's entry:** Dan to type what the twelve cells show.
- **The page marks the step.** Its box has a "needs a person" pill, its card has a "Waiting for a person" line, and its status line says so.
- **The step will agree with its entry.** When 01a is written, it will call `step_waiting()` while the `shown` column is empty, and run the check once it's filled. The helper fails a check if the entry and the step disagree. So when the cells are typed, the step will stop and say to take `waiting_for` out of the entry, and the mark can't be left on by mistake.
- **A step that is waiting for a person can't show as "checked by a person".**

**What changed in `steps.yml` after Dan read it:** only step 01a's entry. It gained `waiting_for`, and the last two sentences of its note now say the table has the cells' positions and waits for Dan. The header comment names the new field. Step 01b's claim is as he read it.

**Mistake caught:** the pill first sat across the box's top edge and covered the top of the step's name. It now sits mostly above the edge. Looked at again in headless Chrome.

**Waiting for Dan:** commit.
