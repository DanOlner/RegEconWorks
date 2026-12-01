# Can a file be kept in the repo?
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 27 November 2026.
# Run from the repo root:
#   Rscript code/shared/can_commit.R                          the licences the helper knows
#   Rscript code/shared/can_commit.R <licence> <file> ...     can these files be committed under that licence?
# For example:
#   Rscript code/shared/can_commit.R OGL-UK-3.0 local/abs_raw/*.xlsx
#
# Two tests decide it: does the licence let a copy be passed on, and is the file within GitHub's limit of
# 100 MiB for one file? It is step_commit_advice() in code/shared/step.R, which step_download() uses for every
# file a step fetches. The licence list is a rule of thumb, not legal advice: the licence statement on the
# source's own site decides.

source('code/shared/step.R')
args <- commandArgs(trailingOnly = TRUE)
lic <- step_licences()

if (!length(args)) {
  cat('Licences the helper knows. Give one of these ids, then the files.\n\n')
  for (i in seq_len(nrow(lic))) cat(sprintf('%-13s %s\n%-13s %s: %s.\n\n', lic$id[i], lic$name[i], '', if (lic$commit[i]) 'Can be kept in a repo' else 'Can\'t be kept in a repo', lic$condition[i]))
  quit(save = 'no')
}

licence <- args[1]; files <- args[-1]
if (!length(files)) stop('Give the files after the licence, for example: Rscript code/shared/can_commit.R OGL-UK-3.0 some_file.xlsx', call. = FALSE)
up <- function(s) paste0(toupper(substr(s, 1, 1)), substring(s, 2))
kept <- 0; asks <- character()
for (f in files) {
  if (!file.exists(f)) { cat(sprintf('%s\n  No such file.\n', f)); next }
  a <- step_commit_advice(file.size(f), licence)
  cat(sprintf('%s (%s)\n  %s: %s.\n', f, step_size(file.size(f)), if (a$ok) 'Yes' else 'No', a$why))
  if (!is.null(a$warning)) cat('  ', a$warning, '.\n', sep = '')
  if (a$ok) { kept <- kept + file.size(f); asks <- union(asks, a$condition) }
}
if (kept > 0) {
  repo <- step_repo_bytes()
  cat(sprintf('\nThe files that can be kept come to %s.', step_size(kept)))
  if (!is.na(repo)) cat(sprintf(' The repo\'s history is %s%s. GitHub suggests staying under 1 GB.', step_size(repo),
                                if (repo + kept > step_limits$repo) ', so these would take it over' else ''))
  cat('\nKeeping them asks for this: ', paste(asks, collapse = ' '), '\n', sep = '')
}
