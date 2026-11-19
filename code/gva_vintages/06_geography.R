# STEP 6: matching the areas across geography changes
#
# The files use four geographies:
#   NUTS 2013   December 2017 (levels 1 and 2 only)
#   NUTS 2016   December 2018, December 2019
#   ITL 2021    May 2021 to April 2024
#   ITL 2025    April 2025 on
# For each break (2013 to 2016 at levels 2 and 1; 2016 to 2021 and 2021 to 2025 at levels 3, 2 and 1) the areas are
# compared four ways, as planned (gva_vintages_plan.md, section 3):
#   1. borders: overlaps measured both ways on land both files cover, slivers told from real overlaps, groups, and
#      each group's outer border tested (functions_geography.R). The borders have the final say
#   2. codes and names
#   3. ONS's lookups (2021 to 2025 only): its ITL3 2021 to 2025 lookup, and linking areas that share a local authority
#   4. data: each group's total GVA in the last edition on the old areas against the first on the new, for the years
#      both cover, compared with the same gap for unchanged areas (ordinary revisions)
# The reject rule (Dan, 18 November 2026): an area keeps a series of its own across a break only if its borders are
# unchanged (one old area, one new, each covering at least 99% of the other, leftovers only slivers). Otherwise it
# counts only inside its group, and only if the group's outer border passes the same test.
# Sliver: under 1% of both areas, under 1 km2, and gone when shrunk inwards by 100 m. The 99% cut-off is checked
# against the spread of overlap shares, printed below.
# Writes docs/chunks/gva_vintages/outputs/:
#   geo_groups.csv   break x level x group: old and new areas, type, outer-border cover, verdict, and the other checks
#   geo_areas.csv    break x level x area: what happens to the area's series across the break
#   geo_pieces.csv   every real overlap (not slivers), with its share of each area
#   geo_share_spread.csv   how overlap shares are spread, slivers included
# Run from the project root:  Rscript code/gva_vintages/06_geography.R
source('code/gva_vintages/functions.R')
source('code/gva_vintages/functions_geography.R')
options(width = 220, dplyr.summarise.inform = FALSE)

cutoff <- 0.99

cat('Tests on made-up squares:\n')
test_geography_functions()

# BOUNDARIES AND DATA----

files <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE) %>% filter(final) %>% arrange(data_to)
geog_of <- function(edition) case_when(edition == 'Dec 2017' ~ 'NUTS 2013', edition %in% c('Dec 2018', 'Dec 2019') ~ 'NUTS 2016',
                                       edition %in% c('Apr 2025', 'Sep 2026') ~ 'ITL 2025', TRUE ~ 'ITL 2021')
files <- files %>% mutate(geography = geog_of(edition))
totals <- open_ons() %>% filter(measure == 'cp', industry == 'Total', version %in% files$version) %>%
  select(version, level, area_code, area_name, year, value) %>% collect() %>% left_join(files %>% select(version, edition), by = 'version')


level3 <- set_names(map(geography_files$geography, load_geography), geography_files$geography)
# NUTS 2013 is Great Britain only: add Northern Ireland (one level-2 area, unchanged) from the NUTS 2016 file
ni <- level3[['NUTS 2016']] %>% filter(str_starts(code, 'UKN')) %>% dissolve_level(2)
shapes <- function(geog, level) {
  s <- dissolve_level(level3[[geog]], level)
  if (geog == 'NUTS 2013') s <- bind_rows(s, if (level == 2) ni else dissolve_level(ni %>% mutate(code = paste0(code, '0')), 1))
  # Level 2 and 1 areas take their names from the data (the boundary file names only level 3)
  if (level < 3) {
    dn <- totals %>% filter(edition %in% files$edition[files$geography == geog], level == !!level) %>%
      arrange(desc(edition)) %>% distinct(code = area_code, .keep_all = TRUE) %>%
      transmute(code, data_name = str_squish(str_remove_all(area_name, '\\[note [0-9]+\\]|[0-9]+$')))
    s <- s %>% left_join(dn, by = 'code') %>% mutate(name = coalesce(data_name, name)) %>% select(-data_name)
  }
  s
}

# The breaks: the last edition on the old areas and the first on the new
breaks <- tribble(
  ~break_name,               ~old_geog,   ~new_geog,   ~old_ed,    ~new_ed,    ~levels,
  'NUTS 2013 to NUTS 2016',  'NUTS 2013', 'NUTS 2016', 'Dec 2017', 'Dec 2018', list(2:1),
  'NUTS 2016 to ITL 2021',   'NUTS 2016', 'ITL 2021',  'Dec 2019', 'May 2021', list(3:1),
  'ITL 2021 to ITL 2025',    'ITL 2021',  'ITL 2025',  'Apr 2024', 'Apr 2025', list(3:1))

or_dash <- function(x) if (x == '') '-' else x
# Codes in the data must all have a boundary, and the reverse (the data also hold the UK, England, Extra-Regio)
cat('\nArea codes in the data with no boundary, and boundaries with no data:\n')
for (g in unique(files$geography)) for (lv in 1:3) {
  eds <- files$edition[files$geography == g]
  d <- totals %>% filter(edition %in% eds, level == lv) %>% distinct(area_code)
  if (!nrow(d)) next
  b <- shapes(g, lv)$code
  extra <- setdiff(d$area_code, b); extra <- extra[!str_detect(extra, '^(UK|TLB|UK0|TLZ|UKZ|UKX)[A-Z]?$|Z$|ZZ$')]
  cat(sprintf('  %s level %d: %d in data, %d boundaries; data only: %s; boundary only: %s\n', g, lv, nrow(d), length(b),
              or_dash(paste(extra, collapse = ' ')), or_dash(paste(setdiff(b, d$area_code), collapse = ' '))))
}

# THE BORDER CHECK----

# Named exceptions: pieces the border test counts as real that aren't land changing hands. Each is checked by code
# against a box it must lie in, so a later file can't slip through under the same name
exceptions <- tribble(
  ~break_name,            ~level, ~old,    ~new,    ~lon_min, ~lon_max, ~lat_min, ~lat_max, ~reason,
  'ITL 2021 to ITL 2025', 3,      'TLN0B', 'TLN0D', -6.65,    -6.25,    54.47,    54.76,
  'the council line through Lough Neagh is drawn differently in the two files: a thin strip of water over 1 km2 long, not land')
apply_exceptions <- function(pieces, b, lv) {
  ex <- exceptions %>% filter(break_name == b, level == lv)
  pieces$exception <- NA_character_
  for (i in seq_len(nrow(ex))) {
    k <- which(pieces$old == ex$old[i] & pieces$new == ex$new[i])
    if (length(k) != 1) stop('Exception not found: ', ex$old[i], ' to ', ex$new[i])
    cen <- st_coordinates(st_transform(st_centroid(st_geometry(pieces)[k]), 4326))
    if (cen[1] < ex$lon_min[i] || cen[1] > ex$lon_max[i] || cen[2] < ex$lat_min[i] || cen[2] > ex$lat_max[i])
      stop('Exception ', ex$old[i], ' to ', ex$new[i], ' is no longer where its reason says (', round(cen[1], 3), ', ', round(cen[2], 3), ')')
    pieces$sliver[k] <- TRUE; pieces$exception[k] <- ex$reason[i]
    cat(sprintf('  Exception applied: %s to %s, %.2f km2 at %.3f, %.3f: %s\n', ex$old[i], ex$new[i], pieces$area_km2[k], cen[1], cen[2], ex$reason[i]))
  }
  pieces
}

runs <- breaks %>% unnest_longer(levels) %>% unnest_longer(levels) %>% rename(level = levels)
results <- pmap(runs, \(break_name, old_geog, new_geog, old_ed, new_ed, level) {
  old <- shapes(old_geog, level); new <- shapes(new_geog, level); t0 <- Sys.time()
  pieces <- overlap_pieces(old, new) %>% apply_exceptions(break_name, level)
  groups <- describe_groups(pieces, old, new, cutoff = cutoff) %>% mutate(break_name = break_name, level = level)
  cat(sprintf('  %s, level %d: %d pieces, %d groups (%.1f s)\n', break_name, level, nrow(pieces), nrow(groups), as.numeric(Sys.time() - t0, units = 'secs')))
  list(pieces = pieces %>% st_drop_geometry() %>% mutate(break_name = break_name, level = level), groups = groups,
       names = bind_rows(old %>% st_drop_geometry() %>% mutate(side = 'old'), new %>% st_drop_geometry() %>% mutate(side = 'new')) %>%
         mutate(break_name = break_name, level = level))
})
pieces <- map_dfr(results, 'pieces'); groups <- map_dfr(results, 'groups'); bnames <- map_dfr(results, 'names')

# The spread of overlap shares: they should bunch near 0 and near 1, with a clear gap
spread <- pieces %>% mutate(larger_share = pmax(share_of_old, share_of_new),
                            band = cut(larger_share, c(0, 0.001, 0.01, 0.05, 0.25, 0.5, 0.75, 0.95, 0.99, 0.999, 1.0001), right = FALSE)) %>%
  count(break_name, level, sliver, band) %>% arrange(break_name, level, band)
write_output(spread, 'geo_share_spread.csv')
cat('\nOverlap pieces by the larger of their two shares (slivers apart):\n')
print(spread %>% unite(col, sliver, band) %>% pivot_wider(names_from = col, values_from = n, values_fill = 0) %>% as.data.frame(), row.names = FALSE)
cat('\nReal overlaps (not slivers) whose shares fall between 1% and 99%: the ones that decide the groups\n')
print(pieces %>% filter(!sliver, pmax(share_of_old, share_of_new) < 0.99 | pmin(share_of_old, share_of_new) < 0.99) %>%
        count(break_name, level, name = 'real_partial_overlaps') %>% as.data.frame(), row.names = FALSE)
cat('\nSlivers: largest area and largest share\n')
print(pieces %>% filter(sliver) %>% group_by(break_name, level) %>%
        summarise(slivers = n(), max_km2 = round(max(area_km2), 3), max_share = round(max(pmax(share_of_old, share_of_new)), 5)) %>% as.data.frame(), row.names = FALSE)

# CODES AND NAMES----

plain <- function(x) str_squish(str_to_lower(str_remove_all(str_replace_all(x, '&', ' and '), '[^A-Za-z ]')))
nm <- function(b, lv, side, codes) bnames$name[bnames$break_name == b & bnames$level == lv & bnames$side == side][match(codes, bnames$code[bnames$break_name == b & bnames$level == lv & bnames$side == side])]
groups <- groups %>% mutate(
  old_names = pmap(list(break_name, level, old), \(b, lv, o) nm(b, lv, 'old', o)),
  new_names = pmap(list(break_name, level, new), \(b, lv, n) nm(b, lv, 'new', n)),
  codes_names = case_when(type != 'one to one' ~ NA_character_,
                          map2_lgl(old, new, identical) & map2_lgl(old_names, new_names, \(a, b) identical(plain(a), plain(b))) ~ 'same code and name',
                          map2_lgl(old, new, identical) ~ 'same code, new name',
                          map2_lgl(old_names, new_names, \(a, b) identical(plain(a), plain(b))) ~ 'new code, same name',
                          TRUE ~ 'new code and name'))

# ONS'S LOOKUPS (2021 to 2025, level 3)----

lookup_groups <- function(links) {
  g <- graph_from_data_frame(links %>% transmute(paste0('old:', old), paste0('new:', new)) %>% distinct(), directed = FALSE)
  comp <- components(g)$membership
  tibble(node = names(comp), lk_group = comp) %>% mutate(side = str_extract(node, '^[a-z]+'), code = str_remove(node, '^[a-z]+:'))
}
ons_lu <- get_lookup('ITL321_ITL325_UK_LU') %>% transmute(old = ITL321CD, new = ITL325CD)
lad_links <- lookup_itl2021() %>% distinct(lad, old = itl3) %>% inner_join(lookup_itl2025() %>% distinct(lad, new = itl3), by = 'lad', relationship = 'many-to-many')
# For each border group, does each lookup put exactly the same areas together?
same_partition <- function(groups_b, lk) {
  m <- lookup_groups(lk)
  map2_lgl(groups_b$old, groups_b$new, \(o, n) {
    ids <- unique(m$lk_group[(m$side == 'old' & m$code %in% o) | (m$side == 'new' & m$code %in% n)])
    if (length(ids) != 1) return(FALSE)
    setequal(m$code[m$lk_group == ids & m$side == 'old'], o) && setequal(m$code[m$lk_group == ids & m$side == 'new'], n)
  })
}
g3 <- groups$break_name == 'ITL 2021 to ITL 2025' & groups$level == 3
groups$ons_lookup_agrees <- NA; groups$lad_lookup_agrees <- NA
groups$ons_lookup_agrees[g3] <- same_partition(groups[g3, ], ons_lu)
groups$lad_lookup_agrees[g3] <- same_partition(groups[g3, ], lad_links)

# DATA TOTALS----

# Each group's total GVA (current prices, all industries) on each side, in the last edition on the old areas and the
# first on the new, for the years both cover. The gap is the median over years of new / old - 1
data_gap <- function(b, lv, o, n) {
  br <- breaks[breaks$break_name == b, ]
  yrs <- intersect(totals$year[totals$edition == br$old_ed], totals$year[totals$edition == br$new_ed])
  yrs <- yrs[yrs <= min(files$data_to[files$edition == br$old_ed]) - 1]   # balanced years only
  so <- totals %>% filter(edition == br$old_ed, level == lv, area_code %in% o, year %in% yrs) %>% group_by(year) %>% summarise(v = sum(value), k = n_distinct(area_code))
  sn <- totals %>% filter(edition == br$new_ed, level == lv, area_code %in% n, year %in% yrs) %>% group_by(year) %>% summarise(v = sum(value), k = n_distinct(area_code))
  if (!nrow(so) || !nrow(sn) || any(so$k != length(o)) || any(sn$k != length(n))) return(NA_real_)
  j <- inner_join(so, sn, by = 'year', suffix = c('_old', '_new'))
  median(j$v_new / j$v_old - 1)
}
groups <- groups %>% mutate(data_gap = pmap_dbl(list(break_name, level, old, new), data_gap))
# Ordinary revisions: the spread of gaps for unchanged areas in the same break and level
groups <- groups %>% group_by(break_name, level) %>%
  mutate(ordinary_p99 = quantile(abs(data_gap[verdict == 'unchanged']), 0.99, na.rm = TRUE),
         data_flag = !is.na(data_gap) & abs(data_gap) > pmax(0.05, ordinary_p99)) %>% ungroup()

# KNOWN CASES----

find_group <- function(b, lv, side, code) groups %>% filter(break_name == b, level == lv, map_lgl(.data[[side]], \(x) code %in% x))
check <- function(ok, what) if (!isTRUE(ok)) stop('Known case failed: ', what) else cat('  passed:', what, '\n')
cat('\nKnown cases:\n')
check(find_group('ITL 2021 to ITL 2025', 3, 'old', 'TLJ32')$verdict == 'unchanged', 'Southampton unchanged, 2021 to 2025')
dorset <- find_group('NUTS 2016 to ITL 2021', 3, 'old', 'UKK21')
check(setequal(dorset$old[[1]], c('UKK21', 'UKK22')) && dorset$verdict != 'unchanged', 'the Dorset pair changed, 2016 to 2021 (Christchurch moved)')
sww_code <- bnames %>% filter(break_name == 'ITL 2021 to ITL 2025', level == 3, side == 'old', plain(name) == 'south west wales') %>% pull(code)
check(find_group('ITL 2021 to ITL 2025', 3, 'old', sww_code)$verdict != 'unchanged', 'South West Wales changed, 2021 to 2025')
cw <- find_group('ITL 2021 to ITL 2025', 3, 'old', 'TLI32')
check(all(c('TLI31', 'TLI32') %in% cw$old[[1]]) && cw$verdict != 'unchanged', 'Camden, Westminster and the City changed, 2021 to 2025')
check(all(groups$verdict[groups$level == 1] == 'unchanged'), 'every level-1 area unchanged at every break')

# OUTPUTS----

flat <- function(x) map_chr(x, \(v) paste(v, collapse = '; '))
groups_out <- groups %>% arrange(break_name, level, desc(verdict != 'unchanged'), group) %>%
  transmute(break_name, level, group, type, verdict, old_areas = flat(old), old_names = flat(old_names), new_areas = flat(new),
            new_names = flat(new_names), n_old, n_new, old_cover = round(old_cover, 5), new_cover = round(new_cover, 5), real_leftovers,
            codes_names, ons_lookup_agrees, lad_lookup_agrees, data_gap = round(data_gap, 4), ordinary_p99 = round(ordinary_p99, 4), data_flag)
write_output(groups_out, 'geo_groups.csv')
areas_out <- bind_rows(
  groups %>% select(break_name, level, group, type, verdict, code = old, name = old_names) %>% unnest(c(code, name)) %>% mutate(side = 'old'),
  groups %>% select(break_name, level, group, type, verdict, code = new, name = new_names) %>% unnest(c(code, name)) %>% mutate(side = 'new')) %>%
  mutate(series = case_when(verdict == 'unchanged' ~ 'own series across the break',
                            verdict == 'group only' ~ 'only within its group',
                            TRUE ~ 'no series across the break')) %>%
  select(break_name, level, side, code, name, group, type, series)
write_output(areas_out, 'geo_areas.csv')
write_output(pieces %>% filter(!sliver) %>% select(break_name, level, old, new, area_km2, share_of_old, share_of_new) %>%
               mutate(across(c(area_km2, share_of_old, share_of_new), \(x) round(x, 5))), 'geo_pieces.csv')

# SUMMARY----

cat('\nGroups by break, level, type and verdict:\n')
print(groups %>% count(break_name, level, type, verdict) %>% as.data.frame(), row.names = FALSE)
cat('\nEverything that is not an unchanged area:\n')
print(groups_out %>% filter(verdict != 'unchanged') %>%
        transmute(break_name = str_remove(break_name, ' to .*'), level, type, verdict, old = str_trunc(old_names, 60), new = str_trunc(new_names, 60),
                  cover = paste0(round(100 * old_cover, 2), '/', round(100 * new_cover, 2)), data_gap = round(100 * data_gap, 1), data_flag,
                  ons = ons_lookup_agrees, lad = lad_lookup_agrees) %>% as.data.frame(), row.names = FALSE)
cat('\nOne-to-one areas whose code or name changed:\n')
print(groups_out %>% filter(type == 'one to one', codes_names != 'same code and name') %>% count(break_name, level, codes_names, verdict) %>% as.data.frame(), row.names = FALSE)
cat('\nUnchanged areas whose data gap is out of line with ordinary revisions:\n')
print(groups_out %>% filter(verdict == 'unchanged', data_flag) %>% select(break_name, level, old_names, new_names, data_gap, ordinary_p99) %>% as.data.frame(), row.names = FALSE)
cat('\nWhere ONS\'s lookups and the borders disagree (2021 to 2025, level 3):\n')
print(groups_out %>% filter(!coalesce(ons_lookup_agrees, TRUE) | !coalesce(lad_lookup_agrees, TRUE)) %>%
        select(type, verdict, old_names, new_names, ons_lookup_agrees, lad_lookup_agrees) %>% as.data.frame(), row.names = FALSE)
cat('\nSmall real overlaps (under 1% of both areas, but not thin): land that changed hands\n')
print(pieces %>% filter(!sliver, share_of_old < 0.01, share_of_new < 0.01) %>%
        left_join(bnames %>% filter(side == 'old') %>% select(break_name, level, old = code, old_name = name), by = c('break_name', 'level', 'old')) %>%
        left_join(bnames %>% filter(side == 'new') %>% select(break_name, level, new = code, new_name = name), by = c('break_name', 'level', 'new')) %>%
        transmute(break_name, level, from = str_trunc(old_name, 40), to = str_trunc(new_name, 40), km2 = round(area_km2, 2),
                  pct_of_from = round(100 * share_of_old, 2), pct_of_to = round(100 * share_of_new, 2)) %>% arrange(break_name, level, desc(km2)) %>%
        as.data.frame(), row.names = FALSE)
