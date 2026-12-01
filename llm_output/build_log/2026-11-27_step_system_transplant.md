# Build log: the step system comes to RegEconWorks

*Drafted by Claude Code (Claude Fable 5.2) on 27 November 2026, from the session that did the work.*

## Summary

The step helper from whole_economy_thinking is now in `code/shared/` here, and this copy is the prototype. Dan answered the plan's eight questions the same day, and stages 0 and 1 of [steps_system_and_abs_lq_plan.md](../steps_system_and_abs_lq_plan.md) were carried out: the clean-ups, a local site build, the helper with a new download function, a scaffold for new chunks, and the ABS chunk set up with entries for its first three steps. No step has a script yet. The chunk's own log is in [its plan](../../docs/chunks/uncertainty_from_the_ABS_steps/uncertainty_from_the_ABS_steps_plan.md).

## 27 November 2026

*Not yet committed.*

### Clean-ups (plan section 6)

- **Deleted `code/tradeable_jobs/`** (48 files). The chunk's pages moved to whole_economy_thinking on 25 November and the code was left behind. Nothing outside the folder referred to it. It's in this repo's history up to `40e58fa`.
- **Deleted `code/__pycache__/`** (two tracked compiled Python files), **`renv/`** (only a `.gitkeep`) and **`scripts/sync-chunks-to-docs.sh`** (it copied from a top-level `chunks/` folder that no longer exists).
- **`chunks.yml`** rewritten: the template's two placeholders replaced by the six chunks in `docs/chunks/`, with titles from each chunk's main `.qmd`. The statuses are my reading and are marked for Dan to check.
- **`data/README.md`** rewritten. It described a file that was never here.
- **`CLAUDE.md`:** sections on working in chunks, chunks built as steps, and building the site.
- **README:** a layout table, how to build the site, and a package table with the versions installed today.

Not touched: the 38 MB `.RData` in the repo root. It isn't in git, so deleting it couldn't be undone. It's Dan's to remove.

### Local build (plan section 7)

- **`scripts/build-site.sh`:** rebuilds the landing page, builds named chunks' pages first, checks whether the landing page is stale (`--check`), and serves `docs/` locally (`--serve`).
- **`scripts/generate-index.sh`** takes an optional output file, which `--check` uses. Its footer no longer says the page is updated on each push.
- **Removed `.github/workflows/update-index.yml`.** The plan proposed keeping it as a check that never commits. Dan asked whether removing it was fine, and it is: the build script does its job, and `--check` is there to run by hand. What's lost is a warning on GitHub if the landing page is pushed stale. Putting a check-only workflow back is a ten-line file.
- **The release workflow stays.** It has to wait for Zenodo.

### The helper (plan sections 1 and 2)

- **Copied `code/shared/` from whole_economy_thinking at `cbe0636`,** unchanged, and ran its tests here: 44 of 44.
- **`step_download()`.** Fetches a file once and declares it. It tests the file's first bytes against the kind expected, and its md5 against one given.
- **`step_commit_advice()` and `can_commit.R`.** Dan asked for "a method for telling the user, based on license and github file size limits, if it's possible" to commit a download. A file is kept in `data/<chunk>/` if its licence lets a copy be passed on and it is within GitHub's limit of 100 MiB for one file. Otherwise it goes to `local/<chunk>/raw/`. The step says which and why as it runs, in its record and on its card.
- **A download kept in the repo is one of the files a step's commit must hold,** so the commit gate prints it in the `git add` line.
- **`new_chunk.R` and `templates/`.** The starting files for a step chunk. It replaces the role of `docs/chunks/chunk_template/`, which is still there.
- **The page** shows `rival` and `known_before`, shows each download's source and licence, and copes with a chunk that has no steps.

### Results

- **The helper passes 66 tests,** in about 5 seconds: the 44 it came with and 22 new ones. The new ones use a folder reached by `file://` links as the "site", so they need no network.
- **`can_commit.R` on the seven cached ABS workbooks:** all can be kept. They come to 14.2 MB, and the repo's history is about 260 MB.
- **The new chunk's two pages render from entries alone,** and `bash scripts/build-site.sh uncertainty_from_the_ABS_steps` takes 8 seconds. I looked at both pages and the landing page in headless Chrome, with no console errors.
- **The landing page now lists two chunks and three viewers.**

### Mistakes caught

- **A bug in the helper as it came, found by the new tests.** A note holding several values was written on one line the first time and on several lines after the next rerun. So a rerun that changed nothing rewrote the record, and a committed step looked uncommitted. A new record now goes through JSON and back before it is written. This should go back to whole_economy_thinking.
- **I left a half-written line in `step_commit_advice()`** on the first edit and replaced it in the next. The tests would have caught it.
- **The scaffold's page builder failed on a chunk with no steps.** It now says "No steps yet".
- **I wrote that the first ABS chunk's functions have no tests.** That's true of `ABS_direct_functions.R`. `ABS_viewer_functions.R` has `ABS_viewer_lq_check.R` for its LQ draws. Corrected in the chunk's plan before anyone read it.

### Choices made, for Dan to check

- **Where kept downloads go: `data/<chunk>/`,** not under `docs/`. `docs/` is what the site serves and counts towards Pages' size.
- **The licence is declared by a person, with a link to where it's stated.** The helper can't read a licence off a file. It knows ten licence ids and refuses any other.
- **An expected md5 is typed where the step reads it from** (for the ABS chunk, `reference/sources.csv`). Accepting a changed file is then a deliberate edit that shows in the history.
- **GitHub's limits are written into `step.R`** with the date they were read. They would need changing by hand if GitHub changes them.

### Not built

Everything else in the plan's section 2: the verdict, `needs`, keys and column types, choices against yardsticks, reading steps, tests of functions as steps, and `step_uses()`. `code/shared/README.md` lists them in order.

**Waiting for Dan:** commit this stage, then read and commit the three entries in `code/uncertainty_from_the_ABS_steps/steps.yml`.

## 27 November 2026, later: a mark for a check that is waiting for a person

*Not yet committed.*

Dan will type the spot-check cells for the ABS chunk's step 01a later, and asked: "the box can be marked that it's waiting a human check?"

**Done:**

- **`waiting_for`,** an optional field in a step's entry: what a person still has to do, in words.
- **`step_waiting()`,** which a step calls where the person's part is missing. The step goes on without that check, and its record says what it waits for.
- **The two must agree.** `step_finish()` fails a check if the entry says waiting and the step found nothing to wait for, or the other way round. Without that, a mark typed by hand would be left on after the work was done.
- **The page:** a "needs a person" pill on the step's box, a "Waiting for a person" line on its card, and the same in its status line. A waiting step can't show as "checked by a person".
- **`graph.R`:** a box can carry a `mark`, a few words drawn as a pill on its top edge.

**Results:** the helper passes 71 tests, five of them new. A waiting step runs, records what it waits for and doesn't stop the step after it. Each way of disagreeing fails its check.

**Mistake caught:** the pill first covered the top of the step's name on the box. It now sits 8 px above the box's edge and 4 px below. I looked at the picture again in headless Chrome.

**Not done:** the page builder has no tests of its own. I checked the mark by eye on the ABS chunk's page.
