# Run every step of the uncertainty_from_the_ABS_steps chunk in order, then render its two pages.
# Made by code/shared/new_chunk.R on 2026-11-27.
# Run from the repo root: Rscript code/uncertainty_from_the_ABS_steps/00_run_all.R
#
# The order comes from steps.yml: a step runs after everything it depends on. It stops at the first step
# with a failed check. options(steps.render = FALSE) skips the rendering.

source('code/shared/step.R')
step_run_all('uncertainty_from_the_ABS_steps')

if (!identical(getOption('steps.render'), FALSE)) {
  for (page in c('steps.qmd', 'index.qmd')) {
    status <- system2('quarto', c('render', file.path('docs/chunks/uncertainty_from_the_ABS_steps', page)))
    if (status != 0) stop('Rendering ', page, ' failed')
  }
}
