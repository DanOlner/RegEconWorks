# Has every stage of every step in a chunk been committed?
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 26 November 2026.
# Run from the repo root: Rscript code/shared/check_commits.R <chunk>
#
# Prints where each step stands. If anything is waiting for a commit it stops with an error and prints the
# git commands to run. The three points it checks are listed at the top of code/shared/step.R.

source('code/shared/step.R')
chunk <- commandArgs(trailingOnly = TRUE)
if (length(chunk) != 1) stop('Give one chunk, for example: Rscript code/shared/check_commits.R my_chunk', call. = FALSE)
step_check_commits(chunk)
