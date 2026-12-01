# Start a chunk that is built as steps.
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 27 November 2026.
# Run from the repo root:
#   Rscript code/shared/new_chunk.R <chunk> "<Title>" ["<who drafted it>"]
# For example:
#   Rscript code/shared/new_chunk.R my_chunk "My chunk, step by step" "Drafted by Claude Code (Claude Fable 5.2) for Dan Olner"
#
# It writes the chunk's starting files from the templates in code/shared/templates/, and adds an entry to
# chunks.yml. It never writes over a file that is already there: it stops and names it.
#
#   code/<chunk>/steps.yml, 00_run_all.R, README.md
#   docs/chunks/<chunk>/index.qmd, steps.qmd, <chunk>_plan.md
#
# The places marked TO WRITE in those files are for a person or an AI session to fill in.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2 || length(args) > 3) stop('Give a chunk name and a title, for example: Rscript code/shared/new_chunk.R my_chunk "My chunk, step by step"', call. = FALSE)
chunk <- args[1]; title <- args[2]; author <- if (length(args) == 3) args[3] else 'TO WRITE: who drafted this'
if (!grepl('^[A-Za-z0-9_]+$', chunk)) stop('The chunk name can hold only letters, numbers and underscores: ', chunk, call. = FALSE)
templates <- 'code/shared/templates'
if (!dir.exists(templates)) stop('Run this from the repo root: ', templates, ' isn\'t here', call. = FALSE)

git <- function(...) tryCatch(suppressWarnings(system2('git', c(...), stdout = TRUE, stderr = FALSE)), error = function(e) character())
repo <- git('remote', 'get-url', 'origin')
repo <- if (length(repo) == 1) sub('\\.git$', '', sub('^git@([^:]+):', 'https://\\1/', repo)) else 'TO WRITE: the repo link'
branch <- git('branch', '--show-current'); branch <- if (length(branch) == 1 && nzchar(branch)) branch else 'master'
today <- Sys.Date()
fill <- c(chunk = chunk, title = title, author = author, repo = repo, branch = branch, date = format(today),
          date_long = trimws(format(today, '%e %B %Y')))

targets <- c('steps.yml'    = file.path('code', chunk, 'steps.yml'),
             '00_run_all.R' = file.path('code', chunk, '00_run_all.R'),
             'README.md'    = file.path('code', chunk, 'README.md'),
             'index.qmd'    = file.path('docs/chunks', chunk, 'index.qmd'),
             'steps.qmd'    = file.path('docs/chunks', chunk, 'steps.qmd'),
             'plan.md'      = file.path('docs/chunks', chunk, paste0(chunk, '_plan.md')))
there <- targets[file.exists(targets)]
if (length(there)) stop('Already there, and not written over: ', paste(there, collapse = ', '), call. = FALSE)

for (t in names(targets)) {
  text <- readLines(file.path(templates, t), warn = FALSE)
  for (k in names(fill)) text <- gsub(paste0('{{', k, '}}'), fill[[k]], text, fixed = TRUE)
  dir.create(dirname(targets[[t]]), recursive = TRUE, showWarnings = FALSE)
  writeLines(text, targets[[t]])
  message('wrote  ', targets[[t]])
}

# The chunk's entry in chunks.yml, unless it has one
if (file.exists('chunks.yml')) {
  manifest <- readLines('chunks.yml', warn = FALSE)
  if (any(grepl(paste0('code/', chunk, '/'), manifest, fixed = TRUE))) message('chunks.yml already has an entry for ', chunk)
  else {
    writeLines(c(manifest, '', sprintf('- name: "%s"', title), sprintf('  slug: %s', gsub('_', '-', chunk)), '  status: draft          # draft | stable | superseded',
                 sprintf('  canonical_url:         # docs/chunks/%s/ on GitHub Pages', chunk), '  doi:', '  built_as_steps: true', '  dependencies:',
                 sprintf('    - code/%s/', chunk), '    - code/shared/', '  paper_section:', '  feedback_from: []'), 'chunks.yml')
    message('added  an entry to chunks.yml')
  }
}

message('\nNext: write the first entries in ', targets[['steps.yml']], ', fill in the places marked TO WRITE, and render the pages:\n',
        '  bash scripts/build-site.sh ', chunk)
