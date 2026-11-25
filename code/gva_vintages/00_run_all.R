# Run the whole gva_vintages pipeline, from downloads to the rendered report
#
# Each script runs in its own R session, in order, from the project root. Downloads are kept in local/gva_vintages/
# and reused; set REFRESH <- TRUE to rerun everything that's cached with cached() as well (downloads are still
# reused; delete files in local/gva_vintages/ to fetch them again). Stops at the first script that fails.
# Then renders the reports to HTML beside their .qmd files: gva_vintages_firstlook.qmd (the main report) and
# gva_vintages_lag_illusion.qmd (the working note on the one-year lag).
# Run from the project root:  Rscript code/gva_vintages/00_run_all.R
REFRESH <- FALSE

scripts <- c('01_download.R', '02_read_all.R', '03_bres.R', '04_case_checks.R', '05_corrections.R', '06_geography.R',
             '07_real_terms_test.R', '08_series.R', '09_documents.R', '10_revisions.R', '11_jobs_lag.R', '12_lag_illusion.R',
             '13_within_edition.R', '14_candidates.R', '15_cases.R', '16_spread.R')
log_dir <- 'local/gva_vintages/logs'
dir.create(log_dir, recursive = TRUE, showWarnings = FALSE)

for (s in scripts) {
  t0 <- Sys.time()
  log <- file.path(log_dir, sub('\\.R$', '.log', s))
  args <- if (REFRESH) c('-e', shQuote(sprintf("options(gv.refresh = TRUE); source('code/gva_vintages/%s')", s))) else file.path('code/gva_vintages', s)
  status <- system2('Rscript', args, stdout = log, stderr = log)
  cat(sprintf('%-20s %s (%.1f min, log: %s)\n', s, if (status == 0) 'done' else 'FAILED', as.numeric(Sys.time() - t0, units = 'mins'), log))
  if (status != 0) stop(s, ' failed; see ', log)
}

# The reports: Quarto renders each beside its .qmd
for (report in c('docs/chunks/gva_vintages/gva_vintages_firstlook.qmd', 'docs/chunks/gva_vintages/gva_vintages_lag_illusion.qmd')) {
  status <- system2('quarto', c('render', report))
  if (status != 0) stop('Rendering ', report, ' failed')
  cat('Rendered', sub('\\.qmd$', '.html', report), '\n')
}
