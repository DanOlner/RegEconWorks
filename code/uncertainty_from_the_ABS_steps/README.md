# ABS location quotients with uncertainty, step by step: code

*Drafted by Claude Code (Claude Fable 5.2) for Dan Olner, 27 November 2026. Started from the template in `code/shared/templates/`.*

Code for the `uncertainty_from_the_ABS_steps` chunk. It is built as a chain of small steps, each with its inputs, outputs and checks recorded.

- **The plan and build log:** [uncertainty_from_the_ABS_steps_plan.md](../../docs/chunks/uncertainty_from_the_ABS_steps/uncertainty_from_the_ABS_steps_plan.md).
- **The steps, as a page:** [steps.qmd](../../docs/chunks/uncertainty_from_the_ABS_steps/steps.qmd), rendered to `steps.html`.
- **How a step script works, and what each field in `steps.yml` does:** [code/shared/README.md](../shared/README.md).

## How to run

Run everything from the repo root.

```sh
Rscript code/uncertainty_from_the_ABS_steps/00_run_all.R            # every step in order, then both pages
Rscript code/uncertainty_from_the_ABS_steps/<step id>.R             # one step
Rscript code/shared/check_commits.R uncertainty_from_the_ABS_steps  # has every stage been committed?
bash scripts/build-site.sh uncertainty_from_the_ABS_steps           # the same as the first line, then the landing page
```

## What's here

| File | What |
|:---|:---|
| `steps.yml` | One entry a step, written by hand |
| `00_run_all.R` | Runs the steps in the order `steps.yml` implies, then renders the pages |
| `reference/` | Facts typed by hand, each with its source. Steps compare their results with these |

## What goes where

- **Output CSVs:** `docs/chunks/uncertainty_from_the_ABS_steps/outputs/`, committed.
- **Each step's record, picture and small tables:** `docs/chunks/uncertainty_from_the_ABS_steps/steps/<id>/`, committed.
- **Downloads that can be kept in the repo:** `data/uncertainty_from_the_ABS_steps/`, committed. The step that fetches a file says whether it can be.
- **Downloads that can't:** `local/uncertainty_from_the_ABS_steps/raw/`, gitignored. Rerunning the step fetches them again.
- **Anything large, and R objects passed between steps:** `local/uncertainty_from_the_ABS_steps/handoff/<id>/`, gitignored.

## Commits

A commit closes each stage of a step: its claim, the built step, and each check of it. The helper stops until the commit is made and prints the `git` lines to run. The table is in [code/shared/README.md](../shared/README.md#the-commit-gates).
