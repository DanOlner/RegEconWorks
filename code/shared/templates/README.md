# {{title}}: code

*{{author}}, {{date_long}}. Started from the template in `code/shared/templates/`.*

Code for the `{{chunk}}` chunk. It is built as a chain of small steps, each with its inputs, outputs and checks recorded.

- **The plan and build log:** [{{chunk}}_plan.md](../../docs/chunks/{{chunk}}/{{chunk}}_plan.md).
- **The steps, as a page:** [steps.qmd](../../docs/chunks/{{chunk}}/steps.qmd), rendered to `steps.html`.
- **How a step script works, and what each field in `steps.yml` does:** [code/shared/README.md](../shared/README.md).

## How to run

Run everything from the repo root.

```sh
Rscript code/{{chunk}}/00_run_all.R            # every step in order, then both pages
Rscript code/{{chunk}}/<step id>.R             # one step
Rscript code/shared/check_commits.R {{chunk}}  # has every stage been committed?
bash scripts/build-site.sh {{chunk}}           # the same as the first line, then the landing page
```

## What's here

| File | What |
|:---|:---|
| `steps.yml` | One entry a step, written by hand |
| `00_run_all.R` | Runs the steps in the order `steps.yml` implies, then renders the pages |
| `reference/` | Facts typed by hand, each with its source. Steps compare their results with these |

## What goes where

- **Output CSVs:** `docs/chunks/{{chunk}}/outputs/`, committed.
- **Each step's record, picture and small tables:** `docs/chunks/{{chunk}}/steps/<id>/`, committed.
- **Downloads that can be kept in the repo:** `data/{{chunk}}/`, committed. The step that fetches a file says whether it can be.
- **Downloads that can't:** `local/{{chunk}}/raw/`, gitignored. Rerunning the step fetches them again.
- **Anything large, and R objects passed between steps:** `local/{{chunk}}/handoff/<id>/`, gitignored.

## Commits

A commit closes each stage of a step: its claim, the built step, and each check of it. The helper stops until the commit is made and prints the `git` lines to run. The table is in [code/shared/README.md](../shared/README.md#the-commit-gates).
