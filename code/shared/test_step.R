# Tests for the step helper. Builds a toy chunk in a temporary folder and tries each rule on it.
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 26 November 2026.
# Run from the repo root: Rscript code/shared/test_step.R
# It stops with an error if any test fails. Nothing in the repo is touched.

helper <- normalizePath('code/shared/step.R')
root <- file.path(tempdir(), 'step_test'); unlink(root, recursive = TRUE)
dir.create(file.path(root, 'code/toy'), recursive = TRUE)
old_wd <- setwd(root)
source(helper)

results <- list()
test <- function(name, ok) { results[[name]] <<- isTRUE(ok); message(if (isTRUE(ok)) 'ok    ' else 'FAIL  ', name) }
fails_with <- function(expr, pattern) { msg <- tryCatch({ force(expr); '' }, error = function(e) conditionMessage(e)); grepl(pattern, msg) }
run <- function(script) suppressMessages(source(script, local = new.env()))
write_script <- function(name, lines) writeLines(c(sprintf("source('%s')", helper), lines), file.path('code/toy', name))
record <- function(id) jsonlite::read_json(file.path('docs/chunks/toy/steps', id, 'record.json'))

yml <- function(extra = '') writeLines(c(
  'chunk: toy', 'steps:',
  '  - {id: a, title: Make a table, kind: prep, depends_on: [], script: code/toy/a.R}',
  '  - {id: b, title: Use the table, kind: analysis, claim: The sum is 6, expect: Exactly 6, wrong_if: Any other number, depends_on: [a], script: code/toy/b.R}',
  '  - {id: c, title: No claim, kind: analysis, depends_on: [], script: code/toy/c.R}',
  '  - {id: d, title: Reads without declaring, kind: prep, depends_on: [], script: code/toy/d.R}',
  '  - {id: e, title: Writes over a, kind: prep, depends_on: [], script: code/toy/e.R}',
  '  - {id: f, title: Hidden reads, kind: prep, depends_on: [], script: code/toy/f.R}',
  '  - {id: g, title: Sources a step, kind: prep, depends_on: [], script: code/toy/g.R}',
  '  - {id: h, title: Declares a step it never reads, kind: prep, depends_on: [a], script: code/toy/h.R}',
  '  - {id: l1, title: Mentions paths without opening them, kind: prep, depends_on: [], script: code/toy/l1.R}',
  '  - {id: l2, title: Declares over two lines, kind: prep, depends_on: [], script: code/toy/l2.R}',
  '  - {id: l3, title: An excused line, kind: prep, depends_on: [], script: code/toy/l3.R}',
  '  - {id: l4, title: A bare source, kind: prep, depends_on: [], script: code/toy/l4.R}',
  extra), 'code/toy/steps.yml')
yml()

writeLines('double_it <- function(x) 2 * x', 'code/toy/functions.R')
write_script('a.R', c("step_start('a', 'toy')", "step_code('code/toy/functions.R')",
                      "step_write(data.frame(x = 1:3, y = double_it(1:3)), 'table.csv')",
                      "step_write(list(n = 3), 'object.rds')",
                      "step_check('Three rows', TRUE)", "step_finish()"))
write_script('b.R', c("step_start('b', 'toy')", "t <- step_read('a', 'table')", "o <- step_read('a', 'object.rds')",
                      "step_check('Sum of x is 6', sum(t$x) == 6, value = sum(t$x))",
                      "step_check_equal('Same table again', t, data.frame(x = 1:3, y = c(2, 4, 6)))",
                      "step_note('Rows read', nrow(t))", "step_finish()"))
write_script('c.R', c("step_start('c', 'toy')", "step_finish()"))
write_script('d.R', c("step_start('d', 'toy')", "t <- step_read('a', 'table')", "step_finish()"))
write_script('e.R', c("step_start('e', 'toy')", "step_write(data.frame(z = 1), 'table.csv')", "step_finish()"))
write_script('f.R', c("step_start('f', 'toy')", "x <- readLines('code/toy/functions.R')", "step_finish()"))
write_script('g.R', c("step_start('g', 'toy')", "step_code('code/toy/a.R')", "step_finish()"))
write_script('h.R', c("step_start('h', 'toy')", "step_finish()"))

# 1. A plain run
run('code/toy/a.R'); ra <- record('a')
test('A step writes a record with its code, outputs and checks',
     length(ra$code) == 2 && length(ra$outputs) == 2 && all(vapply(ra$checks, function(k) k$pass, logical(1))))
test('csv goes to outputs/ and rds to local/', file.exists('docs/chunks/toy/outputs/table.csv') && file.exists('local/toy/handoff/a/object.rds'))
test('Row and column counts are recorded', ra$outputs[[1]]$rows == 3 && ra$outputs[[1]]$cols == 2)

# 2. Reading from upstream
run('code/toy/b.R'); rb <- record('b')
test('A downstream step records which step each input came from', all(vapply(rb$inputs, function(i) identical(i$from_step, 'a'), logical(1))) && length(rb$inputs) == 2)
test('Its input hash is the upstream output hash', rb$inputs[[1]]$md5 == ra$outputs[[1]]$md5)
test('Notes and check values are recorded', rb$notes[['Rows read']] == 3 && rb$checks[[1]]$value == 6)

# 3. Nothing changed: the record stays byte for byte
before <- readLines('docs/chunks/toy/steps/b/record.json'); Sys.sleep(1.1); run('code/toy/b.R')
test('A rerun with nothing changed leaves the record as it was', identical(before, readLines('docs/chunks/toy/steps/b/record.json')))

# 4. The rules that stop a step
write_script('zz.R', "step_start('zz', 'toy')")
test('No entry in steps.yml: refused', fails_with(run('code/toy/zz.R'), 'has no entry'))
test('Analysis step with no claim: refused', fails_with(run('code/toy/c.R'), 'no claim, expect, wrong_if'))
test('Reading from a step not in depends_on: refused', fails_with(run('code/toy/d.R'), 'not in depends_on'))
test('Two steps writing the same output: refused', fails_with(run('code/toy/e.R'), 'already written by step a'))
test('Sourcing another step\'s script: refused', fails_with(run('code/toy/g.R'), 'is a step\'s script'))
test('An undeclared file read fails its check', fails_with(run('code/toy/f.R'), 'No file read or written without being declared') && !record('f')$checks[[2]]$pass)
test('A declared dependency that is never read fails its check', fails_with(run('code/toy/h.R'), 'Reads only from the steps it declares'))

# 4b. The check for undeclared files reads the code, not the text
write_script('l1.R', c("step_start('l1', 'toy')", "# this comment mentions source('code/toy/a.R')", "x <- 'see the file in code/toy/'", "step_finish()"))
write_script('l2.R', c("step_start('l2', 'toy')", "p <- step_input(", "  'code/toy/functions.R')", "step_finish()"))
write_script('l3.R', c("step_start('l3', 'toy')", "x <- 'local/toy/label.csv'  # undeclared-ok: only a label", "step_finish()"))
write_script('l4.R', c("step_start('l4', 'toy')", "source('code/toy/functions.R')", "step_finish()"))
test('A path in a comment or inside a sentence is not flagged', !fails_with(run('code/toy/l1.R'), '.'))
test('A declaration split over two lines is not flagged', !fails_with(run('code/toy/l2.R'), '.') && record('l2')$inputs[[1]]$path == 'code/toy/functions.R')
test('A line marked undeclared-ok passes and is listed in the record', !fails_with(run('code/toy/l3.R'), '.') && grepl('only a label', record('l3')$notes[[1]]))
test('A bare source() fails its check', fails_with(run('code/toy/l4.R'), 'No file read or written without being declared'))

# 5. Stale and failing upstream steps stop the next step
writeLines('double_it <- function(x) 2 * x  # edited', 'code/toy/functions.R')
test('Upstream code changed: state is stale', 'code/toy/functions.R' %in% step_state('toy', 'a')$stale)
test('Upstream code changed: downstream refused', fails_with(run('code/toy/b.R'), 'upstream step a is stale'))
test('The refused step keeps its earlier record', file.exists('docs/chunks/toy/steps/b/record.json'))
run('code/toy/a.R')
test('Rerunning upstream clears it', !length(step_state('toy', 'a')$stale) && !fails_with(run('code/toy/b.R'), '.'))
write_script('a.R', c("step_start('a', 'toy')", "step_code('code/toy/functions.R')",
                      "step_write(data.frame(x = 1:3, y = double_it(1:3)), 'table.csv')", "step_write(list(n = 3), 'object.rds')",
                      "step_check('Four rows', FALSE, detail = 'there are three')", "step_finish()"))
test('A failed check stops the script', fails_with(run('code/toy/a.R'), '1 check\\(s\\) failed: Four rows'))
test('The failure is in the record', 'Four rows' %in% step_state('toy', 'a')$failed)
test('A failed upstream step stops the next step', fails_with(run('code/toy/b.R'), 'upstream step a has failed checks'))

# 6. A crash leaves no record
write_script('a.R', c("step_start('a', 'toy')", "stop('crashed')"))
test('A crash leaves no record standing', fails_with(run('code/toy/a.R'), 'crashed') && !file.exists('docs/chunks/toy/steps/a/record.json'))
rm(list = ls(step_env), envir = step_env)

# 7. The plan itself
yml('  - {id: i, title: Circle, kind: prep, depends_on: [j], script: code/toy/i.R}\n  - {id: j, title: Circle, kind: prep, depends_on: [i], script: code/toy/j.R}')
test('Steps that depend on each other in a circle: refused', fails_with(step_plan('toy'), 'in a circle'))
yml('  - {id: k, title: Unknown upstream, kind: prep, depends_on: [nope], script: code/toy/k.R}')
test('A dependency that is not a step: refused', fails_with(step_plan('toy'), 'not in code/toy/steps.yml'))
yml(); test('Run order puts a step after what it depends on', which(step_plan('toy')$order == 'a') < which(step_plan('toy')$order == 'b'))

# 7b. Whether a file can be kept in the repo: its licence, and GitHub's size limits
ogl <- step_commit_advice(2e6, 'OGL-UK-3.0')
test('A small file under the Open Government Licence can be kept in the repo', isTRUE(ogl$ok))
test('The advice says what the licence asks for', grepl('Acknowledge the source', ogl$condition))
test('A file whose licence hasn\'t been found can\'t', !step_commit_advice(2e6, 'unknown')$ok)
test('Nor one under a licence the helper doesn\'t know', { a <- step_commit_advice(2e6, 'made-up'); !a$ok && grepl('isn.t one the helper knows', a$why) })
test('Nor safeguarded data', !step_commit_advice(2e6, 'safeguarded')$ok)
test('Nor a file over GitHub\'s limit of 100 MiB, whatever its licence', { a <- step_commit_advice(101 * 1024^2, 'CC0-1.0'); !a$ok && grepl('100 MiB', a$why) })
test('A file between 50 and 100 MiB can, with a warning', { a <- step_commit_advice(60 * 1024^2, 'CC0-1.0'); a$ok && grepl('50 MiB', a$warning) })
test('A small file has no warning', is.null(ogl$warning))

# 7c. Downloads. The "site" is a folder, reached with file:// links, so the tests need no network
dir.create('web'); writeBin(c(charToRaw('PK'), as.raw(1:20)), 'web/open.xlsx'); writeLines('<html>Too many requests</html>', 'web/blocked.xlsx')
web <- function(f) paste0('file://', normalizePath(file.path('web', f)))
good_md5 <- unname(tools::md5sum('web/open.xlsx'))
yml(paste(sep = '\n',
  '  - {id: dl1, title: Fetch two files, kind: prep, depends_on: [], script: code/toy/dl1.R}',
  '  - {id: dl2, title: Fetch a page that is not the file, kind: prep, depends_on: [], script: code/toy/dl2.R}',
  '  - {id: dl3, title: Fetch a file that has changed, kind: prep, depends_on: [], script: code/toy/dl3.R}'))
write_script('dl1.R', c("step_start('dl1', 'toy')",
  sprintf("p <- step_download('%s', 'open.xlsx', licence = 'OGL-UK-3.0', seen_at = 'https://example.org/terms', kind = 'xlsx', md5 = '%s')", web('open.xlsx'), good_md5),
  sprintf("q <- step_download('%s', 'closed.xlsx', kind = 'xlsx')", web('open.xlsx')),
  sprintf("r <- step_download('%s', 'held_back.xlsx', licence = 'CC0-1.0', commit = FALSE)", web('open.xlsx')),
  "step_note('First path', p)", "step_finish()"))
write_script('dl2.R', c("step_start('dl2', 'toy')", sprintf("p <- step_download('%s', 'blocked.xlsx', licence = 'OGL-UK-3.0', kind = 'xlsx')", web('blocked.xlsx')), "step_finish()"))
write_script('dl3.R', c("step_start('dl3', 'toy')", sprintf("p <- step_download('%s', 'changed.xlsx', licence = 'OGL-UK-3.0', md5 = '00000000000000000000000000000000')", web('open.xlsx')), "step_finish()"))
suppressMessages(run('code/toy/dl1.R')); rd <- record('dl1')
by_name <- function(n) Filter(function(i) basename(i$path) == n, rd$inputs)[[1]]
test('A download that can be kept goes to data/<chunk>/', file.exists('data/toy/open.xlsx') && isTRUE(by_name('open.xlsx')$in_repo) && rd$notes[['First path']] == 'data/toy/open.xlsx')
test('One with no licence found goes to local/<chunk>/raw/, and the record says why',
     file.exists('local/toy/raw/closed.xlsx') && identical(by_name('closed.xlsx')$in_repo, FALSE) && grepl('licence not found yet', by_name('closed.xlsx')$in_repo_why))
test('One the step holds back stays out too', file.exists('local/toy/raw/held_back.xlsx') && grepl('asks for it not to be', by_name('held_back.xlsx')$in_repo_why))
test('The record holds the link, the date, the size, the licence and where the licence was seen', {
  i <- by_name('open.xlsx'); grepl('^file://', i$url) && i$fetched == format(Sys.Date()) && i$bytes == 22 && i$licence == 'OGL-UK-3.0' && i$licence_seen_at == 'https://example.org/terms' })
test('The record\'s notes say what was kept in and out, and what keeping asks for',
     grepl('^1, ', rd$notes[['Downloads kept in the repo']]) && length(rd$notes[['Downloads kept out of the repo']]) == 2 && grepl('Acknowledge', rd$notes[['What keeping them asks for']]))
test('A download with no md5 given is listed', identical(sort(unlist(rd$notes[['Downloads with no md5 to check against']])), c('closed.xlsx', 'held_back.xlsx')))
test('A matching md5 passes its check', any(vapply(rd$checks, function(k) k$name == 'open.xlsx is the file expected' && k$pass, logical(1))))
test('A page that isn\'t the file is refused, and nothing is left behind', fails_with(run('code/toy/dl2.R'), 'is not a xlsx file') && !file.exists('local/toy/raw/blocked.xlsx') && !file.exists('data/toy/blocked.xlsx'))
test('A file whose md5 isn\'t the one expected fails its check', fails_with(suppressMessages(run('code/toy/dl3.R')), 'changed.xlsx is the file expected'))
before <- readLines('docs/chunks/toy/steps/dl1/record.json'); unlink('web/open.xlsx')
test('A file already fetched isn\'t fetched again, and the record stays as it was',
     !fails_with(suppressMessages(run('code/toy/dl1.R')), '.') && identical(before, readLines('docs/chunks/toy/steps/dl1/record.json')))
test('A changed download makes the step stale', { cat('x', file = 'data/toy/open.xlsx', append = TRUE); 'data/toy/open.xlsx' %in% step_state('toy', 'dl1')$stale })

# 7d. A check that is waiting for a person's part: the entry and the step must agree
yml(paste(sep = '\n',
  '  - {id: w1, title: Waits and says so, kind: prep, depends_on: [], script: code/toy/w1.R, waiting_for: [Cells to be typed by a person]}',
  '  - {id: w2, title: Waits without saying so, kind: prep, depends_on: [], script: code/toy/w2.R}',
  '  - {id: w3, title: Says so but does not wait, kind: prep, depends_on: [], script: code/toy/w3.R, waiting_for: [Cells to be typed by a person]}',
  '  - {id: w4, title: Reads from the waiting step, kind: prep, depends_on: [w1], script: code/toy/w4.R}'))
write_script('w1.R', c("step_start('w1', 'toy')", "step_waiting('The typed cells match the workbook')", "step_write(data.frame(x = 1), 'waited.csv')", "step_finish()"))
write_script('w2.R', c("step_start('w2', 'toy')", "step_waiting('The typed cells match the workbook')", "step_finish()"))
write_script('w3.R', c("step_start('w3', 'toy')", "step_finish()"))
write_script('w4.R', c("step_start('w4', 'toy')", "t <- step_read('w1', 'waited')", "step_finish()"))
test('A step waiting for a person runs, and its record says what it waits for',
     !fails_with(suppressMessages(run('code/toy/w1.R')), '.') && identical(unlist(record('w1')$waiting), 'The typed cells match the workbook'))
test('A waiting step does not stop the next step', !fails_with(suppressMessages(run('code/toy/w4.R')), '.'))
test('A step that waits when its entry doesn\'t say so fails a check', fails_with(suppressMessages(run('code/toy/w2.R')), 'agree on whether a person'))
test('An entry that says waiting when the step isn\'t fails a check', fails_with(suppressMessages(run('code/toy/w3.R')), 'agree on whether a person'))
test('A step with nothing waiting has no such check', !any(grepl('person', vapply(record('dl1')$checks, function(k) k$name, character(1)))))
yml()

test('Outside a git repo the commit gates are off, and the steps above still ran', !step_in_git() && !step_commits_on())
setwd(old_wd); unlink(root, recursive = TRUE)

# 8. The commit gates, tried in a git repo of their own
if (nzchar(Sys.which('git'))) {
  root <- file.path(tempdir(), 'step_test_git'); unlink(root, recursive = TRUE)
  dir.create(file.path(root, 'code/toy'), recursive = TRUE); setwd(root)
  git <- function(...) system2('git', c('-c', 'user.name=test', '-c', 'user.email=test@example.com', '-c', 'commit.gpgsign=false', ...), stdout = FALSE, stderr = FALSE)
  commit <- function(paths = '-A') { git('add', paths); git('commit', '-q', '-m', 'test') }
  git('init', '-q')
  gyml <- function(claim = 'The sum is 6', extra = NULL) writeLines(c(
    'chunk: toy', 'steps:',
    '  - {id: p, title: Make a table, kind: prep, depends_on: [], script: code/toy/p.R}',
    sprintf('  - {id: q, title: Use it, kind: analysis, claim: %s, expect: Exactly 6, wrong_if: Any other number, depends_on: [p], script: code/toy/q.R}', claim),
    extra), 'code/toy/steps.yml')
  gyml()
  write_script('p.R', c("step_start('p', 'toy')", "step_write(data.frame(x = 1:3), 'table.csv')", "step_finish()"))
  write_script('q.R', c("step_start('q', 'toy')", "t <- step_read('p', 'table')", "step_check('Sum is 6', sum(t$x) == 6)", "step_finish()"))

  test('In a git repo the commit gates are on', step_commits_on())
  test('A prep step with nothing upstream runs before any commit', !fails_with(run('code/toy/p.R'), '.'))
  test('An analysis step whose claim isn\'t committed: refused', fails_with(run('code/toy/q.R'), 'claim, as it stands in steps.yml, has not been committed'))
  commit('code/toy/steps.yml')
  test('Claim committed, upstream step not: refused, with the git command', fails_with(run('code/toy/q.R'), 'upstream step p has changes that aren.t committed.*git add .*code/toy/p.R'))
  commit()
  test('Claim and upstream step committed: runs', !fails_with(run('code/toy/q.R'), '.'))
  test('The record says the claim came before the script', isTRUE(record('q')$claim$committed_before_script) && !isTRUE(record('q')$claim$changed_after_script))
  test('step_check_commits() stops while a stage is waiting', fails_with(suppressMessages(step_check_commits('toy')), '1 stage\\(s\\) waiting for a commit'))
  commit()
  test('step_check_commits() passes once everything is committed', isTRUE(suppressMessages(step_check_commits('toy'))))
  test('Rerunning a committed step leaves it committed', { run('code/toy/p.R'); run('code/toy/q.R'); isTRUE(suppressMessages(step_check_commits('toy'))) })
  test('A committed step with a changed file is no longer committed', { cat('\n', file = 'code/toy/q.R', append = TRUE); !step_commit_state('toy', 'q')$ok })
  commit(); run('code/toy/q.R'); commit()

  # a claim reworded after its script is in git: allowed, and flagged
  gyml(claim = 'The sum is six')
  test('A reworded claim must be committed again before the step runs', fails_with(run('code/toy/q.R'), 'has not been committed'))
  commit(); run('code/toy/q.R')
  test('A claim reworded after its script was committed is flagged in the record', isTRUE(record('q')$claim$changed_after_script))
  commit()

  # a claim and its script committed together: the history can't show which came first
  gyml(claim = 'The sum is six', extra = '  - {id: r, title: Together, kind: analysis, claim: One is one, expect: Yes, wrong_if: No, depends_on: [], script: code/toy/r.R}')
  write_script('r.R', c("step_start('r', 'toy')", "step_finish()"))
  commit()
  test('A claim committed in the same commit as its script: refused', fails_with(run('code/toy/r.R'), 'in or before the commit that added its claim'))

  # the gates can be turned off, and the record says so
  options(step.commits = FALSE); ok <- !fails_with(run('code/toy/r.R'), '.'); options(step.commits = NULL)
  test('With options(step.commits = FALSE) the step runs, and its record says the gates were off', ok && identical(record('r')$run$commit_gates, FALSE))

  # a download kept in the repo is one of the files a commit has to hold
  dir.create('web'); writeBin(c(charToRaw('PK'), as.raw(1:20)), 'web/open.xlsx')
  writeLines(c('chunk: toy', 'steps:', '  - {id: s, title: Fetch a file, kind: prep, depends_on: [], script: code/toy/s.R}'), 'code/toy/steps.yml')
  write_script('s.R', c("step_start('s', 'toy')",
    sprintf("p <- step_download('%s', 'open.xlsx', licence = 'OGL-UK-3.0')", paste0('file://', normalizePath('web/open.xlsx'))), "step_finish()"))
  suppressMessages(run('code/toy/s.R'))
  test('A download kept in the repo is one of the files to commit', 'data/toy/open.xlsx' %in% step_commit_state('toy', 's')$add)
  commit()
  test('Once it is committed, so is the step', step_commit_state('toy', 's')$ok)
  test('The size of the repo\'s history can be read', is.numeric(step_repo_bytes()) && !is.na(step_repo_bytes()))
  setwd(old_wd); unlink(root, recursive = TRUE)
} else message('git not found: the commit gates were not tested')

n_fail <- sum(!unlist(results))
message(length(results) - n_fail, ' of ', length(results), ' tests passed')
if (n_fail) stop(n_fail, ' test(s) failed: ', paste(names(results)[!unlist(results)], collapse = '; '), call. = FALSE)
