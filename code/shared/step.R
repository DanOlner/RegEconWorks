# The step helper: every step script in a chunk calls it.
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 26 November 2026, in the whole_economy_thinking repo.
# Copied here from that repo's commit cbe0636 on 27 November 2026. This copy is now the prototype: the changes
# made here are listed in code/shared/README.md. The plan is llm_output/steps_system_and_abs_lq_plan.md, and
# the plan it grew from is llm_output/checkable_code_pathway_plan.md in whole_economy_thinking.
#
# A step is one script with one job. Its entry in code/<chunk>/steps.yml says what it's for and which steps
# it depends on. The script declares what it reads and writes through the functions below, and records each
# check as a pass or a fail. step_finish() writes the facts to docs/chunks/<chunk>/steps/<id>/record.json.
#
#   step_start(id, chunk)            begin; refuses if an upstream step is missing, failing or stale
#   step_code(path)                  source a file of functions, and record it as code this step depends on
#   step_input(path)                 declare a file from outside the chunk's steps (another chunk's output, a table typed by hand)
#   step_download(url, name)         fetch a file from the web once and declare it; says whether it can be kept in the repo
#   step_commit_advice(bytes, lic)   can a file of this size, under this licence, be kept in the repo?
#   step_read(from, name)            read an output of an upstream step
#   step_write(x, name)              write a table or object (csv to outputs/, rds to local/<chunk>/handoff/)
#   step_file(name, where)           a path for any other file the step writes itself (a picture, say)
#   step_figure(plot, alt)           save a ggplot as the step's picture
#   step_check(name, pass, detail)   record a check
#   step_check_equal(name, x, ref)   record whether two tables match, within a tolerance
#   step_note(name, value)           record a small fact, such as a count
#   step_waiting(what)               say that a check is waiting for a person's part; the entry's waiting_for must say so too
#   step_finish()                    write the record; stops with an error if any check failed
#   step_check_commits(chunk)        has every stage been committed? Stops with an error, and the git commands, if not
#
# The commit gates. When the folder is a git repo, the helper stops at three points until a commit has been made:
#   1. an analysis step won't run until its claim is committed, and the claim must be in the history before its script;
#   2. a step won't run until every step it reads from is committed: script, functions, record, outputs and entry;
#   3. a check by a person or an agent counts only for a committed step (the page and step_check_commits() apply this).
# options(step.commits = FALSE) turns the gates off; the record says so.
#
# Run from the repo root. Needs yaml and jsonlite; readr for csv; ggplot2 only for step_figure().

step_env <- new.env()

# ---- Paths ----
step_dirs <- function(chunk) list(
  yml     = file.path('code', chunk, 'steps.yml'),
  outputs = file.path('docs/chunks', chunk, 'outputs'),
  steps   = file.path('docs/chunks', chunk, 'steps'),
  local   = file.path('local', chunk, 'handoff'),
  data    = file.path('data', chunk),            # downloads that can be kept in the repo
  raw     = file.path('local', chunk, 'raw'))    # downloads that can't
step_record_path <- function(chunk, id) file.path(step_dirs(chunk)$steps, id, 'record.json')

# md5 of a file, or of a folder's files taken together (all of them, or those matching a pattern). NA if it isn't there.
step_md5 <- function(path, pattern = NULL) {
  vapply(path, function(p) {
    if (dir.exists(p)) {
      f <- sort(list.files(p, pattern = pattern, recursive = TRUE))
      if (!length(f)) return(NA_character_)
      tmp <- tempfile(); on.exit(unlink(tmp))
      writeLines(paste(f, tools::md5sum(file.path(p, f))), tmp)
      unname(tools::md5sum(tmp))
    } else if (file.exists(p)) unname(tools::md5sum(p)) else NA_character_
  }, character(1), USE.NAMES = FALSE)
}

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

# ---- The plan: steps.yml ----
# Returns the file's contents with the steps named by id, and checks ids, dependencies and cycles.
step_plan <- function(chunk) {
  yml <- step_dirs(chunk)$yml
  if (!file.exists(yml)) stop('No steps.yml for this chunk: ', yml, call. = FALSE)
  plan <- yaml::read_yaml(yml)
  ids <- vapply(plan$steps, function(s) s$id %||% NA_character_, character(1))
  if (anyNA(ids)) stop('A step in ', yml, ' has no id', call. = FALSE)
  if (anyDuplicated(ids)) stop('Duplicate step ids in ', yml, ': ', paste(unique(ids[duplicated(ids)]), collapse = ', '), call. = FALSE)
  names(plan$steps) <- ids
  for (s in plan$steps) {
    bad <- setdiff(unlist(s$depends_on), ids)
    if (length(bad)) stop('Step ', s$id, ' depends on a step that is not in ', yml, ': ', paste(bad, collapse = ', '), call. = FALSE)
  }
  plan$order <- step_order(plan$steps)
  plan
}

# Run order: a step comes after everything it depends on. Ties keep the order of the file.
step_order <- function(steps) {
  ids <- names(steps); done <- character()
  while (length(done) < length(ids)) {
    ready <- Filter(function(i) !(i %in% done) && all(unlist(steps[[i]]$depends_on) %in% done), ids)
    if (!length(ready)) stop('The steps depend on each other in a circle: ', paste(setdiff(ids, done), collapse = ', '), call. = FALSE)
    done <- c(done, ready[1])
  }
  done
}

# ---- Records ----
step_load_record <- function(chunk, id) {
  p <- step_record_path(chunk, id)
  if (!file.exists(p)) return(NULL)
  jsonlite::read_json(p, simplifyVector = FALSE)
}

# Where a step stands, from its record and the files as they are now.
#   record   is there a record?
#   failed   names of the checks that failed
#   stale    code or inputs that have changed since the record was made (paths)
#   moved    outputs that differ from the record (paths); outputs that aren't on this machine are 'absent'
step_state <- function(chunk, id) {
  rec <- step_load_record(chunk, id)
  if (is.null(rec)) return(list(record = FALSE, failed = character(), stale = character(), moved = character(), absent = character()))
  changed <- function(items) {
    if (!length(items)) return(character())
    p <- vapply(items, function(i) i$path, character(1)); old <- vapply(items, function(i) i$md5 %||% NA_character_, character(1))
    now <- vapply(items, function(i) step_md5(path.expand(i$path), i$pattern), character(1))
    p[is.na(now) | is.na(old) | now != old]
  }
  out_p <- vapply(rec$outputs, function(i) i$path, character(1))
  absent <- out_p[!file.exists(out_p)]
  list(record = TRUE, rec = rec,
       failed = vapply(Filter(function(k) !isTRUE(k$pass), rec$checks), function(k) k$name, character(1)),
       stale = c(changed(rec$code), changed(rec$inputs)),
       moved = setdiff(changed(rec$outputs), absent), absent = absent)
}

# ---- Starting a step ----
step_start <- function(id, chunk) {
  if (!is.null(step_env$id)) warning('Step ', step_env$id, ' was started and never finished', call. = FALSE)
  plan <- step_plan(chunk)
  entry <- plan$steps[[id]]
  if (is.null(entry)) stop('Step ', id, ' has no entry in ', step_dirs(chunk)$yml, '. Write the entry first.', call. = FALSE)
  if (is.null(entry$script) || !file.exists(entry$script)) stop('Step ', id, ': its script is missing: ', entry$script %||% '(none given)', call. = FALSE)
  # The claim comes before the run
  if (identical(entry$kind, 'analysis')) {
    missing <- Filter(function(k) !nzchar(trimws(entry[[k]] %||% '')), c('claim', 'expect', 'wrong_if'))
    if (length(missing)) stop('Step ', id, ' is an analysis step with no ', paste(missing, collapse = ', '), ' in steps.yml. Write it before running.', call. = FALSE)
  }
  # A failed or stale upstream step stops this one
  gate <- !identical(getOption('step.gate'), FALSE)
  for (d in unlist(entry$depends_on)) {
    st <- step_state(chunk, d)
    why <- if (!st$record) 'has no record (run it first)' else if (length(st$failed)) paste('has failed checks:', paste(st$failed, collapse = ', '))
           else if (length(st$stale)) paste('is stale (changed since it ran:', paste(st$stale, collapse = ', '), ')') else NULL
    if (!is.null(why)) { if (gate) stop('Step ', id, ' can\'t run: upstream step ', d, ' ', why, call. = FALSE) else warning('Gate is off. Upstream step ', d, ' ', why, call. = FALSE) }
  }
  # The commit gates: the claim before the script, and upstream steps before this one
  commits <- step_commits_on(); claim <- NULL
  if (commits) {
    if (identical(entry$kind, 'analysis')) {
      claim <- step_claim_state(chunk, entry)
      if (!claim$ok) stop('Step ', id, ' can\'t run yet: ', claim$why, '.\n', step_commit_hint(step_dirs(chunk)$yml, paste0('Step ', id, ': claim')), call. = FALSE)
    }
    for (d in unlist(entry$depends_on)) {
      cs <- step_commit_state(chunk, d, plan)
      if (!cs$ok) stop('Step ', id, ' can\'t run yet: upstream step ', d, ' has changes that aren\'t committed.\n', step_commit_hint(cs$add, paste0('Step ', d, ': built')), call. = FALSE)
    }
  }
  rm(list = ls(step_env), envir = step_env)
  step_env$id <- id; step_env$chunk <- chunk; step_env$entry <- entry; step_env$plan <- plan
  step_env$t0 <- Sys.time(); step_env$gate <- gate; step_env$commits <- commits; step_env$claim <- claim
  step_env$code <- entry$script; step_env$inputs <- list(); step_env$outputs <- list()
  step_env$checks <- list(); step_env$notes <- list(); step_env$read_from <- character()
  # The old record is taken away while the step runs, so a crash can't leave a pass standing
  step_env$old <- step_load_record(chunk, id)
  unlink(step_record_path(chunk, id))
  message('== Step ', id, ': ', entry$title %||% '')
  invisible(entry)
}

step_need <- function() if (is.null(step_env$id)) stop('No step is running. Call step_start() first.', call. = FALSE)

# ---- Declaring what a step reads ----
# Source a file of functions into the calling script, and record it.
step_code <- function(path) {
  step_need()
  if (!file.exists(path)) stop('step_code: no such file: ', path, call. = FALSE)
  scripts <- unlist(lapply(step_env$plan$steps, function(s) c(s$script, s$from)))
  if (path %in% scripts) stop('step_code: ', path, ' is a step\'s script, not a file of functions. Read that step\'s outputs with step_read().', call. = FALSE)
  step_env$code <- union(step_env$code, path)
  source(path, local = parent.frame())
  invisible(path)
}

# Declare a file or folder that comes from outside this chunk's steps. Returns the path, ready to read.
# For a folder, pattern limits the declaration to the files whose names match it.
step_input <- function(path, pattern = NULL, note = NULL) {
  step_need()
  d <- step_dirs(step_env$chunk)
  inside <- vapply(c(d$outputs, d$steps, d$local), function(x) startsWith(normalizePath(path, mustWork = FALSE), paste0(normalizePath(x, mustWork = FALSE), '/')), logical(1))
  if (any(inside)) stop('step_input: ', path, ' is written by a step in this chunk. Read it with step_read().', call. = FALSE)
  if (!file.exists(path.expand(path))) stop('step_input: no such file or folder: ', path, call. = FALSE)
  item <- list(path = path, md5 = step_md5(path.expand(path), pattern), from_step = NULL)
  if (!is.null(pattern)) item$pattern <- pattern
  if (!is.null(note)) item$note <- note
  if (is.na(item$md5)) stop('step_input: nothing in ', path, ' matches ', pattern, call. = FALSE)
  step_env$inputs[[path]] <- item
  path.expand(path)
}

# ---- Downloads, and whether a file can be kept in the repo ----
# Two tests decide it. Does the file's licence let a copy be passed on? And is the file within GitHub's limits?
# GitHub's limits are from its page "About large files on GitHub", read on 27 November 2026: Git warns about a
# file over 50 MiB, GitHub blocks a file over 100 MiB, and a repo should ideally stay under 1 GB.
step_limits <- list(warn = 50 * 1024^2, block = 100 * 1024^2, repo = 1e9)

# The licences the helper knows. commit says whether a copy can go in a public repo, and condition says what
# has to be done if it does (or why it can't). This is a rule of thumb, not legal advice: the licence statement
# on the source's own site decides. The ids are SPDX's where SPDX has one.
step_licences <- function() {
  x <- matrix(byrow = TRUE, ncol = 4, c(
    'OGL-UK-3.0',   'Open Government Licence v3.0', 'yes',
      'Acknowledge the source and link to the licence. If the publisher gives no wording, use: "Contains public sector information licensed under the Open Government Licence v3.0."',
    'CC0-1.0',      'Creative Commons Zero 1.0', 'yes', 'Nothing is asked for',
    'CC-BY-4.0',    'Creative Commons Attribution 4.0', 'yes', 'Credit the source, link to the licence and say if the file was changed',
    'CC-BY-SA-4.0', 'Creative Commons Attribution-ShareAlike 4.0', 'yes', 'Credit the source and link to the licence. Anything adapted from it must carry the same licence',
    'CC-BY-NC-4.0', 'Creative Commons Attribution-NonCommercial 4.0', 'yes', 'Credit the source and link to the licence. Non-commercial use only: say so beside the file',
    'ODbL-1.0',     'Open Database Licence 1.0', 'yes', 'Credit the source. A database adapted from it must carry the same licence',
    'safeguarded',  'Safeguarded data, such as the UK Data Service End User Licence', 'no', 'Only registered users may hold a copy, so it must not be passed on',
    'secure',       'Secure-access data', 'no', 'It must not leave the secure setting',
    'copyright',    'All rights reserved', 'no', 'A copy needs the rights holder\'s permission',
    'unknown',      'Licence not found yet', 'no', 'Find the licence statement on the source\'s site first'))
  data.frame(id = x[, 1], name = x[, 2], commit = x[, 3] == 'yes', condition = x[, 4], stringsAsFactors = FALSE)
}

step_size <- function(bytes) if (is.na(bytes)) 'unknown size' else if (bytes < 1e3) sprintf('%.0f bytes', bytes) else if (bytes < 1e6) sprintf('%.0f KB', bytes / 1e3) else
  if (bytes < 1e9) sprintf('%.1f MB', bytes / 1e6) else sprintf('%.2f GB', bytes / 1e9)

# The size of the repo's git history, in bytes. NA outside a git repo.
step_repo_bytes <- function() {
  kb <- suppressWarnings(as.numeric(sub('^.*: ', '', grep('^(size|size-pack):', step_git(c('count-objects', '-v')), value = TRUE))))
  if (!length(kb) || anyNA(kb)) NA_real_ else sum(kb) * 1024
}

# Can a file of this size, under this licence, be kept in the repo?
#   ok          TRUE or FALSE
#   why         one line saying why
#   condition   what keeping it asks for (an acknowledgement, say)
#   warning     set when it can go in but Git will complain
step_commit_advice <- function(bytes, licence) {
  lic <- step_licences(); licence <- licence %||% 'unknown'; i <- match(licence, lic$id)
  if (is.na(i)) return(list(ok = FALSE, why = sprintf('its licence, "%s", isn\'t one the helper knows (step_licences() lists them), so it can\'t say a copy may be passed on', licence)))
  low <- function(s) paste0(tolower(substr(s, 1, 1)), substring(s, 2))
  if (!lic$commit[i]) return(list(ok = FALSE, why = sprintf('its licence is "%s": %s', low(lic$name[i]), low(lic$condition[i]))))
  if (is.na(bytes)) return(list(ok = FALSE, why = 'its size isn\'t known'))
  if (bytes > step_limits$block) return(list(ok = FALSE, why = sprintf('at %s it is over GitHub\'s limit of 100 MiB for one file, though its licence (%s) would allow a copy',
                                                                          step_size(bytes), lic$name[i])))
  list(ok = TRUE, why = sprintf('its licence (%s) lets a copy be passed on, and at %s it is within GitHub\'s limit of 100 MiB for one file', lic$name[i], step_size(bytes)),
       condition = lic$condition[i],
       warning = if (bytes > step_limits$warn) sprintf('At %s it is over 50 MiB, so Git will warn when it is pushed', step_size(bytes)))
}

# Is the file the kind it should be? A blocked download often comes back as a small web page saying so.
step_is_kind <- function(path, kind) {
  head <- readBin(path, 'raw', 64)
  starts <- function(s) length(head) >= nchar(s) && identical(head[seq_len(nchar(s))], charToRaw(s))
  switch(kind, xlsx = , zip = starts('PK'), pdf = starts('%PDF'),
         json = { txt <- trimws(rawToChar(head[head != as.raw(0)])); substr(txt, 1, 1) %in% c('{', '[') },
         stop('step_download: kind must be one of xlsx, zip, pdf or json, not ', kind, call. = FALSE))
}

# Fetch a file from the web once, and declare it as an input. Returns its path.
# It is kept in data/<chunk>/, to be committed, if step_commit_advice() says it can be: its licence lets a copy be
# passed on and it is within GitHub's limit. Otherwise it goes to the gitignored local/<chunk>/raw/. The step
# says which, and why, and the record holds the link, the date, the size, the licence and the md5.
#   licence   an id from step_licences(); 'unknown' until someone has found the licence
#   seen_at   where the licence is stated (a link)
#   kind      what the file should be ('xlsx', 'zip', 'pdf' or 'json'), tested from its first bytes
#   md5       the md5 expected. If the file's differs, a check fails: the publisher has changed it, or this copy has
#   commit    FALSE keeps it out of the repo whatever the advice
#   wait      seconds to pause after a download, for sites that limit how fast files are asked for
step_download <- function(url, name, licence = 'unknown', seen_at = NULL, kind = NULL, md5 = NULL, commit = TRUE, wait = 0, note = NULL) {
  step_need()
  d <- step_dirs(step_env$chunk)
  have <- Filter(file.exists, file.path(c(d$data, d$raw), name))
  fetched_now <- !length(have)
  if (fetched_now) {
    dir.create(d$raw, recursive = TRUE, showWarnings = FALSE)
    path <- file.path(d$raw, name)
    status <- tryCatch(utils::download.file(url, path, mode = 'wb', quiet = TRUE), error = function(e) conditionMessage(e), warning = function(w) conditionMessage(w))
    if (!(is.numeric(status) && isTRUE(status == 0)) || !file.exists(path)) {
      unlink(path)
      stop('step_download: could not fetch ', url, if (is.character(status)) paste0(' (', status, ')'), call. = FALSE)
    }
    if (wait > 0) Sys.sleep(wait)
  } else path <- have[1]
  if (!is.null(kind) && !step_is_kind(path, kind)) {
    if (fetched_now) unlink(path)
    stop('step_download: ', name, ' is not a ', kind, ' file. ',
         if (fetched_now) 'The site may have blocked the download: wait a few minutes and run the step again.' else paste0('Look at ', path, '.'), call. = FALSE)
  }
  bytes <- file.size(path)
  advice <- step_commit_advice(bytes, licence)
  keep <- isTRUE(commit) && advice$ok
  want <- file.path(if (keep) d$data else d$raw, name)
  if (!identical(path, want)) { dir.create(dirname(want), recursive = TRUE, showWarnings = FALSE); file.rename(path, want); path <- want }
  why <- if (advice$ok && !keep) 'it could be kept in the repo, but the step asks for it not to be' else advice$why
  sum <- step_md5(path)
  # when it was fetched: today, or what the last record said for this same file
  old <- Filter(function(i) identical(basename(i$path), name) && identical(i$md5, sum) && !is.null(i$fetched), step_env$old$inputs %||% list())
  fetched <- if (fetched_now) format(Sys.Date()) else if (length(old)) old[[1]]$fetched else format(as.Date(file.mtime(path)))
  item <- list(path = path, md5 = sum, url = url, fetched = fetched, bytes = bytes, licence = licence, in_repo = keep, in_repo_why = why)
  if (keep && !is.null(advice$condition)) item$condition <- advice$condition
  if (!is.null(seen_at)) item$licence_seen_at <- seen_at
  if (!is.null(note)) item$note <- note
  step_env$inputs[[path]] <- item
  message('   ', if (fetched_now) 'fetched  ' else 'have     ', name, ' (', step_size(bytes), '). ',
          if (keep) paste0('Kept in ', d$data, '/, to be committed: ') else paste0('Kept out of the repo, in ', d$raw, '/: '), why, '.')
  if (keep && !is.null(advice$warning)) message('            ', advice$warning, '.')
  if (!is.null(md5) && nzchar(md5)) {
    same <- identical(tolower(trimws(md5)), sum)
    step_check(paste0(name, ' is the file expected'), same,
               detail = if (!same) sprintf('expected md5 %s, found %s. The publisher has changed the file, or this copy has changed.', md5, sum))
  } else step_env$no_md5 <- c(step_env$no_md5, name)
  path
}

# Read a named output of an upstream step. The step must be in this step's depends_on.
step_read <- function(from, name, ...) {
  step_need()
  if (!(from %in% unlist(step_env$entry$depends_on))) stop('step_read: ', from, ' is not in depends_on for step ', step_env$id, '. Add it to steps.yml first.', call. = FALSE)
  rec <- step_load_record(step_env$chunk, from)
  if (is.null(rec)) stop('step_read: step ', from, ' has no record', call. = FALSE)
  paths <- vapply(rec$outputs, function(o) o$path, character(1))
  hit <- which(basename(paths) == name | tools::file_path_sans_ext(basename(paths)) == name)
  if (length(hit) != 1) stop('step_read: step ', from, ' has ', length(hit), ' outputs called "', name, '". It wrote: ', paste(basename(paths), collapse = ', '), call. = FALSE)
  o <- rec$outputs[[hit]]
  if (!file.exists(o$path)) stop('step_read: ', o$path, ' isn\'t on this machine. Rerun step ', from, '.', call. = FALSE)
  if (!identical(step_md5(o$path), o$md5)) stop('step_read: ', o$path, ' has changed since step ', from, ' recorded it. Rerun step ', from, '.', call. = FALSE)
  x <- switch(tolower(tools::file_ext(o$path)),
              csv = readr::read_csv(o$path, show_col_types = FALSE, ...), rds = readRDS(o$path), o$path)
  item <- list(path = o$path, md5 = o$md5, from_step = from)
  if (is.data.frame(x)) { item$rows <- nrow(x); item$cols <- ncol(x) }
  step_env$inputs[[o$path]] <- item
  step_env$read_from <- union(step_env$read_from, from)
  x
}

# ---- Declaring what a step writes ----
# A path for a file the step writes itself. where: 'outputs' (committed, for reports), 'card' (committed, in
# the step's own folder, for its picture and small tables) or 'local' (gitignored, for anything large).
step_file <- function(name, where = c('outputs', 'card', 'local'), role = NULL, alt = NULL) {
  step_need(); where <- match.arg(where)
  d <- step_dirs(step_env$chunk)
  dir <- switch(where, outputs = d$outputs, card = file.path(d$steps, step_env$id), local = file.path(d$local, step_env$id))
  path <- file.path(dir, name)
  if (where == 'outputs') {   # one writer for each output file
    for (other in setdiff(names(step_env$plan$steps), step_env$id)) {
      rec <- step_load_record(step_env$chunk, other)
      if (!is.null(rec) && path %in% vapply(rec$outputs, function(o) o$path, character(1))) stop('step_file: ', path, ' is already written by step ', other, call. = FALSE)
    }
  }
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  item <- list(path = path, where = where)
  if (!is.null(role)) item$role <- role
  if (!is.null(alt)) item$alt <- alt
  step_env$outputs[[path]] <- item
  path
}

# Write a table (csv) or any R object (rds). csv goes to outputs/ and rds to local/, unless where says otherwise.
step_write <- function(x, name, where = NULL) {
  ext <- tolower(tools::file_ext(name))
  if (!ext %in% c('csv', 'rds')) stop('step_write: name must end in .csv or .rds. For other files use step_file().', call. = FALSE)
  path <- step_file(name, where %||% if (ext == 'csv') 'outputs' else 'local')
  if (ext == 'csv') readr::write_csv(x, path) else saveRDS(x, path)
  if (is.data.frame(x)) { step_env$outputs[[path]]$rows <- nrow(x); step_env$outputs[[path]]$cols <- ncol(x) }
  invisible(x)
}

# Save a ggplot as the step's picture. alt says in words what it shows.
step_figure <- function(plot, alt, name = 'picture.png', width = 8, height = 4.5, dpi = 120) {
  path <- step_file(name, 'card', role = 'picture', alt = alt)
  ggplot2::ggsave(path, plot, width = width, height = height, dpi = dpi)
  invisible(path)
}

# ---- Checks and notes ----
step_check <- function(name, pass, detail = NULL, value = NULL, threshold = NULL, every_step = FALSE) {
  step_need()
  ok <- isTRUE(pass)
  if (length(pass) != 1 || is.na(pass)) detail <- paste(c(detail, '(the check did not give a single TRUE or FALSE)'), collapse = ' ')
  k <- list(name = name, pass = ok)
  detail <- trimws(paste(detail, collapse = ' ')); if (!nzchar(detail)) detail <- NULL
  if (!is.null(detail)) k$detail <- detail
  if (!is.null(value)) k$value <- value
  if (!is.null(threshold)) k$threshold <- threshold
  if (every_step) k$every_step <- TRUE   # a check the helper makes on every step, not one of the step's own
  step_env$checks[[length(step_env$checks) + 1]] <- k
  message(if (ok) '   pass  ' else '   FAIL  ', name, if (!is.null(detail)) paste0(': ', k$detail))
  invisible(ok)
}

# Do two tables match? Numbers within the tolerance (relative, as in all.equal), everything else exactly.
step_check_equal <- function(name, x, reference, tolerance = 1e-8, detail = NULL) {
  x <- as.data.frame(x); reference <- as.data.frame(reference)
  res <- all.equal(x, reference, tolerance = tolerance, check.attributes = FALSE)
  step_check(name, isTRUE(res), detail = paste(c(detail, if (!isTRUE(res)) paste(utils::head(res, 4), collapse = '; ')), collapse = ' '),
             threshold = tolerance)
}

step_note <- function(name, value) { step_need(); step_env$notes[[name]] <- value; invisible(value) }

# A check that needs something from a person that isn't there yet: cells to be typed from an open workbook, say.
# The step goes on without that check and says so. The step's entry must say the same, in waiting_for, so the
# page can mark the step before it has run. step_finish() fails a check if the two disagree, so the mark can't
# stay on once the person's part is done, or be left off while it isn't.
step_waiting <- function(what) { step_need(); step_env$waiting <- c(step_env$waiting, what); message('   waits  ', what); invisible(what) }

# ---- Checks the helper makes itself ----
# Places in the script that read or write files without declaring them:
#   - a call to source(), other than the one that loads this helper (use step_code());
#   - a file path written out in the script (a string starting code/, docs/, local/ or data/) that isn't
#     inside a call to one of the step_ functions.
# It reads the script's code, not its text, so comments and strings that only mention a path are ignored.
# It can't see a path built from pieces, or a file read inside a function, so it catches the usual cases and
# no more. A line with the comment "# undeclared-ok: reason" is let through and listed in the record.
step_lint <- function(script) {
  d <- utils::getParseData(parse(script, keep.source = TRUE))
  lines <- readLines(script, warn = FALSE)
  parent_of <- function(id) d$parent[match(id, d$id)]
  called <- function(expr_id) {   # the name of the function this expression calls, or NA
    hit <- d$token == 'SYMBOL_FUNCTION_CALL' & parent_of(d$parent) %in% expr_id
    if (any(hit)) d$text[hit][1] else NA_character_
  }
  in_step_call <- function(id) {
    p <- parent_of(id)
    while (!is.na(p) && p != 0) { f <- called(p); if (!is.na(f) && grepl('^step_', f)) return(TRUE); p <- parent_of(p) }
    FALSE
  }
  strs <- d[d$token == 'STR_CONST', ]
  is_path <- grepl('^[\'"](code|docs|local|data)/', strs$text) & !grepl('^[\'"]code/shared/', strs$text)
  path_lines <- strs$line1[is_path][!vapply(strs$id[is_path], in_step_call, logical(1))]
  src <- d[d$token == 'SYMBOL_FUNCTION_CALL' & d$text == 'source', ]
  loads_helper <- vapply(src$id, function(id) any(grepl('code/shared/', strs$text[parent_of(strs$parent) %in% parent_of(parent_of(id))], fixed = TRUE)), logical(1))
  found <- sort(unique(c(path_lines, src$line1[!loads_helper])))
  excused <- unique(d$line1[d$token == 'COMMENT' & grepl('undeclared-ok:', d$text, fixed = TRUE)])
  list(lines = setdiff(found, excused), text = trimws(lines[setdiff(found, excused)]), excused = trimws(lines[intersect(found, excused)]))
}

# ---- Git: has each stage been committed? ----
step_git <- function(args) tryCatch(suppressWarnings(system2('git', args, stdout = TRUE, stderr = FALSE)), error = function(e) character())
step_in_git <- function() identical(step_git(c('rev-parse', '--is-inside-work-tree')), 'true')
# The commit gates are on in a git repo, unless options(step.commits = FALSE). Someone who downloaded the
# repo as a zip has no git history, so for them the gates are off and the steps still run.
step_commits_on <- function() !identical(getOption('step.commits'), FALSE) && step_in_git()
step_commit_hint <- function(paths, message) paste0('  To commit it:\n    git add ', paste(unique(paths), collapse = ' '), '\n    git commit -m "', message, '"')

# Which of these files differ from the last commit, or aren't in it?
step_uncommitted <- function(paths) {
  paths <- unique(paths[!is.na(paths) & nzchar(paths)])
  if (!length(paths)) return(character())
  out <- step_git(c('status', '--porcelain', '--untracked-files=all', '--', shQuote(paths)))
  gsub('^"|"$', '', sub('^.* -> ', '', substring(out, 4)))
}

# A step's entry in steps.yml as it was at a commit (the last one, unless rev says otherwise). NULL if it wasn't there.
step_entry_at <- function(chunk, id, rev = 'HEAD') {
  text <- step_git(c('show', shQuote(paste0(rev, ':./', step_dirs(chunk)$yml))))
  if (!length(text)) return(NULL)
  plan <- tryCatch(yaml::yaml.load(paste(text, collapse = '\n')), error = function(e) NULL)
  for (s in plan$steps) if (identical(s$id, id)) return(s)
  NULL
}
step_claim_fields <- function(entry) vapply(c('claim', 'expect', 'wrong_if'), function(k) trimws(as.character(entry[[k]] %||% '')), character(1))
step_has_claim <- function(entry) !is.null(entry) && all(nzchar(step_claim_fields(entry)))

# Gate 1. Is an analysis step's claim committed, and was it in the history before its script?
#   ok                     both hold
#   why                    if not, what's wrong
#   changed_after_script   the claim's wording differs from what was committed before the script
step_claim_state <- function(chunk, entry) {
  now <- step_claim_fields(entry)
  head <- step_entry_at(chunk, entry$id)
  if (!step_has_claim(head) || !identical(step_claim_fields(head), now)) return(list(ok = FALSE, why = 'its claim, as it stands in steps.yml, has not been committed'))
  added <- step_git(c('log', '--diff-filter=A', '--format=%H', '--', shQuote(entry$script)))
  if (!length(added)) return(list(ok = TRUE, script_in_git = FALSE, changed_after_script = FALSE))   # the script isn't in git yet, so the claim is ahead of it
  first <- added[length(added)]
  before <- step_entry_at(chunk, entry$id, paste0(first, '^'))
  if (!step_has_claim(before)) return(list(ok = FALSE, why = paste0('its script was first committed (', substr(first, 1, 7), ') in or before the commit that added its claim, so the history can\'t show the claim came first')))
  list(ok = TRUE, script_in_git = TRUE, script_first_commit = substr(first, 1, 7), changed_after_script = !identical(step_claim_fields(before), now))
}

# Gates 2 and 3. Is a step committed? That means its script, the functions it used, its record, its published
# outputs and its entry in steps.yml are all in the last commit as they are now. Then the last commit holds
# exactly the code that made the record.
#   ok      committed
#   loose   files that differ from the last commit
#   add     what to pass to git add
step_commit_state <- function(chunk, id, plan = step_plan(chunk)) {
  entry <- plan$steps[[id]]; rec <- step_load_record(chunk, id)
  files <- c(if (!is.null(entry$script) && file.exists(entry$script)) entry$script,
             if (!is.null(rec)) c(vapply(rec$code, function(i) i$path, character(1)), step_record_path(chunk, id),
                                  unlist(lapply(rec$outputs, function(o) if (!identical(o$where, 'local')) o$path)),
                                  unlist(lapply(rec$inputs, function(i) if (isTRUE(i$in_repo)) i$path))))   # downloads kept in the repo
  loose <- step_uncommitted(files)
  entry_committed <- identical(step_entry_at(chunk, id), entry)
  list(ok = !length(loose) && entry_committed, loose = loose, entry_committed = entry_committed,
       add = c(loose, if (!entry_committed) step_dirs(chunk)$yml))
}

# Has every stage of every step been committed? Prints where each step stands and stops with an error if
# anything is waiting, with the git commands to run. Run it at any time, and before a release.
step_check_commits <- function(chunk) {
  if (!step_in_git()) { message('This folder isn\'t a git repo, so there are no commits to check.'); return(invisible(TRUE)) }
  plan <- step_plan(chunk); waiting <- character()
  for (id in plan$order) {
    entry <- plan$steps[[id]]; has_record <- !is.null(step_load_record(chunk, id)); said <- character()
    if (identical(entry$kind, 'analysis') && step_has_claim(entry)) {
      claim <- step_claim_state(chunk, entry)
      if (!claim$ok) { said <- c(said, paste0('the claim: ', claim$why)); waiting <- c(waiting, step_commit_hint(step_dirs(chunk)$yml, paste0('Step ', id, ': claim'))) }
      else if (isTRUE(claim$changed_after_script)) said <- c(said, 'note: the claim\'s wording has changed since the script was first committed')
    }
    if (has_record) {
      cs <- step_commit_state(chunk, id, plan)
      if (!cs$ok) { said <- c(said, paste0('not committed: ', paste(cs$add, collapse = ', '))); waiting <- c(waiting, step_commit_hint(cs$add, paste0('Step ', id, ': built'))) }
    }
    message(sprintf('%-34s %s', id, if (length(said)) paste(said, collapse = '; ') else if (has_record) 'committed' else 'no record yet'))
  }
  if (length(waiting)) stop(length(waiting), ' stage(s) waiting for a commit:\n', paste(unique(waiting), collapse = '\n'), call. = FALSE)
  message('Every stage is committed.')
  invisible(TRUE)
}

# ---- Finishing a step ----
step_finish <- function() {
  step_need()
  e <- step_env; id <- e$id; chunk <- e$chunk
  # checks the helper adds to every step
  declared <- unlist(e$entry$depends_on) %||% character()
  extra <- setdiff(declared, e$read_from)
  step_check('Reads only from the steps it declares, and from all of them', !length(extra), every_step = TRUE,
             detail = if (length(extra)) paste('in depends_on but never read:', paste(extra, collapse = ', ')))
  lint <- step_lint(e$entry$script)
  step_check('No file read or written without being declared', !length(lint$lines), every_step = TRUE,
             detail = if (length(lint$lines)) paste0('line ', lint$lines, ': ', lint$text, collapse = ' | '))
  if (length(lint$excused)) e$notes[['Undeclared lines let through']] <- lint$excused
  # a person's part still to come: the entry (waiting_for) and the step (step_waiting()) must say the same
  says <- length(unlist(e$entry$waiting_for)) > 0; found <- length(e$waiting) > 0
  if (says || found) step_check('The entry and the step agree on whether a person\'s part is still to come', says == found, every_step = TRUE,
    detail = if (says && !found) 'steps.yml has waiting_for, but the step found nothing to wait for. If the person\'s part is done, take waiting_for out of the entry.'
             else if (found && !says) paste0('the step is waiting for a person (', paste(e$waiting, collapse = '; '), '), but its entry has no waiting_for.'))

  missing_out <- Filter(function(p) !file.exists(p), names(e$outputs))
  if (length(missing_out)) step_check('Every declared output was written', FALSE, every_step = TRUE, detail = paste(missing_out, collapse = ', '))
  outputs <- lapply(unname(e$outputs), function(o) { o$md5 <- step_md5(o$path); o })
  code <- lapply(e$code, function(p) list(path = p, md5 = step_md5(p)))
  inputs <- unname(e$inputs)
  # downloads: which are kept in the repo, which aren't and why, and what keeping them asks for
  dl <- Filter(function(i) !is.null(i$url), inputs); dl_said <- NULL
  if (length(dl)) {
    kept <- vapply(dl, function(i) isTRUE(i$in_repo), logical(1)); size <- vapply(dl, function(i) as.numeric(i$bytes), numeric(1))
    if (any(kept)) e$notes[['Downloads kept in the repo']] <- sprintf('%d, %s in all: %s', sum(kept), step_size(sum(size[kept])), paste(basename(vapply(dl[kept], function(i) i$path, character(1))), collapse = ', '))
    if (any(!kept)) e$notes[['Downloads kept out of the repo']] <- vapply(dl[!kept], function(i) sprintf('%s (%s): %s', basename(i$path), step_size(i$bytes), i$in_repo_why), character(1))
    asks <- unique(unlist(lapply(dl[kept], function(i) i$condition)))
    if (length(asks)) e$notes[['What keeping them asks for']] <- asks
    if (length(e$no_md5)) e$notes[['Downloads with no md5 to check against']] <- e$no_md5
    repo <- step_repo_bytes()
    dl_said <- c(if (any(kept)) sprintf('   %d download(s) kept in the repo, %s in all.%s', sum(kept), step_size(sum(size[kept])),
                                        if (!is.na(repo)) sprintf(' The repo\'s history is %s%s. GitHub suggests staying under 1 GB.', step_size(repo),
                                                                  if (repo + sum(size[kept]) > step_limits$repo) ', so these would take it over' else '') else ''),
                 if (any(!kept)) sprintf('   %d download(s) kept out of the repo. The step\'s record says why.', sum(!kept)))
  }
  head <- step_git(c('rev-parse', '--short', 'HEAD'))
  git <- list(commit = if (length(head) == 1) head else NULL, code_committed = length(head) == 1 && !length(step_uncommitted(e$code)))
  pk <- utils::sessionInfo()$otherPkgs
  all_md5 <- unlist(lapply(c(code, inputs, outputs), function(i) i$md5))
  check_key <- paste(vapply(e$checks, function(k) paste(k$name, k$pass), character(1)), collapse = '|')
  # a download's place and licence are part of the version too (left out when there are none, so older fingerprints stand)
  dl_key <- paste(vapply(dl, function(i) paste(i$path, i$licence, i$in_repo), character(1)), collapse = '|')
  tmp <- tempfile(); writeLines(c(all_md5, check_key, if (nzchar(dl_key)) dl_key), tmp); fingerprint <- unname(tools::md5sum(tmp)); unlink(tmp)

  rec <- list(
    id = id, chunk = chunk, script = e$entry$script,
    run = list(finished = format(Sys.time(), '%Y-%m-%d %H:%M', tz = 'UTC'), seconds = round(as.numeric(difftime(Sys.time(), e$t0, units = 'secs')), 1),
               commit = git$commit, code_committed = git$code_committed, gate = e$gate, commit_gates = e$commits,
               r = paste(R.version$major, R.version$minor, sep = '.'),
               packages = if (length(pk)) lapply(pk, function(p) p$Version) else NULL),
    code = code, inputs = inputs, outputs = outputs, checks = e$checks, notes = e$notes, fingerprint = fingerprint)
  if (!is.null(e$claim)) rec$claim <- list(committed_before_script = TRUE, changed_after_script = isTRUE(e$claim$changed_after_script))
  if (length(e$waiting)) rec$waiting <- as.list(e$waiting)

  # If nothing changed, the earlier record stands, with the date and commit it was first made at. In
  # particular a rerun after a commit must leave the record alone, or the step would stop being committed.
  # (run$commit and run$code_committed describe the moment the record was first made. Whether the step is
  # committed now is worked out from the files, by step_commit_state().)
  old <- e$old
  same <- !is.null(old) && identical(old$fingerprint, fingerprint) &&
          identical(isTRUE(old$claim$changed_after_script), isTRUE(rec$claim$changed_after_script))
  path <- step_record_path(chunk, id)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  # A new record goes through JSON and back before it is written, so that it is laid out exactly as it will be
  # when a later rerun reads it and writes it again. (A note holding several values was written on one line the
  # first time and on several the next, which made an unchanged step look uncommitted.)
  to_json <- function(x) jsonlite::toJSON(x, auto_unbox = TRUE, null = 'null', digits = NA)
  jsonlite::write_json(if (same) old else jsonlite::parse_json(to_json(rec)), path, pretty = TRUE, auto_unbox = TRUE, null = 'null', digits = NA)

  failed <- vapply(Filter(function(k) !k$pass, e$checks), function(k) k$name, character(1))
  message('   ', length(e$checks) - length(failed), ' of ', length(e$checks), ' checks passed. Record ', if (same) 'unchanged' else 'written', ': ', path)
  if (length(dl_said)) message(paste(dl_said, collapse = '\n'))
  commits <- e$commits; plan <- e$plan
  rm(list = ls(step_env), envir = step_env)
  if (length(failed)) stop('Step ', id, ': ', length(failed), ' check(s) failed: ', paste(failed, collapse = '; '), call. = FALSE)
  # the prompt to commit this stage
  if (isTRUE(commits)) {
    cs <- step_commit_state(chunk, id, plan)
    if (!cs$ok) message('   This stage isn\'t committed yet. Steps that read from it won\'t run until it is.\n', step_commit_hint(cs$add, paste0('Step ', id, ': built')))
  }
  invisible(rec)
}

# ---- Running a chunk's steps in order ----
# Runs every step that has a script, each in its own environment, in dependency order. Stops at the first
# step with a failed check.
step_run_all <- function(chunk) {
  plan <- step_plan(chunk)
  for (id in plan$order) {
    s <- plan$steps[[id]]
    if (is.null(s$script) || !file.exists(s$script)) { message('-- ', id, ': no script yet'); next }
    source(s$script, local = new.env())
  }
  invisible(plan$order)
}
