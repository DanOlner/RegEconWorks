# Functions for comparing two sets of areas by their borders (06_geography.R). Sourced after functions.R.
#
# overlap_pieces() builds on Dan Olner's intersect_makelookup() (RegionalEconomicTools/functions/misc_functions.R,
# originally in github.com/DanOlner/utilities), which intersects two sets of zones and keeps the largest overlap.
# Changed here to: measure every overlap both ways (neither set is the larger), tell slivers from real overlaps,
# measure shares on land both sets cover (so coastline and island differences between files don't count), and
# return a plain table. Groups and the outer-border test are new.
suppressPackageStartupMessages({
  library(sf)
  library(igraph)
})
sf_use_s2(FALSE)   # planar geometry, in British National Grid

# THE BOUNDARY FILES----

# Every geography the files use, as level-3 areas, generalised (20 m) and clipped to the coastline, from the ONS
# Open Geography Portal. NUTS 2013 (in force from January 2015) is Great Britain only; Northern Ireland's one
# level-2 area is taken from the NUTS 2016 file (its outline didn't change)
geography_files <- tribble(
  ~geography,  ~service,                                                   ~layer, ~code_field,  ~name_field,
  'NUTS 2013', 'NUTS3_2015_GB_BGC',                                         0,     'NUTS315CD',  'NUTS315NM',
  'NUTS 2016', 'NUTS_Level_3_January_2018_GCB_in_the_United_Kingdom_2022',  0,     'nuts318cd',  'nuts318nm',
  'ITL 2021',  'International_Territorial_Level_3_January_2021_UK_BGC_V3_2022', 0, 'ITL321CD',   'ITL321NM',
  'ITL 2025',  'ITL3_JAN_2025_UK_BGC_V2',                                   1,     'ITL325CD',   'ITL325NM')

load_geography <- function(g) {
  f <- geography_files[geography_files$geography == g, ]
  get_boundaries(f$service, c(f$code_field, f$name_field), layer = f$layer) %>%
    transmute(code = .data[[f$code_field]], name = .data[[f$name_field]]) %>%
    st_make_valid() %>% st_cast('MULTIPOLYGON', warn = FALSE)
}

# Level 2 and level 1 areas are unions of level 3 areas: their codes are the first four and three characters, except
# that NUTS numbered Northern Ireland's level-3 areas UKN06 to UKN16, all in level-2 area UKN0
parent_code <- function(code, level) if_else(level == 2 & str_detect(code, '^UKN1[0-9]$'), 'UKN0', substr(code, 1, level + 2))
dissolve_level <- function(areas, level) {
  if (level == 3) return(areas)
  areas %>% mutate(code = parent_code(code, level)) %>% group_by(code) %>%
    summarise(name = first(name), .groups = 'drop') %>% st_make_valid() %>% st_cast('MULTIPOLYGON', warn = FALSE)
}

# OVERLAPS----

km2 <- function(x) as.numeric(st_area(x)) / 1e6
# Thin: nothing is left after shrinking inwards by shrink_m metres (a strip along a border vanishes; a block of land
# that changed hands, however small, doesn't)
is_thin <- function(geom, shrink_m) {
  shrunk <- st_buffer(geom, -shrink_m)
  st_is_empty(shrunk) | as.numeric(st_area(shrunk)) == 0
}
# A piece is a sliver only if it is small as a share of both areas, small in square kilometres, and thin
classify_sliver <- function(share_a, share_b, area_km2, thin, small_share = 0.01, small_km2 = 1) {
  thin & share_a < small_share & share_b < small_share & area_km2 < small_km2
}

# Every piece where an old area and a new area overlap, with its share of each area. The new areas don't overlap
# each other, so an old area's pieces add up to its land that the new set also covers, and the shares are of that
# land; the same the other way round.
# The sliver test is applied to each separate part of a piece: where two files draw a long shared border slightly
# differently, the strips between them add up to more than 1 km2 along the whole border, but every strip is thin. A
# piece is a sliver only if all its parts are. (Testing the whole multi-part shape at once also misjudges thinness.)
overlap_pieces <- function(old, new, shrink_m = 100, small_share = 0.01, small_km2 = 1) {
  pieces <- suppressWarnings(st_intersection(old %>% select(old = code), new %>% select(new = code))) %>%
    st_collection_extract('POLYGON', warn = FALSE) %>%
    group_by(old, new) %>% summarise(.groups = 'drop') %>% st_make_valid() %>%
    mutate(area_km2 = km2(geometry)) %>%
    group_by(old) %>% mutate(old_km2 = sum(area_km2)) %>% group_by(new) %>% mutate(new_km2 = sum(area_km2)) %>% ungroup() %>%
    mutate(share_of_old = area_km2 / old_km2, share_of_new = area_km2 / new_km2, piece = row_number())
  parts <- suppressWarnings(pieces %>% select(piece, old_km2, new_km2) %>% st_collection_extract('POLYGON', warn = FALSE) %>%
                              st_cast('MULTIPOLYGON') %>% st_cast('POLYGON')) %>%
    mutate(part_km2 = km2(geometry), thin = is_thin(geometry, shrink_m),
           sliver = classify_sliver(part_km2 / old_km2, part_km2 / new_km2, part_km2, thin, small_share, small_km2)) %>%
    st_drop_geometry() %>% group_by(piece) %>%
    summarise(parts = n(), real_parts = sum(!sliver), largest_part_km2 = max(part_km2), sliver = all(sliver))
  pieces %>% left_join(parts, by = 'piece') %>% select(-piece)
}

# GROUPS----

# Link every old and new area with a real (non-sliver) overlap and take the connected groups. Every area of both sets
# is a node, so an area with no real overlap shows up as a group on its own
find_groups <- function(pieces, old_codes, new_codes) {
  real <- pieces %>% st_drop_geometry() %>% filter(!sliver)
  g <- graph_from_data_frame(real %>% transmute(from = paste0('old:', old), to = paste0('new:', new)), directed = FALSE,
                             vertices = tibble(name = c(paste0('old:', old_codes), paste0('new:', new_codes))))
  comp <- components(g)$membership
  tibble(node = names(comp), group = as.integer(comp)) %>%
    mutate(side = str_extract(node, '^[a-z]+'), code = str_remove(node, '^[a-z]+:')) %>% select(group, side, code)
}

# The outer-border test: does the group's merged old land match its merged new land? On land both sets cover, the
# merged old areas and merged new areas share exactly the pieces inside the group; what's left over is the pieces
# that cross the group's edge. Passes if each side covers at least `cutoff` of the other and every piece crossing
# the edge is a sliver (a real one would have joined the group, so this also checks the grouping)
outer_border <- function(pieces, old_codes, new_codes, cutoff = 0.99) {
  if (!length(old_codes) || !length(new_codes)) return(tibble(old_cover = NA_real_, new_cover = NA_real_, real_leftovers = NA_integer_, passes = FALSE))
  p <- st_drop_geometry(pieces)
  inside <- sum(p$area_km2[p$old %in% old_codes & p$new %in% new_codes])
  crossing <- p %>% filter(xor(old %in% old_codes, new %in% new_codes), old %in% old_codes | new %in% new_codes)
  oc <- inside / sum(p$area_km2[p$old %in% old_codes]); nc <- inside / sum(p$area_km2[p$new %in% new_codes])
  tibble(old_cover = oc, new_cover = nc, real_leftovers = sum(!crossing$sliver), passes = sum(!crossing$sliver) == 0 & oc >= cutoff & nc >= cutoff)
}

# Groups with their type and border test. An area keeps a series of its own across the break only if it is the one
# old and one new area of a group whose borders match ('unchanged'); otherwise it can count only inside its group,
# and only if the group's outer border passes (the rule Dan agreed on 18 November 2026)
describe_groups <- function(pieces, old, new, cutoff = 0.99) {
  find_groups(pieces, old$code, new$code) %>% group_by(group) %>%
    summarise(old = list(sort(code[side == 'old'])), new = list(sort(code[side == 'new'])), .groups = 'drop') %>%
    mutate(n_old = lengths(old), n_new = lengths(new),
           type = case_when(n_old == 0 | n_new == 0 ~ 'no match', n_old == 1 & n_new == 1 ~ 'one to one',
                            n_old == 1 ~ 'split', n_new == 1 ~ 'merge', TRUE ~ 'tangled'),
           test = map2(old, new, \(o, n) outer_border(pieces, o, n, cutoff = cutoff))) %>%
    unnest(test) %>%
    mutate(verdict = case_when(type == 'one to one' & passes ~ 'unchanged',
                               passes ~ 'group only',
                               TRUE ~ 'dropped across the break'))
}

# TESTS----

# Made-up squares with known overlaps. Stops if any answer is wrong
test_geography_functions <- function() {
  sq <- function(x0, y0, x1, y1) st_polygon(list(rbind(c(x0, y0), c(x1, y0), c(x1, y1), c(x0, y1), c(x0, y0))))
  areas <- function(codes, geoms) st_sf(code = codes, name = codes, geometry = st_sfc(geoms, crs = 27700)) %>% st_cast('MULTIPOLYGON')
  old <- areas(c('A', 'B'), list(sq(0, 0, 10000, 10000), sq(10000, 0, 20000, 10000)))
  check <- function(ok, what) if (!isTRUE(ok)) stop('Geography test failed: ', what) else cat('  passed:', what, '\n')
  # 1. The shared border redrawn 20 m east: only a sliver, both areas unchanged
  new1 <- areas(c('A', 'B'), list(sq(0, 0, 10020, 10000), sq(10020, 0, 20000, 10000)))
  p <- overlap_pieces(old, new1); g <- describe_groups(p, old, new1)
  check(sum(!p$sliver) == 2 && all(g$verdict == 'unchanged'), 'a border redrawn 20 m away is a sliver; both areas unchanged')
  # 2. A 2 km strip moved from B to A: a real overlap with known shares; one tangled group whose outer border passes
  new2 <- areas(c('A', 'B'), list(sq(0, 0, 12000, 10000), sq(12000, 0, 20000, 10000)))
  p <- overlap_pieces(old, new2); g <- describe_groups(p, old, new2)
  ba <- p %>% filter(old == 'B', new == 'A')
  check(nrow(ba) == 1 && !ba$sliver && abs(ba$share_of_old - 0.2) < 1e-9 && abs(ba$share_of_new - 20 / 120) < 1e-9,
        'a 2 km strip that changed hands: 20% of old B, 1/6 of new A')
  check(nrow(g) == 1 && g$type == 'tangled' && g$verdict == 'group only', 'the pair forms one group, usable only as a pair')
  # 3. A 300 m block moved from B to A: tiny as a share and in area, but not thin, so real
  blk <- sq(10000, 0, 10300, 300)
  new3 <- areas(c('A', 'B'), list(st_union(sq(0, 0, 10000, 10000), blk), st_difference(sq(10000, 0, 20000, 10000), blk)))
  p <- overlap_pieces(old, new3)
  check(any(p$old == 'B' & p$new == 'A' & !p$sliver), 'a 300 m block that changed hands is a real overlap')
  # 4. A split into two halves: a split group that passes the outer test; B unchanged
  new4 <- areas(c('A1', 'A2', 'B'), list(sq(0, 0, 5000, 10000), sq(5000, 0, 10000, 10000), sq(10000, 0, 20000, 10000)))
  p <- overlap_pieces(old, new4); g <- describe_groups(p, old, new4)
  check(any(g$type == 'split' & g$verdict == 'group only') && any(g$type == 'one to one' & g$verdict == 'unchanged'),
        'A split in two: a split group usable as a whole; B unchanged')
  # 5. Land in one file only (a coastline drawn differently) doesn't count against an area
  new5 <- areas(c('A', 'B'), list(sq(0, 0, 10000, 9900), sq(10000, 0, 20000, 10000)))
  p <- overlap_pieces(old, new5); g <- describe_groups(p, old, new5)
  check(all(g$verdict == 'unchanged'), 'a coastline drawn 100 m differently leaves both areas unchanged')
  invisible(TRUE)
}
