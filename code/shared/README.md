# Shared code: the step helper and the step-through page

*Drafted by Claude Code (Claude Fable 5.2) for Dan Olner, 26 November 2026, in the whole_economy_thinking repo. Copied here on 27 November 2026 and added to the same day.*

Code here is used by every chunk that is built as a chain of small, checkable steps. The plan is [steps_system_and_abs_lq_plan.md](../../llm_output/steps_system_and_abs_lq_plan.md). The first chunk here to use it is [uncertainty_from_the_ABS_steps](../uncertainty_from_the_ABS_steps/README.md).

## Where this copy came from

- **Copied from [whole_economy_thinking](https://github.com/DanOlner/whole-economy-thinking)** (`~/Code/claude/whole_economy_thinking`) at commit `cbe0636`. Its plan there is `llm_output/checkable_code_pathway_plan.md`, and its first chunk there is `tradeable_jobs_steps`.
- **This copy is now the prototype** (Dan, 27 November 2026). Changes are made here first, and listed below so they can be taken back to that repo.

**Changes made here:**

| Date | Change |
|:---|:---|
| 27 November 2026 | `step_download()`: fetch a file once and declare it. It is kept in `data/<chunk>/` or `local/<chunk>/raw/` |
| 27 November 2026 | `step_commit_advice()` and `can_commit.R`: can a file be kept in the repo, from its licence and GitHub's size limits? |
| 27 November 2026 | A download kept in the repo is one of the files a step's commit must hold |
| 27 November 2026 | A new record is written in the layout a rerun will give it. Before, a note with several values made an unchanged step look uncommitted after its first rerun |
| 27 November 2026 | `new_chunk.R` and `templates/`: the starting files for a step chunk |
| 27 November 2026 | The page shows a step's `rival` and `known_before`, shows each download's source and licence, and copes with a chunk that has no steps yet |
| 27 November 2026 | `waiting_for` and `step_waiting()`: a step can say one of its checks is waiting for a person's part. The page marks its box "needs a person" |

## What's here

| File | What |
|:---|:---|
| `step.R` | The helper every step script calls. It records what the step reads and writes, and each check's result |
| `graph.R` | Draws a dependency graph as an SVG, in base R |
| `build_steps_page.R` | Builds a chunk's step-through page from its `steps.yml` and its steps' records |
| `check_commits.R` | Checks that every stage of every step in a chunk has been committed: `Rscript code/shared/check_commits.R <chunk>` |
| `can_commit.R` | Says whether files can be kept in the repo: `Rscript code/shared/can_commit.R <licence> <file> ...` |
| `new_chunk.R` | Starts a step chunk from `templates/`: `Rscript code/shared/new_chunk.R <chunk> "<Title>"` |
| `templates/` | The starting files `new_chunk.R` fills in |
| `test_step.R` | Tests for the helper. Run `Rscript code/shared/test_step.R` after changing `step.R` |

Packages: `yaml` and `jsonlite` for the helper, `readr` for CSV files, and `ggplot2` only if a step saves a ggplot.

## Starting a chunk

```sh
Rscript code/shared/new_chunk.R my_chunk "My chunk, step by step" "Drafted by ... for Dan Olner"
```

It writes `steps.yml`, `00_run_all.R` and a README in `code/my_chunk/`, and `index.qmd`, `steps.qmd` and a plan file in `docs/chunks/my_chunk/`. It adds the chunk to `chunks.yml`. It never writes over a file that is there. The places marked TO WRITE are to be filled in.

## A step script

Run it from the repo root. The step needs an entry in `code/<chunk>/steps.yml` before it will run.

```r
source('code/shared/step.R')
step_start('04_levels', chunk = 'my_chunk')

step_code('code/my_chunk/functions.R')                  # a file of functions
book  <- step_download('https://example.org/data.xlsx', 'data.xlsx',   # a file from the web, fetched once
                       licence = 'OGL-UK-3.0', seen_at = 'https://example.org/terms', kind = 'xlsx')
typed <- readr::read_csv(step_input('code/my_chunk/reference/figures.csv'))   # any other file from outside the chunk's steps
firms <- step_read('02_firm_extract', 'firms')          # an output of an upstream step

result <- make_levels(firms, book, typed)

step_write(result, 'levels.csv')                        # a table for reports: docs/chunks/my_chunk/outputs/
step_write(model, 'model.rds')                          # anything else: local/my_chunk/handoff/04_levels/
step_figure(plot_levels(result), alt = 'GVA per job by size band, Wales against the rest of GB')
step_check('Bands sum to the total', abs(sum(result$n) - nrow(firms)) == 0)
step_note('Firms in', nrow(firms))
step_finish()
```

`step_finish()` writes `docs/chunks/<chunk>/steps/<id>/record.json`. The record holds the md5 of every code file, input and output, the row and column counts of tables, each check's result, the notes, the run time, and the commit the repo was at.

## Downloads, and whether a file can be kept in the repo

`step_download(url, name, licence, ...)` fetches a file once and declares it as an input. Where it puts the file depends on two tests:

- **Does its licence let a copy be passed on?** The step gives the licence as an id from the helper's list, and `seen_at` says where the licence is stated. A licence that hasn't been found is `unknown`, and that file stays out.
- **Is it within GitHub's limits?** GitHub blocks a file over 100 MiB, and Git warns about one over 50 MiB. (From GitHub's page "About large files on GitHub", read on 27 November 2026. It also suggests a repo stays under 1 GB.)

If both pass, the file goes to `data/<chunk>/`, to be committed. If either fails, or the step says `commit = FALSE`, it goes to the gitignored `local/<chunk>/raw/`.

The step says which happened and why, in three places: as it runs, in the record, and on the step's card. When a file is kept, it also says what the licence asks for, such as an acknowledgement.

Other arguments:

| Argument | What |
|:---|:---|
| `kind` | What the file should be: `xlsx`, `zip`, `pdf` or `json`, tested from its first bytes. A blocked download often comes back as a small web page, and this catches it |
| `md5` | The md5 expected. If the file's differs, a check fails: the publisher has changed the file, or this copy has changed. Accepting a new file means changing the md5 where the step reads it from |
| `wait` | Seconds to pause after a download, for sites that limit how fast files are asked for |

**To ask about any file, outside a step:**

```sh
Rscript code/shared/can_commit.R                               # the licences the helper knows
Rscript code/shared/can_commit.R OGL-UK-3.0 some_file.xlsx     # can this be kept in the repo?
```

**The licence list is a rule of thumb, not legal advice.** It is `step_licences()` in `step.R`: the Open Government Licence, five Creative Commons and Open Data Commons licences, and four kinds that can't be passed on (safeguarded, secure-access, all rights reserved, and not found yet). The licence statement on the source's own site decides. Add a licence to that function when a chunk needs one.

## A check that is waiting for a person

Some checks need something only a person can supply: cells typed from an open workbook, say. A step doesn't have to wait for it.

- **The entry says so,** in `waiting_for`: one line or more on what the person is to do. The page then marks the step's box "needs a person", before the step has run and after.
- **The step says so too.** Where the person's part is missing, the script calls `step_waiting('what the check is')` and goes on without that check. Where it's there, the script runs the check.
- **The two must agree.** `step_finish()` fails a check if the entry has `waiting_for` and the step found nothing to wait for, or the other way round. So once the person's part is done, the step stops and says to take `waiting_for` out of the entry. The mark can't be left on by mistake, and taking it off is a change that shows in the history.
- **A waiting step doesn't stop the steps after it,** and it can't show as "checked by a person" until nothing is waiting.

```r
cells <- readr::read_csv(step_input('code/my_chunk/reference/spot_check.csv'), col_types = 'c')
if (any(is.na(cells$shown))) step_waiting('Cells typed by a person from the open workbook come back as typed') else
  step_check('Cells typed by a person from the open workbook come back as typed', all(cells$shown == read_back))
```

## Functions from another chunk or repo

A step can use a file of functions that lives elsewhere, with `step_code()`. The file stays where it is: there is one copy.

- **`steps.yml` lists each one** under `borrowed`: its path, where it's from, whether it has tests of its own there, and which steps here test it.
- **If it has no tests of its own, the chunk writes them** as steps, before relying on it.
- **The record holds the file's md5,** so if it's edited at its source, every step that used it goes stale.

The helper doesn't read `borrowed` yet. It's a list for people, and the page doesn't show it.

## What the helper enforces

| Rule | How |
|:---|:---|
| A step has an entry before it runs | `step_start()` stops if `steps.yml` has no entry for the id |
| An analysis step's claim comes before the run | `step_start()` stops if a step with `kind: analysis` has no `claim`, `expect` or `wrong_if`, or if they aren't committed (see the commit gates below) |
| Nothing passes between steps in memory | `step_code()` won't source a step's script. A bare `source()` in a step script fails a check |
| A step reads only from the steps it declares | `step_read()` stops if the step it's asked for isn't in `depends_on`. A step in `depends_on` that is never read fails a check |
| Files are declared | A file path written out in the script, outside the `step_` functions, fails a check |
| A failed check stops the next step | `step_finish()` writes the record, then stops with an error. `step_start()` stops if an upstream step has a failed check, has no record, or is stale |
| One step writes each output file | `step_file()` stops if another step's record already lists the path |
| A crash can't leave a pass standing | `step_start()` removes the step's old record. A new one is written only at `step_finish()` |
| A download is the file expected | `step_download()` fails a check if an md5 was given and the file's differs |
| A step's entry and the step agree on whether a person's part is still to come | `step_finish()` fails a check if `waiting_for` is in the entry and `step_waiting()` wasn't called, or the other way round |

A step is **stale** when any of its code files or inputs has a different md5 from the one in its record.

## The commit gates

In a git repo, the helper stops at three points until a commit has been made. When it stops, it prints the `git add` and `git commit` lines to run.

| Point | What must be committed | What stops if it isn't |
|:---|:---|:---|
| 1. The claim | An analysis step's `claim`, `expect` and `wrong_if`, as they stand in `steps.yml`. If the script is already in git, the claim must have been in the history before the script's first commit | `step_start()` for that step |
| 2. The step | Its script, the function files it used, its record, its published outputs, any downloads kept in the repo, and its entry in `steps.yml` | `step_start()` for any step that reads from it |
| 3. The check | An `assured_by` entry, on a step that is itself committed | The page doesn't count it, and `check_commits.R` stops |

- **`Rscript code/shared/check_commits.R <chunk>`** prints where every step stands, and stops with an error and the commands if anything is waiting.
- **A step that finishes with uncommitted files** prints the commands too.
- **A claim reworded after its script was committed** has to be committed again before the step runs. The record and the card then say the wording changed.
- **Without git the gates are off,** so someone who downloaded the repo as a zip can still run every step. `options(step.commits = FALSE)` turns them off in a repo, and the record says so.
- **The limit.** Git shows the claim was committed before the script was. It can't show the script wasn't already written and uncommitted.

**What it can't see.** The check for undeclared files reads the script's code. It misses a path built from pieces, and a file read inside a function. A line with the comment `# undeclared-ok: reason` is let through and listed in the record.

**Turning the gate off.** `options(step.gate = FALSE)` lets a step run on a missing, failing or stale upstream step, with a warning. The record says the gate was off and the page shows it.

## Fields in `steps.yml`

At the top: `chunk`, `title`, `repo` and `branch` (for links to GitHub), `groups` (the bands on the page: `id` and `title`), an optional `route`, and an optional `borrowed` list (above).

For each step:

| Field | What |
|:---|:---|
| `id` | The step's name. Its script is usually `code/<chunk>/<id>.R` |
| `title`, `question` | One line each |
| `group` | The band it sits in on the page |
| `kind` | `prep` or `analysis`. An analysis step needs the next three fields before it will run |
| `claim`, `expect`, `wrong_if` | What the step is expected to show, what counts as it holding, and what result would show the claim is wrong |
| `rival` | Optional. What else could explain the result, and what that would predict. Shown on the card |
| `known_before` | Optional. What was known of the result when the claim was written. Shown on the card |
| `needs` | Optional. Earlier claims that must have held. Not read by the helper yet |
| `waiting_for` | Optional. A person's part that is still to come, in words. The page marks the step "needs a person", and the step must call `step_waiting()` while it's there |
| `claim_written` | The date the claim was written |
| `depends_on` | The steps it reads from. The run order comes from this, not from the file names |
| `script` | Path to the script |
| `from` | For a chunk with a route: the item or items on the route that this step rebuilds |
| `choices` | Defensible choices that could go another way: `name`, `default` and `alternatives`. How far the result moves under each is for the step to record, not for this file |
| `produced_by` | Who or what wrote the step: an agent session, or by hand |
| `assured_by` | Who has checked it. Each entry has `who`, `kind` (`agent` or `person`), `date` and `fingerprint` |
| `explained` | `true` once Dan has written, without the AI, why the step works |
| `report` | The report page that uses the step's outputs |

**Assuring a step.** Copy the `fingerprint` from the step's record into the `assured_by` entry. The page counts a person's check only while that fingerprint matches the record. If the step's code, inputs, outputs or check results change, the fingerprint changes, and the page says a person checked an earlier version.

**A route** is a list of things the chunk means to get through, with the links between them: two CSV files, one with columns `id`, `label`, `title`, `group`, `group_title` and `path`, and one with `from` and `to`. On the page, an item with no step yet is drawn as not started. Once steps name it in `from`, they take its place.

## The page

A chunk's `steps.qmd` calls `steps_page('<chunk>')` and Quarto renders the result. `bash scripts/build-site.sh <chunk>` runs the chunk's steps, renders its pages and rebuilds the site's landing page.

A step's status on the page:

| Status | When |
|:---|:---|
| Not started | On the route, with no step yet |
| Entry written, not run | In `steps.yml`, with no record |
| Run, no checks of its own | Has a record with only the checks the helper makes on every step |
| Machine-checked | Has at least one check of its own, and every check passed |
| Checked by a person | A person's `assured_by` entry matches the current record, and nothing is waiting for a person |
| Failing | A check failed |

## Not built yet

From the plan's section 2, in the order the ABS chunk will need them:

- **A claim's verdict, kept apart from the step's checks:** holds, fails or unclear. Now a claim that turns out false fails a check and blocks the next step.
- **`needs`:** a step stops if an earlier claim it relies on didn't hold. And `rival` and `known_before` as part of what the claim's commit must hold.
- **Keys and column types** recorded when a table is written, and applied when it's read.
- **A function for running a step's alternatives** against fixed yardsticks and recording how far the result moves.
- **A `reading` kind of step,** whose check is that each quoted source says what the table says it does.
- **`step_uses()`,** to record a code file that isn't R.
- **The page showing `borrowed`.**

From the first plan, still not built:

- The "check this step" link on each card, the issue forms, and a GitHub Action that reruns checks on a push.
- Reading a step's output from another chunk with its record checked. For now a chunk reads another chunk's committed file with `step_input()`.
- A dark colour scheme for the page.
