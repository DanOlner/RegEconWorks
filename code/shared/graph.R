# Draws a dependency graph as an SVG, in base R.
# Written by Claude Code (Claude Fable 5.2) for Dan Olner, 26 November 2026.
#
# The picture reads left to right: a box sits to the right of everything it depends on. Boxes are grouped into
# horizontal bands. Used by the step-through page (code/shared/build_steps_page.R) and by any step that
# wants to draw a graph as its picture.
#
#   dag_svg(nodes, edges, groups)   the SVG, as one string
#     nodes   data frame: id, label, and optionally sub (second line), group, status, href, tip, and mark
#             (a few words drawn as a pill on the box's top edge, such as "needs a person")
#     edges   data frame: from, to, and optionally kind
#     groups  data frame: group, title, in the order the bands should appear
#
# Colours are from the dataviz skill's reference palette: its status colours for a box's status, and its
# first three categorical colours for kinds of link. Status is never shown by colour alone: each box also
# has a symbol and says its status in words.

dag_ink <- list(text = '#191919', text2 = '#666666', line = '#c2c2c2', hair = '#e7e7e7', band = '#f9f9f9', surface = '#ffffff')

dag_statuses <- function() data.frame(
  status = c('planned', 'entered', 'run', 'machine', 'person', 'failing'),
  label  = c('Not started', 'Entry written, not run', 'Run, no checks of its own', 'Machine-checked', 'Checked by a person', 'Failing'),
  short  = c('not started', 'entry written', 'run, unchecked', 'machine-checked', 'person-checked', 'failing'),
  colour = c('#8a8a8a', '#8a8a8a', '#8a8a8a', '#fbb315', '#0aac23', '#dc3c3d'),
  stringsAsFactors = FALSE)

dag_esc <- function(x) { x <- gsub('&', '&amp;', x, fixed = TRUE); x <- gsub('<', '&lt;', x, fixed = TRUE); x <- gsub('>', '&gt;', x, fixed = TRUE); gsub('"', '&quot;', x, fixed = TRUE) }

# The symbol for a status, centred on (x, y). Each status has its own shape.
dag_symbol <- function(status, x, y) {
  col <- dag_statuses()$colour[match(status, dag_statuses()$status)]
  f <- function(...) sprintf(...)
  switch(status,
    planned = f('<circle cx="%.1f" cy="%.1f" r="4" fill="none" stroke="%s" stroke-width="1.5" stroke-dasharray="2 1.6"/>', x, y, col),
    entered = f('<rect x="%.1f" y="%.1f" width="8" height="8" fill="none" stroke="%s" stroke-width="1.5"/>', x - 4, y - 4, col),
    run     = f('<circle cx="%.1f" cy="%.1f" r="4.5" fill="%s"/>', x, y, col),
    machine = f('<rect x="%.1f" y="%.1f" width="7.6" height="7.6" fill="%s" transform="rotate(45 %.1f %.1f)"/>', x - 3.8, y - 3.8, col, x, y),
    person  = f('<circle cx="%.1f" cy="%.1f" r="5.5" fill="%s"/><path d="M%.1f %.1f l2.2 2.3 l4 -4.6" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>', x, y, col, x - 3, y + 0.2),
    failing = f('<circle cx="%.1f" cy="%.1f" r="5.5" fill="%s"/><path d="M%.1f %.1f l5 5 m0 -5 l-5 5" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/>', x, y, col, x - 2.5, y - 2.5),
    '')
}

# Drop a link when a longer route already joins the same two boxes, so the picture shows the sequence.
dag_reduce <- function(edges) {
  if (!nrow(edges)) return(edges)
  kids <- split(edges$to, edges$from)
  reach <- new.env()
  below <- function(n) {
    if (!is.null(reach[[n]])) return(reach[[n]])
    k <- kids[[n]]; r <- unique(c(k, unlist(lapply(k, below))))
    reach[[n]] <- if (is.null(r)) character() else r
    reach[[n]]
  }
  keep <- vapply(seq_len(nrow(edges)), function(i) {
    others <- setdiff(kids[[edges$from[i]]], edges$to[i])
    !any(vapply(others, function(o) edges$to[i] %in% below(o), logical(1)))
  }, logical(1))
  edges[keep, , drop = FALSE]
}

# A box's column: one more than the furthest-right box it depends on.
dag_layers <- function(ids, edges) {
  layer <- setNames(rep(0L, length(ids)), ids)
  for (pass in seq_len(length(ids) + 1)) {
    moved <- FALSE
    for (i in seq_len(nrow(edges))) if (layer[[edges$to[i]]] < layer[[edges$from[i]]] + 1L) { layer[[edges$to[i]]] <- layer[[edges$from[i]]] + 1L; moved <- TRUE }
    if (!moved) return(layer)
  }
  stop('dag_layers: the links go round in a circle', call. = FALSE)
}

dag_svg <- function(nodes, edges, groups = NULL, reduce = TRUE, edge_kinds = NULL, label = 'Dependency graph',
                    node_w = 144, node_h = 40, col_gap = 40, row_gap = 9, band_pad = 9, label_w = 118) {
  nodes <- as.data.frame(nodes, stringsAsFactors = FALSE); edges <- as.data.frame(edges, stringsAsFactors = FALSE)
  for (col in c('sub', 'status', 'href', 'tip', 'group', 'mark')) if (is.null(nodes[[col]])) nodes[[col]] <- NA_character_
  if (is.null(edges$kind)) edges$kind <- rep('link', nrow(edges))
  edges <- edges[edges$from %in% nodes$id & edges$to %in% nodes$id & edges$from != edges$to, , drop = FALSE]
  edges <- edges[!duplicated(edges[c('from', 'to')]), , drop = FALSE]
  n_all <- nrow(edges)
  if (reduce) edges <- dag_reduce(edges)
  if (is.null(edge_kinds)) edge_kinds <- data.frame(kind = 'link', label = 'depends on', colour = dag_ink$text2, dash = '', stringsAsFactors = FALSE)
  nodes$group[is.na(nodes$group) | nodes$group == ''] <- '(no group)'
  if (is.null(groups)) groups <- data.frame(group = unique(nodes$group), title = unique(nodes$group), stringsAsFactors = FALSE)
  groups <- groups[groups$group %in% nodes$group, , drop = FALSE]
  stray <- setdiff(unique(nodes$group), groups$group)
  if (length(stray)) groups <- rbind(groups, data.frame(group = stray, title = stray, stringsAsFactors = FALSE))

  # where each box goes
  nodes$layer <- dag_layers(nodes$id, edges)[nodes$id]
  nodes$row <- ave(seq_len(nrow(nodes)), nodes$group, nodes$layer, FUN = seq_along) - 1L
  rows <- vapply(groups$group, function(g) max(nodes$row[nodes$group == g]) + 1L, integer(1))
  band_h <- rows * (node_h + row_gap) - row_gap + 2 * band_pad
  legend_h <- 30
  band_top <- legend_h + c(0, cumsum(band_h))[seq_along(band_h)]; names(band_top) <- groups$group
  nodes$x <- label_w + nodes$layer * (node_w + col_gap)
  nodes$y <- band_top[nodes$group] + band_pad + nodes$row * (node_h + row_gap)
  W <- label_w + (max(nodes$layer) + 1) * (node_w + col_gap) - col_gap + 10
  H <- legend_h + sum(band_h) + 4
  st <- dag_statuses()
  out <- character()
  add <- function(...) out[length(out) + 1] <<- sprintf(...)

  add('<svg xmlns="http://www.w3.org/2000/svg" class="dag" viewBox="0 0 %d %d" width="%d" role="img" aria-label="%s" font-family="-apple-system, BlinkMacSystemFont, \'Segoe UI\', Roboto, Helvetica, Arial, sans-serif">', W, H, W, dag_esc(label))
  add('<defs>%s</defs>', paste(sprintf('<marker id="arrow-%s" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0.5 L8 4 L0 7.5 z" fill="%s"/></marker>',
                                       edge_kinds$kind, edge_kinds$colour), collapse = ''))
  add('<rect width="%d" height="%d" fill="%s"/>', W, H, dag_ink$surface)

  # legend: the statuses and kinds of link that are in the picture
  lx <- 6
  for (s in st$status[st$status %in% nodes$status]) {
    lab <- st$label[st$status == s]
    add('%s<text x="%.1f" y="19" font-size="11.5" fill="%s">%s</text>', dag_symbol(s, lx + 6, 15), lx + 16, dag_ink$text2, dag_esc(lab))
    lx <- lx + 34 + nchar(lab) * 6.6
  }
  for (k in edge_kinds$kind[edge_kinds$kind %in% edges$kind]) {
    ek <- edge_kinds[edge_kinds$kind == k, ]
    add('<path d="M%.1f 15 h26" stroke="%s" stroke-width="2" %s marker-end="url(#arrow-%s)"/><text x="%.1f" y="19" font-size="11.5" fill="%s">%s</text>',
        lx, ek$colour, if (nzchar(ek$dash)) sprintf('stroke-dasharray="%s"', ek$dash) else '', k, lx + 33, dag_ink$text2, dag_esc(ek$label))
    lx <- lx + 52 + nchar(ek$label) * 6.6
  }

  # bands
  for (i in seq_len(nrow(groups))) {
    add('<rect x="0" y="%.1f" width="%d" height="%.1f" fill="%s"/><path d="M0 %.1f H%d" stroke="%s"/>',
        band_top[i], W, band_h[i], if (i %% 2) dag_ink$band else dag_ink$surface, band_top[i], W, dag_ink$hair)
    lines <- strwrap(groups$title[i], width = 17)
    add('<text x="8" y="%.1f" font-size="11.5" font-weight="600" fill="%s">%s</text>', band_top[i] + band_pad + 12, dag_ink$text,
        paste(sprintf('<tspan x="8" dy="%s">%s</tspan>', c('0', rep('13.5', length(lines) - 1)), dag_esc(lines)), collapse = ''))
  }

  # links, under the boxes
  for (i in seq_len(nrow(edges))) {
    a <- nodes[match(edges$from[i], nodes$id), ]; b <- nodes[match(edges$to[i], nodes$id), ]
    ek <- edge_kinds[match(edges$kind[i], edge_kinds$kind), ]
    x1 <- a$x + node_w; y1 <- a$y + node_h / 2; x2 <- b$x - 2; y2 <- b$y + node_h / 2; bend <- max(col_gap * 0.6, (x2 - x1) * 0.45)
    add('<path class="dag-edge" data-from="%s" data-to="%s" d="M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f" fill="none" stroke="%s" stroke-width="1.6" stroke-opacity="0.8" %s marker-end="url(#arrow-%s)"/>',
        dag_esc(a$id), dag_esc(b$id), x1, y1, x1 + bend, y1, x2 - bend, y2, x2, y2, ek$colour, if (nzchar(ek$dash)) sprintf('stroke-dasharray="%s"', ek$dash) else '', ek$kind)
  }

  # boxes
  # shorten a label to fit a width in pixels, from rough character widths (the full text is in the tooltip)
  fit <- function(s, px, size, bold = FALSE) {
    ch <- strsplit(s, '')[[1]]
    w <- ifelse(ch %in% c('i', 'l', 'j', 't', 'f', 'r', 'I', '1', ' ', '.', ',', ':', "'"), 0.34, ifelse(ch %in% c('m', 'w', 'M', 'W'), 0.86, ifelse(ch %in% LETTERS, 0.68, 0.57))) * size * if (bold) 1.06 else 1
    if (sum(w) <= px) return(s)
    paste0(trimws(paste(ch[cumsum(w) <= px - 0.9 * size], collapse = '')), '…')
  }
  for (i in seq_len(nrow(nodes))) {
    n <- nodes[i, ]; has_status <- !is.na(n$status) && n$status %in% st$status
    col <- if (has_status) st$colour[st$status == n$status] else dag_ink$line
    dashed <- has_status && n$status == 'planned'
    if (!is.na(n$href)) add('<a href="%s">', dag_esc(n$href))
    add('<g class="dag-node" data-id="%s"><title>%s</title>', dag_esc(n$id), dag_esc(if (is.na(n$tip)) n$label else n$tip))
    add('<rect x="%.1f" y="%.1f" width="%d" height="%d" rx="5" fill="%s" stroke="%s" stroke-width="1" %s/>', n$x, n$y, node_w, node_h, dag_ink$surface,
        if (dashed) '#8a8a8a' else dag_ink$line, if (dashed) 'stroke-dasharray="4 3"' else '')
    if (has_status && !dashed) add('<path d="M%.1f %.1f v%d" stroke="%s" stroke-width="5" stroke-linecap="round"/>', n$x + 3.5, n$y + 5, node_h - 10, col)
    tx <- n$x + 12
    sub <- if (!is.na(n$sub)) n$sub else if (has_status) st$short[st$status == n$status] else NA
    if (is.na(sub)) add('<text x="%.1f" y="%.1f" font-size="12" font-weight="600" fill="%s">%s</text>', tx, n$y + node_h / 2 + 4, dag_ink$text, dag_esc(fit(n$label, node_w - 20, 12, TRUE)))
    else {
      add('<text x="%.1f" y="%.1f" font-size="12" font-weight="600" fill="%s">%s</text>', tx, n$y + 16, dag_ink$text, dag_esc(fit(n$label, node_w - 20, 12, TRUE)))
      if (has_status) add('%s', dag_symbol(n$status, tx + 5, n$y + 28.5))
      add('<text x="%.1f" y="%.1f" font-size="10.5" fill="%s">%s</text>', tx + if (has_status) 14 else 0, n$y + 32, dag_ink$text2, dag_esc(fit(sub, node_w - if (has_status) 34 else 20, 10.5)))
    }
    # a mark: a few words in a pill on the box's top edge, at the right. It sits 8 px above the edge and 4 below:
    # that clears the label inside the box, and stays within the gap to the box or band above
    if (!is.na(n$mark) && nzchar(n$mark)) {
      mw <- nchar(n$mark) * 5 + 14
      add('<rect x="%.1f" y="%.1f" width="%.1f" height="12" rx="6" fill="%s" stroke="%s" stroke-width="1.2"/><text x="%.1f" y="%.1f" font-size="9" font-weight="600" fill="%s" text-anchor="middle">%s</text>',
          n$x + node_w - mw - 6, n$y - 8, mw, dag_ink$surface, dag_ink$text, n$x + node_w - 6 - mw / 2, n$y + 1.2, dag_ink$text, dag_esc(n$mark))
    }
    add('</g>')
    if (!is.na(n$href)) add('</a>')
  }
  add('</svg>')
  structure(paste(out, collapse = '\n'), drawn = nrow(edges), links = n_all)
}
