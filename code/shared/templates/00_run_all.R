# Run every step of the {{chunk}} chunk in order, then render its two pages.
# Made by code/shared/new_chunk.R on {{date}}.
# Run from the repo root: Rscript code/{{chunk}}/00_run_all.R
#
# The order comes from steps.yml: a step runs after everything it depends on. It stops at the first step
# with a failed check. options(steps.render = FALSE) skips the rendering.

source('code/shared/step.R')
step_run_all('{{chunk}}')

if (!identical(getOption('steps.render'), FALSE)) {
  for (page in c('steps.qmd', 'index.qmd')) {
    status <- system2('quarto', c('render', file.path('docs/chunks/{{chunk}}', page)))
    if (status != 0) stop('Rendering ', page, ' failed')
  }
}
