# Notes for Claude: RegEconWorks

## Working in chunks

- A chunk keeps its write-ups, plans and output CSVs in `docs/chunks/<chunk>/`, its code in `code/<chunk>/`, and its downloads in the gitignored `local/<chunk>/`. The README has the layout.
- The older chunks don't all follow this: `uncertainty_in_regionalGVA` and `uncertainty_from_the_ABS` have loose scripts in `code/` and files at the top of `data/`. Leave those where they are. Other chunks, the LQ page and published links depend on the paths.
- A chunk's front page must be `docs/chunks/<chunk>/index.html`. The landing page lists only chunk folders that have one.
- Run code from the repo root and write paths relative to it.
- Add each new chunk to `chunks.yml`, and update its entry when its status changes.
- Keep a chunk's build log with its plan, in the chunk folder. Log work that isn't part of one chunk in a dated file in `llm_output/build_log/` (`YYYY-MM-DD_<topic>.md`).
- When code needs a new package, add it to the package table in the README, with the version used. There's no renv.

## Chunks built as steps

`uncertainty_from_the_ABS_steps` is built as a chain of small steps, using the helper in `code/shared/`. The rules and the fields of `steps.yml` are in `code/shared/README.md`, and the plan is `llm_output/steps_system_and_abs_lq_plan.md`. This repo's copy of the helper is the prototype: list every change to it in `code/shared/README.md`. In a chunk built this way:

- Start the chunk with `Rscript code/shared/new_chunk.R <chunk> "<Title>"`.
- Write a step's entry in `code/<chunk>/steps.yml` before its script. For an analysis step, the entry includes the claim, what's expected and what would show the claim is wrong. Don't run a new test to see its result before its claim is committed.
- A step gets another step's results only with `step_read()`. It never runs `source()` on another step's script.
- A step fetches a file from the web only with `step_download()`, which says whether a copy can be kept in the repo.
- No number is typed into a report, a card or `steps.yml`. Reports read the steps' outputs and records.
- Dan commits, and wants to be asked to at each stage: when a step's claim is written, when the step is built and its checks pass, and when it has been assured. Stop there, give him the `git add` and `git commit` lines, and wait. The helper refuses to go on until the commit is made (`Rscript code/shared/check_commits.R <chunk>` shows what's waiting).
- Functions from another chunk stay where they are, and steps load them from there with `step_code()`. List each such file under `borrowed` in `steps.yml`, say whether it has tests of its own, and write tests here, as steps, for any that doesn't. Change a function at its source, not in a copy, and say which of the other chunk's results need rerunning.
- Don't add a person to a step's `assured_by`, and don't set `explained: true`. Those are Dan's to set.
- After changing `code/shared/step.R`, run `Rscript code/shared/test_step.R`.

## Building the site

- GitHub Pages serves `docs/` from `master`. Nothing is built on GitHub: report pages are rendered here and committed.
- `docs/index.html` is the landing page. `bash scripts/build-site.sh` rebuilds it, so don't edit it by hand. Run it whenever a chunk or viewer gains or loses an `index.html`. `bash scripts/build-site.sh <chunk>` builds a chunk's pages first.
- The release workflow writes `version`, `date-released` and `doi` in `CITATION.cff` and `.zenodo.json` after each GitHub release, so don't set them by hand.

## Linking to sources outside this folder

Files in this repo can link to sources outside it, such as notes and data in other local repos. Use a path or link that says where the source lives. Dan checks before committing that it's fine to reference any private-access files.

## Sources outside this repo

### Firm-level data

- `~/Code/companieshouseopen/claude/uk_firm_data_sources.md` (written 23 October 2026). It covers UK firm-level data beyond Companies House:
  - the secure-access datasets (IDBR, BSD, LBD, ARDx, BRES microdata, HMRC Datalab), including whether each carries company numbers;
  - how to get access now that the Integrated Data Service has closed;
  - how these sources link to Companies House, including registered office versus site;
  - open and paid sources, sorted by what they say about firms;
  - the coming Statistical Business Register.
- `~/Code/companieshouseopen/claude/companies_house_ixbrl_and_profit_loss_filing.md` (checked 24 October 2026). It covers company accounts as a source for GVA:
  - small companies and micro-entities can still leave their profit-and-loss account out of what they file at Companies House, after the October 2026 pause; iXBRL software filing from April 2028 goes ahead;
  - HMRC gets full statutory accounts, including the profit-and-loss account, in iXBRL with the Company Tax Return (since 2011), with caveats on coverage;
  - existing uses of tax and accounts data for GOS and GVA (ONS, the CenTax Business-to-Worker Register), and an accounts-based GVA formula;
  - the open questions for using it: what a Datalab project can see, coverage gaps, and placing GVA at workplaces rather than registered offices.
