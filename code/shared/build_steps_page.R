# Builds a chunk's step-through page from its steps.yml and its steps' records.
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 26 November 2026.
# The plan for the page is section 3 of llm_output/checkable_code_pathway_plan.md.
#
#   steps_page(chunk)   the page's HTML, as one string: a graph of the steps, then one card a step
#
# A chunk's steps.qmd calls it and Quarto renders the result to docs/chunks/<chunk>/steps.html. Everything on
# the page comes from steps.yml, the records the steps wrote, and the files as they are now. Nothing is typed in.
# Run from the repo root.

source('code/shared/step.R')
source('code/shared/graph.R')

sp_esc <- function(x) dag_esc(as.character(x))
sp_tag <- function(tag, ..., class = NULL, id = NULL) sprintf('<%s%s%s>%s</%s>', tag, if (is.null(class)) '' else sprintf(' class="%s"', class),
                                                               if (is.null(id)) '' else sprintf(' id="%s"', id), paste0(..., collapse = ''), tag)
sp_table <- function(df, head = names(df)) {
  if (!nrow(df)) return('')
  rows <- apply(df, 1, function(r) sp_tag('tr', paste0('<td>', r, '</td>', collapse = '')))
  sp_tag('table', sp_tag('thead', sp_tag('tr', paste0('<th>', sp_esc(head), '</th>', collapse = ''))), sp_tag('tbody', rows), class = 'sp-table')
}
sp_slug <- function(x) gsub('[^A-Za-z0-9]+', '-', sub('\\.R$', '', x))

# Where each step stands. A step is 'person' only if a person assured the version that is recorded now.
steps_status <- function(chunk, plan) {
  in_git <- step_in_git()
  lapply(plan$steps, function(s) {
    st <- step_state(chunk, s$id)
    # live from git: is the claim committed and ahead of its script, and is the step itself committed?
    claim <- if (in_git && identical(s$kind, 'analysis') && step_has_claim(s)) step_claim_state(chunk, s)
    # a person's part still to come, as the entry has it. step_finish() makes the step agree with the entry
    waiting <- as.character(unlist(s$waiting_for))
    if (!st$record) return(c(st, list(status = 'entered', claim = claim, in_git = in_git, waiting = waiting,
                                      flags = c(if (!is.null(claim) && !claim$ok) 'claim not committed', if (length(waiting)) 'waiting for a person'))))
    committed <- if (in_git) step_commit_state(chunk, s$id, plan) else list(ok = TRUE, add = character())
    own <- Filter(function(k) !isTRUE(k$every_step), st$rec$checks)
    assured <- Filter(function(a) identical(a$kind, 'person'), s$assured_by %||% list())
    current <- Filter(function(a) identical(a$fingerprint, st$rec$fingerprint), assured)
    # a person's check counts for the version on the page, and only once that version is committed
    # ...and not while one of its checks is still waiting for a person
    status <- if (length(st$failed)) 'failing' else if (length(current) && committed$ok && !length(waiting)) 'person' else if (length(own)) 'machine' else 'run'
    flags <- c(if (length(st$stale)) 'stale', if (length(st$moved)) 'outputs changed since the run', if (length(waiting)) 'waiting for a person',
               if (!committed$ok) 'not committed when this page was built',
               if (!is.null(claim) && !claim$ok) 'claim not committed before the script',
               if (!is.null(claim) && isTRUE(claim$changed_after_script)) 'claim reworded after the script',
               if (length(assured) && !length(current)) 'a person checked an earlier version',
               if (identical(st$rec$run$gate, FALSE)) 'run with the upstream gate off',
               if (identical(st$rec$run$commit_gates, FALSE) && in_git) 'run with the commit gates off')
    c(st, list(status = status, flags = flags, own = own, claim = claim, committed = committed, in_git = in_git, waiting = waiting))
  })
}

# The picture's boxes and links: the steps, plus whatever on the route has no step yet.
steps_graph <- function(plan, status) {
  steps <- plan$steps
  groups <- do.call(rbind, lapply(plan$groups, function(g) data.frame(group = g$id, title = g$title)))
  route_nodes <- NULL; route_edges <- NULL
  if (!is.null(plan$route) && file.exists(plan$route$nodes)) {
    route_nodes <- readr::read_csv(plan$route$nodes, show_col_types = FALSE)
    route_edges <- unique(readr::read_csv(plan$route$edges, show_col_types = FALSE)[c('from', 'to')])
    if (is.null(route_nodes$path)) route_nodes$path <- route_nodes$id
    groups <- rbind(groups, unique(data.frame(group = route_nodes$group, title = route_nodes$group_title %||% route_nodes$group)))
    groups <- groups[!duplicated(groups$group), ]
  }
  from <- lapply(steps, function(s) unlist(s$from))
  group_of <- function(s) s$group %||% route_nodes$group[match(from[[s$id]][1], route_nodes$path)] %||% NA
  nodes <- do.call(rbind, lapply(steps, function(s) data.frame(
    id = paste0('step:', s$id), label = gsub('_', ' ', s$id), group = group_of(s), status = status[[s$id]]$status,
    sub = paste(c(dag_statuses()$short[dag_statuses()$status == status[[s$id]]$status], if ('stale' %in% status[[s$id]]$flags) 'stale'), collapse = ' · '),
    href = paste0('#step-', sp_slug(s$id)), tip = paste0(s$id, ': ', s$title %||% '', if (length(status[[s$id]]$waiting)) paste0('. Waiting for a person: ', paste(status[[s$id]]$waiting, collapse = ' ')) else ''),
    mark = if (length(status[[s$id]]$waiting)) 'needs a person' else NA_character_)))
  edges <- do.call(rbind, lapply(steps, function(s) if (length(unlist(s$depends_on))) data.frame(from = paste0('step:', unlist(s$depends_on)), to = paste0('step:', s$id), kind = 'step')))
  todo <- NULL
  if (!is.null(route_nodes)) {
    done <- route_nodes$path %in% unlist(from)
    todo <- route_nodes[!done, ]
    if (nrow(todo)) nodes <- rbind(nodes, data.frame(id = paste0('route:', todo$id), label = todo$label, group = todo$group, status = 'planned', sub = NA,
                                                     href = paste0('#todo-', sp_slug(todo$id)), tip = paste0(todo$id, ': ', todo$title), mark = NA_character_))
    # a route link runs to or from a script's steps, once it has some
    steps_of <- function(rid) names(Filter(function(f) route_nodes$path[route_nodes$id == rid] %in% f, from))
    ends <- function(rid, which) {
      ids <- steps_of(rid); if (!length(ids)) return(paste0('route:', rid))
      inner <- lapply(steps[ids], function(s) intersect(unlist(s$depends_on), ids))
      paste0('step:', if (which == 'last') setdiff(ids, unlist(inner)) else ids[lengths(inner) == 0])
    }
    for (i in seq_len(nrow(route_edges))) {
      a <- route_edges$from[i]; b <- route_edges$to[i]
      if (length(steps_of(a)) && length(steps_of(b))) next   # both rebuilt: their own recorded links are the truth
      edges <- rbind(edges, expand.grid(from = ends(a, 'last'), to = ends(b, 'first'), kind = 'route', stringsAsFactors = FALSE))
    }
  }
  list(nodes = nodes, edges = edges, groups = groups, todo = todo, route_nodes = route_nodes, route_edges = route_edges)
}

# One step's card
steps_card <- function(chunk, plan, s, st) {
  d <- step_dirs(chunk); rec <- st[['rec']]; stt <- dag_statuses()   # [['rec']], because st$rec would also match st$record
  repo_link <- function(path, commit = NULL) if (is.null(plan$repo)) sp_tag('code', sp_esc(path)) else
    sprintf('<a href="%s/blob/%s/%s"><code>%s</code></a>', plan$repo, commit %||% plan$branch %||% 'master', path, sp_esc(path))
  page_link <- function(path) {   # a link that works from the page, for files under docs/chunks/<chunk>/
    here <- paste0(file.path('docs/chunks', chunk), '/')
    if (startsWith(path, here)) sprintf('<a href="%s"><code>%s</code></a>', sub(here, '', path, fixed = TRUE), sp_esc(basename(path))) else sp_tag('code', sp_esc(path))
  }
  field <- function(label, value) if (is.null(value) || !nzchar(paste(value, collapse = ''))) '' else sp_tag('p', sp_tag('strong', label, ' '), sp_esc(paste(value, collapse = ' ')))
  label <- stt$label[stt$status == st$status]
  flags <- if (length(st$flags)) paste0(' · ', paste(st$flags, collapse = ' · ')) else ''
  head <- sprintf('<summary><svg class="sp-sym" viewBox="0 0 14 14" width="14" height="14" aria-hidden="true">%s</svg><span class="sp-id">%s</span> <span class="sp-title">%s</span><span class="sp-status">%s%s</span></summary>',
                  dag_symbol(st$status, 7, 7), sp_esc(s$id), sp_esc(s$title %||% ''), sp_esc(label), sp_esc(flags))
  body <- c(
    field('Question.', s$question),
    if (identical(s$kind, 'analysis')) c(field(paste0('Claim', if (!is.null(s$claim_written)) paste0(' (written ', s$claim_written, ')'), '.'), s$claim),
                                         field('Expected.', s$expect), field('Wrong if.', s$wrong_if), field('The rival explanation.', s$rival)),
    field('Known before the run?', s$known_before),
    if (!is.null(st$claim)) sp_tag('p', class = 'sp-muted', if (!st$claim$ok) sprintf('<span class="sp-fail">Not ready to run: %s.</span>', sp_esc(st$claim$why))
           else if (!isTRUE(st$claim$script_in_git)) 'The claim is committed, and its script isn\'t in git yet.'
           else sprintf('The claim was in the git history before the script was first committed (at <code>%s</code>).%s', st$claim$script_first_commit,
                        if (isTRUE(st$claim$changed_after_script)) ' <span class="sp-fail">Its wording has changed since then.</span>' else ' Its wording hasn\'t changed since.')),
    field('Note.', s$note),
    if (length(st$waiting)) sp_tag('p', class = 'sp-wait', sp_tag('strong', 'Waiting for a person. '), sp_esc(paste(st$waiting, collapse = ' '))),
    if (!is.null(s$from)) sp_tag('p', sp_tag('strong', 'Rebuilds, from the first chunk: '), paste(vapply(unlist(s$from), repo_link, character(1)), collapse = ', ')))
  if (is.null(rec)) body <- c(body, sp_tag('p', 'This step has an entry and no record: it hasn\'t been run, or its last run stopped before the end.', class = 'sp-muted'))
  else {
    # the picture and small tables the step drew itself
    for (o in rec$outputs) if (identical(o$role, 'picture') && file.exists(o$path)) {
      body <- c(body, if (grepl('\\.svg$', o$path)) sp_tag('div', paste(readLines(o$path, warn = FALSE), collapse = '\n'), class = 'sp-picture')
                      else sprintf('<div class="sp-picture"><img src="%s" alt="%s"></div>', sub(paste0(file.path('docs/chunks', chunk), '/'), '', o$path, fixed = TRUE), sp_esc(o$alt %||% '')),
                if (!is.null(o$alt)) sp_tag('p', sp_esc(o$alt), class = 'sp-muted'))
    }
    for (o in rec$outputs) if (identical(o$where, 'card') && grepl('\\.csv$', o$path) && file.exists(o$path)) {
      t <- utils::head(readr::read_csv(o$path, show_col_types = FALSE), 30)
      body <- c(body, sp_tag('p', sp_tag('strong', sp_esc(gsub('_', ' ', sub('\\.csv$', '', basename(o$path)))))), sp_table(as.data.frame(lapply(t, sp_esc)), gsub('_', ' ', names(t))))
    }
    # checks
    ck <- do.call(rbind, lapply(rec$checks, function(k) data.frame(
      result = sprintf('<span class="sp-%s">%s</span>', if (isTRUE(k$pass)) 'pass' else 'fail', if (isTRUE(k$pass)) '✓ pass' else '✕ fail'),
      check = paste0(sp_esc(k$name), if (isTRUE(k$every_step)) ' <span class="sp-muted">(made on every step)</span>' else ''),
      detail = sp_esc(paste(c(k$detail, if (!is.null(k$threshold) && is.null(k$detail)) paste('tolerance', k$threshold)), collapse = ' ')))))
    # checks the step couldn't make, because a person's part isn't there yet
    if (length(rec$waiting)) ck <- rbind(ck, data.frame(result = '<span class="sp-muted">◌ waiting</span>', check = sp_esc(unlist(rec$waiting)),
                                                        detail = 'Needs a person. The step ran without this check.'))
    body <- c(body, sp_tag('h4', 'Checks'), sp_table(ck, c('Result', 'Check', 'Detail')))
    if (length(rec$notes)) body <- c(body, sp_tag('h4', 'Counts and notes'),
      sp_table(data.frame(a = sp_esc(names(rec$notes)), b = vapply(rec$notes, function(v) sp_esc(paste(unlist(v), collapse = '; ')), character(1))), c('What', 'Value')))
    if (length(s$choices)) body <- c(body, sp_tag('h4', 'Choices'), sp_table(do.call(rbind, lapply(s$choices, function(ch) data.frame(
      a = sp_esc(ch$name), b = sp_esc(ch$default %||% ''), c = sp_esc(paste(unlist(ch$alternatives), collapse = '; '))))),
      c('Choice', 'Used', 'Alternatives')))
    # reads and writes
    io <- function(items, kind) do.call(rbind, lapply(items, function(i) data.frame(
      a = kind, b = paste0(if (kind == 'writes' || !is.null(i$from_step)) page_link(i$path) else if (identical(i$in_repo, FALSE)) sp_tag('code', sp_esc(i$path)) else repo_link(i$path),
                           if (!is.null(i$pattern)) sprintf(' <span class="sp-muted">(files matching <code>%s</code>)</span>', sp_esc(i$pattern)) else '',
                           if (identical(i$where, 'local')) ' <span class="sp-muted">(not published: rerun the step to make it)</span>' else '',
                           # a download: where it came from, its licence, and whether a copy is kept in the repo
                           if (!is.null(i$url)) sprintf('<br><span class="sp-muted">Downloaded %s from <a href="%s">%s</a>. Licence: %s. %s</span>', sp_esc(i$fetched %||% ''), sp_esc(i$url),
                             sp_esc(sub('^[a-z]+://([^/]*)/.*$', '\\1', i$url)),
                             if (!is.null(i$licence_seen_at)) sprintf('<a href="%s">%s</a>', sp_esc(i$licence_seen_at), sp_esc(i$licence)) else sp_esc(i$licence %||% 'not given'),
                             if (isTRUE(i$in_repo)) 'A copy is kept in the repo.' else sprintf('Not kept in the repo: %s. Rerun the step to fetch it.', sp_esc(i$in_repo_why %||% ''))) else ''),
      c = if (!is.null(i$from_step)) sprintf('<a href="#step-%s">%s</a>', sp_slug(i$from_step), sp_esc(i$from_step)) else '',
      d = if (!is.null(i$rows)) sprintf('%s rows, %s columns', format(i$rows, big.mark = ','), i$cols) else if (!is.null(i$bytes)) step_size(as.numeric(i$bytes)) else '',
      e = if (i$path %in% c(st$stale, st$moved)) '<span class="sp-fail">changed since the run</span>' else if (i$path %in% st$absent) 'not on this machine' else '')))
    files <- rbind(io(rec$code, 'code'), io(rec$inputs, 'reads'), io(rec$outputs, 'writes'))
    body <- c(body, sp_tag('h4', 'What it reads and writes'), sp_table(files, c('', 'File', 'From step', 'Size', 'Now')))
    # who made it, who checked it
    assured <- if (length(s$assured_by)) paste(vapply(s$assured_by, function(a) sprintf('%s (%s, %s%s)', a$who %||% '?', a$kind %||% '?', a$date %||% 'no date',
      if (identical(a$fingerprint, rec$fingerprint)) '' else ', an earlier version'), character(1)), collapse = '; ') else 'nobody yet'
    body <- c(body, sp_tag('h4', 'Who made it, and who has checked it'),
      field('Produced by:', s$produced_by), field('Assured by:', assured),
      field('Explained by Dan, without the AI:', if (isTRUE(s$explained)) 'yes' else 'not yet'),
      sp_tag('p', class = 'sp-muted', sprintf('Run %s UTC in %s seconds, R %s. Record version %s. %s', sp_esc(rec$run$finished), rec$run$seconds, sp_esc(rec$run$r),
        sprintf('<code>%s</code>', substr(rec$fingerprint, 1, 8)),
        if (!isTRUE(st$in_git)) 'This copy of the repo has no git history, so commits weren\'t checked.'
        else if (st$committed$ok) 'This step is committed: the last commit holds the code that made this record.'
        else sprintf('<span class="sp-fail">Not committed when this page was built:</span> %s.', sp_esc(paste(st$committed$add, collapse = ', '))))),
      sp_tag('p', repo_link(s$script, if (isTRUE(st$in_git) && st$committed$ok) step_git(c('rev-parse', '--short', 'HEAD'))), ' · ', page_link(step_record_path(chunk, s$id))))
  }
  sprintf('<details class="sp-card sp-%s" id="step-%s">%s<div class="sp-body">%s</div></details>', st$status, sp_slug(s$id), head, paste(body, collapse = '\n'))
}

steps_page <- function(chunk) {
  plan <- step_plan(chunk)
  # a chunk that has just been started has no entries yet
  if (!length(plan$steps)) return('<div class="steps-page"><p><strong>No steps yet.</strong> A step appears here once it has an entry in the chunk\'s <code>steps.yml</code>.</p></div>')
  status <- steps_status(chunk, plan)
  g <- steps_graph(plan, status)
  stt <- dag_statuses()
  kinds <- data.frame(kind = c('step', 'route'), label = c('reads from, as recorded', 'depended on, in the first chunk'),
                      colour = c('#666666', '#8a8a8a'), dash = c('', '5 4'), stringsAsFactors = FALSE)
  svg <- dag_svg(g$nodes, g$edges, g$groups, edge_kinds = kinds, label = paste0(plan$title %||% chunk, ': the steps and what each depends on'))
  counts <- table(factor(vapply(status, function(s) s$status, character(1)), levels = stt$status))
  said <- paste(sprintf('%d %s', counts[counts > 0], tolower(stt$label[counts > 0])), collapse = ', ')
  n_stale <- sum(vapply(status, function(s) 'stale' %in% s$flags, logical(1)))
  summary <- sprintf('<p class="sp-summary"><strong>%d %s so far:</strong> %s%s.%s</p>', length(plan$steps), if (length(plan$steps) == 1) 'step' else 'steps', said,
                     if (n_stale) sprintf(' (%d stale)', n_stale) else '',
                     if (!is.null(g$todo)) sprintf(' <strong>%d of the %d scripts on the route</strong> have no step yet.', nrow(g$todo), nrow(g$route_nodes)) else '')
  cards <- vapply(plan$order, function(id) steps_card(chunk, plan, plan$steps[[id]], status[[id]]), character(1))
  todo <- ''
  if (!is.null(g$todo) && nrow(g$todo)) {
    needs <- vapply(g$todo$id, function(i) paste(g$route_nodes$label[match(g$route_edges$from[g$route_edges$to == i], g$route_nodes$id)], collapse = '; '), character(1))
    rows <- data.frame(a = sprintf('<span id="todo-%s"><a href="%s/blob/%s/%s">%s</a></span>', sp_slug(g$todo$id), plan$repo, plan$branch %||% 'master', g$todo$path, sp_esc(g$todo$label)),
                       b = sp_esc(g$todo$title), c = sp_esc(g$todo$group_title), d = sp_esc(needs))
    todo <- paste0(sp_tag('h2', 'Not started yet'), sp_tag('p', plan$route$title %||% 'The route', ' with no step here yet, and what each depends on there.'),
                   sp_tag('div', sp_table(rows, c('Script', 'What it does', 'Group', 'Depends on')), class = 'sp-todo'))
  }
  css <- '<style>
.steps-page svg.dag { max-width: 100%; height: auto; }
.steps-page svg.dag a { text-decoration: none; }
.steps-page .sp-graph { overflow-x: auto; border: 1px solid #e7e7e7; border-radius: 6px; margin: 0.8rem 0 0.4rem;
  position: relative; left: 50%; transform: translateX(-50%); width: min(1400px, 96vw); }
.steps-page .sp-graph svg.dag { min-width: 1000px; display: block; margin: 0 auto; }
.steps-page .sp-key { display: flex; flex-wrap: wrap; gap: 0.3rem 1.1rem; font-size: 0.85rem; color: #666; margin: 0 0 1.4rem; }
.steps-page .sp-key span { display: inline-flex; align-items: center; gap: 0.3rem; }
.steps-page .sp-todo td:first-child { white-space: nowrap; }
.steps-page .dag-node { cursor: pointer; }
.steps-page svg.dag.lit .dag-edge { stroke-opacity: 0.12; }
.steps-page svg.dag.lit .dag-edge.on { stroke-opacity: 1; stroke-width: 2.4; }
.steps-page svg.dag.lit .dag-node { opacity: 0.4; }
.steps-page svg.dag.lit .dag-node.on { opacity: 1; }
.steps-page .sp-card { border: 1px solid #e7e7e7; border-radius: 6px; margin: 0.5rem 0; background: #fff; }
.steps-page .sp-card > summary { padding: 0.55rem 0.8rem; cursor: pointer; display: flex; gap: 0.5rem; align-items: baseline; flex-wrap: wrap; }
.steps-page .sp-sym { flex: none; align-self: center; }
.steps-page .sp-id { font-family: SFMono-Regular, Menlo, Consolas, monospace; font-size: 0.85em; color: #666; }
.steps-page .sp-title { font-weight: 600; }
.steps-page .sp-status { margin-left: auto; font-size: 0.85em; color: #666; }
.steps-page .sp-body { padding: 0.2rem 0.9rem 0.8rem; border-top: 1px solid #e7e7e7; }
.steps-page .sp-body h4 { font-size: 0.95rem; margin: 1.1rem 0 0.4rem; }
.steps-page .sp-picture { overflow-x: auto; margin: 0.8rem 0 0.3rem; }
.steps-page .sp-picture img { max-width: 100%; }
.steps-page .sp-table { font-size: 0.85rem; width: 100%; margin-bottom: 0.6rem; border-collapse: collapse; }
.steps-page .sp-table th { text-align: left; color: #666; font-weight: 600; border-bottom: 1px solid #c2c2c2; padding: 0.25rem 0.5rem 0.25rem 0; }
.steps-page .sp-table td { border-bottom: 1px solid #e7e7e7; padding: 0.25rem 0.5rem 0.25rem 0; vertical-align: top; }
.steps-page .sp-muted { color: #666; font-size: 0.85em; }
.steps-page .sp-wait { border-left: 3px solid #191919; padding: 0.15rem 0 0.15rem 0.6rem; }
.steps-page .sp-pass { color: #006c10; white-space: nowrap; }
.steps-page .sp-fail { color: #b3261e; font-weight: 600; white-space: nowrap; }
</style>'
  js <- '<script>
(function () {
  var open = function () {
    var el = location.hash && document.getElementById(location.hash.slice(1));
    if (!el) return;
    var card = el.closest("details"); if (card) card.open = true;
    el.scrollIntoView({ block: "start" });
  };
  window.addEventListener("hashchange", open); window.addEventListener("load", open);
  document.querySelectorAll(".sp-graph svg.dag").forEach(function (svg) {
    svg.querySelectorAll(".dag-node").forEach(function (node) {
      var id = node.getAttribute("data-id");
      node.addEventListener("mouseenter", function () {
        svg.classList.add("lit"); node.classList.add("on");
        svg.querySelectorAll(".dag-edge").forEach(function (e) {
          var from = e.getAttribute("data-from"), to = e.getAttribute("data-to");
          if (from !== id && to !== id) return;
          e.classList.add("on");
          var other = svg.querySelector(".dag-node[data-id=\\"" + (from === id ? to : from) + "\\"]"); if (other) other.classList.add("on");
        });
      });
      node.addEventListener("mouseleave", function () {
        svg.classList.remove("lit"); svg.querySelectorAll(".on").forEach(function (e) { e.classList.remove("on"); });
      });
    });
  });
})();
</script>'
  key <- sp_tag('p', class = 'sp-key', sp_tag('strong', 'What the symbols mean:'), paste(sprintf(
    '<span><svg viewBox="0 0 14 14" width="14" height="14" aria-hidden="true">%s</svg>%s</span>', vapply(stt$status, dag_symbol, character(1), x = 7, y = 7), sp_esc(stt$label)), collapse = ''))
  paste(c(css, '<div class="steps-page">', summary, sp_tag('div', svg, class = 'sp-graph'), key,
          sp_tag('h2', 'The steps'), cards, todo, '</div>', js), collapse = '\n')
}
