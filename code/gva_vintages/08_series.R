# STEP 8: series that line up across every edition
#
# Builds, for each level, units of area and blocks of industry that every edition can produce, and each edition's
# current-price GVA for every unit, block and year. This is what the revision and through-time scores run on.
#
# Units of area (from 06_geography.R): areas linked across the geography breaks by real overlaps form one unit.
#   - 'unchanged area': one area in every geography
#   - 'merged group': the smallest set of areas whose outer border matches in every geography; its GVA is the sum of
#     its members in each edition (current prices only: 07_real_terms_test.R found ITL2 real-terms figures are not the
#     chain-linked sum of ITL3s, so real terms for merged groups would not match ONS's own)
# Blocks of industry: each edition's most detailed industries (leaf_keys) are mapped to SIC divisions; divisions that
#   any edition from December 2018 on puts in one industry are joined, and the joined sets are the blocks. Imputed
#   rent (68IMP, no SIC division of its own) is treated as a division of its own, so real estate splits the same way
#   in every edition. December 2017 has fewer industries; it gets a value only for blocks its own industries fit.
#   Checked: each edition's leaves add up to its all-industry total.
# Real terms: for unchanged areas, the published chained volume growth of single-industry blocks is kept alongside.
# Uses the final file of each edition. Writes local/gva_vintages/series.parquet and docs/chunks/gva_vintages/outputs/:
#   series_units.csv    level x unit: kind, name, member areas in each geography
#   series_blocks.csv   level x block: SIC divisions, name, the key each edition uses
#   series_checks.csv   edition x level: do the leaves add up to the total?
# Run from the project root, after 06_geography.R:  Rscript code/gva_vintages/08_series.R
source('code/gva_vintages/functions.R')
suppressPackageStartupMessages(library(igraph))
options(width = 220, dplyr.summarise.inform = FALSE)

files <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE) %>% filter(final) %>% arrange(data_to)
geog_of <- function(edition) case_when(edition == 'Dec 2017' ~ 'NUTS 2013', edition %in% c('Dec 2018', 'Dec 2019') ~ 'NUTS 2016',
                                       edition %in% c('Apr 2025', 'Sep 2026') ~ 'ITL 2025', TRUE ~ 'ITL 2021')
files <- files %>% mutate(geography = geog_of(edition))
groups <- read_csv(file.path(output_dir, 'geo_groups.csv'), show_col_types = FALSE)
if (any(groups$verdict == 'dropped across the break')) stop('A group fails its outer-border test: units across that break need handling')

d <- open_ons() %>% filter(version %in% files$version, measure %in% c('cp', 'cvm_pounds')) %>%
  select(version, level, measure, area_code, area_name, industry, year, value) %>% collect() %>%
  left_join(files %>% select(version, edition, geography), by = 'version')

# UNITS OF AREA----

units <- map_dfr(1:3, \(lv) {
  g <- groups %>% filter(level == lv) %>%
    mutate(old_geog = str_remove(break_name, ' to .*'), new_geog = str_remove(break_name, '.* to '))
  edges <- g %>% transmute(old_geog, new_geog, old = str_split(old_areas, '; '), new = str_split(new_areas, '; ')) %>%
    unnest(old) %>% unnest(new) %>% transmute(from = paste(old_geog, old, sep = '|'), to = paste(new_geog, new, sep = '|'))
  nodes <- d %>% filter(level == lv) %>% distinct(geography, area_code) %>% filter(paste(geography, area_code, sep = '|') %in% c(edges$from, edges$to))
  comp <- components(graph_from_data_frame(edges, directed = FALSE))$membership
  tibble(node = names(comp), unit = comp) %>% separate(node, c('geography', 'code'), sep = '\\|') %>% mutate(level = lv)
})
latest_names <- d %>% filter(measure == 'cp', industry == 'Total') %>% arrange(desc(match(edition, files$edition))) %>%
  distinct(level, geography, area_code, .keep_all = TRUE) %>% transmute(level, geography, code = area_code,
                                                                        name = str_squish(str_remove_all(area_name, '\\[note [0-9]+\\]|[0-9]+$')))
units <- units %>% left_join(latest_names, by = c('level', 'geography', 'code'))
unit_info <- units %>% group_by(level, unit) %>%
  summarise(kind = if (all(table(geography) == 1)) 'unchanged area' else 'merged group',
            name = paste(sort(unique(name[geography == last(sort(geography))])), collapse = ' + '),
            members = paste(map_chr(sort(unique(geography)), \(g) paste0(g, ': ', paste(sort(code[geography == g]), collapse = ' '))), collapse = ' | '),
            .groups = 'drop') %>%
  mutate(unit_id = sprintf('L%d-%03d', level, unit))
units <- units %>% left_join(unit_info %>% select(level, unit, unit_id), by = c('level', 'unit'))
write_output(unit_info %>% select(level, unit_id, kind, name, members), 'series_units.csv')
cat('Units of area by level:\n'); print(unit_info %>% count(level, kind) %>% as.data.frame(), row.names = FALSE)

# BLOCKS OF INDUSTRY----

isic <- read_csv(file.path(gv_local, 'industry_sic.csv'), show_col_types = FALSE)
# Imputed rent as a division of its own (680): every key covering division 68 includes it, except '68' itself
isic2 <- bind_rows(isic %>% select(industry, sic),
                   tibble(industry = '68IMP', sic = 680L),
                   isic %>% filter(sic == 68, industry != '68') %>% distinct(industry) %>% mutate(sic = 680L))
leaves <- d %>% filter(measure == 'cp') %>% distinct(edition, level, industry) %>% group_by(edition, level) %>%
  group_modify(\(x, k) tibble(industry = leaf_keys(x$industry, isic2))) %>% ungroup()
blocks <- map_dfr(1:3, \(lv) {
  lf <- leaves %>% filter(level == lv, edition != 'Dec 2017') %>% inner_join(isic2, by = 'industry', relationship = 'many-to-many')
  edges <- lf %>% group_by(edition, industry) %>% filter(n() > 1) %>% summarise(e = list(embed(sort(sic), 2)), .groups = 'drop') %>%
    pull(e) %>% map_dfr(\(m) tibble(from = as.character(m[, 2]), to = as.character(m[, 1])))
  divs <- as.character(sort(unique(lf$sic)))
  comp <- components(graph_from_data_frame(edges, directed = FALSE, vertices = tibble(name = divs)))$membership
  tibble(level = lv, sic = as.integer(names(comp)), block_n = comp)
})
# Which key each edition uses for each block, if one key covers it exactly; and whether the edition can give the block
key_sets <- leaves %>% inner_join(isic2, by = 'industry', relationship = 'many-to-many') %>% group_by(edition, level, industry) %>% summarise(sics = list(sort(sic)), .groups = 'drop')
block_sets <- blocks %>% group_by(level, block_n) %>% summarise(sics = list(sort(sic)), .groups = 'drop')
leaf_block <- key_sets %>% left_join(block_sets %>% rename(bsics = sics), by = 'level', relationship = 'many-to-many') %>%
  filter(map2_lgl(sics, bsics, \(a, b) all(a %in% b))) %>% select(edition, level, industry, block_n)
coverage <- leaf_block %>% left_join(key_sets, by = c('edition', 'level', 'industry')) %>% group_by(edition, level, block_n) %>%
  summarise(covered = list(sort(unlist(sics))), keys = paste(sort(industry), collapse = '+'), .groups = 'drop') %>%
  left_join(block_sets, by = c('level', 'block_n')) %>% mutate(complete = map2_lgl(covered, sics, setequal))
desc <- d %>% filter(measure == 'cp') %>% arrange(desc(match(edition, files$edition))) %>% distinct(level, industry, .keep_all = TRUE) %>%
  transmute(level, industry, ind_desc = NA_character_)
ind_desc <- open_ons() %>% filter(version == 'current', measure == 'cp') %>% distinct(level, industry, ind_desc) %>% collect()
block_info <- block_sets %>% mutate(sic_label = map_chr(sics, \(s) { s <- ifelse(s == 680, '68IMP', sprintf('%02d', s)); paste(s, collapse = ',') })) %>%
  left_join(coverage %>% filter(edition == 'Sep 2026') %>% select(level, block_n, key_latest = keys), by = c('level', 'block_n')) %>%
  left_join(ind_desc %>% rename(key_latest = industry), by = c('level', 'key_latest')) %>%
  mutate(block = sprintf('B%d-%02d', level, block_n), name = coalesce(ind_desc, key_latest))
editions_per_block <- coverage %>% group_by(level, block_n) %>%
  summarise(editions_complete = sum(complete), keys_by_edition = paste(paste0(edition, ': ', keys, if_else(complete, '', ' (incomplete)')), collapse = ' | '), .groups = 'drop')
block_info <- block_info %>% left_join(editions_per_block, by = c('level', 'block_n'))
write_output(block_info %>% transmute(level, block, name, key_latest, sic_divisions = sic_label, editions_complete, keys_by_edition), 'series_blocks.csv')
cat('\nIndustry blocks by level (and how many editions give each in full):\n')
print(block_info %>% count(level, editions_complete) %>% as.data.frame(), row.names = FALSE)

# CHECK: DO THE LEAVES ADD UP TO THE TOTAL?----

cp <- d %>% filter(measure == 'cp')
leaf_sum <- cp %>% semi_join(leaves, by = c('edition', 'level', 'industry')) %>% group_by(edition, level, area_code, year) %>%
  summarise(leaf_total = sum(value), missing = sum(is.na(value)), n = n(), .groups = 'drop') %>%
  inner_join(cp %>% filter(industry == 'Total') %>% select(edition, level, area_code, year, total = value), by = c('edition', 'level', 'area_code', 'year'))
checks <- leaf_sum %>% filter(!str_detect(area_code, '^(UK|UKX|UK0|TLB|TLZ|UKZ|UKZZ)$|Z$')) %>% group_by(edition, level) %>%
  summarise(area_years = n(), leaves = max(n), with_missing_cells = sum(missing > 0),
            median_gap_pct = round(100 * median(abs(leaf_total / total - 1), na.rm = TRUE), 4),
            max_gap_pct = round(100 * max(abs(leaf_total / total - 1), na.rm = TRUE), 3), .groups = 'drop')
write_output(checks, 'series_checks.csv')
cat('\nDo the leaves add up to the total? (gap as % of total)\n'); print(checks %>% as.data.frame(), row.names = FALSE)

# THE SERIES----

series <- cp %>% inner_join(leaf_block, by = c('edition', 'level', 'industry')) %>%
  inner_join(units %>% select(level, geography, area_code = code, unit_id), by = c('level', 'geography', 'area_code')) %>%
  semi_join(coverage %>% filter(complete), by = c('edition', 'level', 'block_n')) %>%
  group_by(level, unit_id, block_n, edition, year) %>%
  summarise(cp = sum(value), cells = n(), missing = sum(is.na(value)), .groups = 'drop') %>%
  mutate(cp = if_else(missing > 0, NA_real_, cp)) %>%
  left_join(block_info %>% select(level, block_n, block), by = c('level', 'block_n')) %>% select(-block_n)
# Real-terms growth where a unit is one area and a block one published industry
cvm <- d %>% filter(measure == 'cvm_pounds') %>% inner_join(leaf_block, by = c('edition', 'level', 'industry')) %>%
  inner_join(units %>% select(level, geography, area_code = code, unit_id), by = c('level', 'geography', 'area_code')) %>%
  semi_join(unit_info %>% filter(kind == 'unchanged area'), by = c('level', 'unit_id')) %>%
  group_by(level, unit_id, block_n, edition) %>% filter(n_distinct(industry) == 1) %>% arrange(year, .by_group = TRUE) %>%
  mutate(real_growth = value / lag(value) - 1) %>% ungroup() %>%
  left_join(block_info %>% select(level, block_n, block), by = c('level', 'block_n')) %>% select(level, unit_id, block, edition, year, real_growth)
series <- series %>% left_join(cvm, by = c('level', 'unit_id', 'block', 'edition', 'year')) %>%
  left_join(files %>% select(edition, data_to), by = 'edition') %>% mutate(provisional = year == data_to)
write_parquet(series, file.path(gv_local, 'series.parquet'))

cat(sprintf('\nSeries: %s values; %d units and %d blocks at level 3\n', fmt(nrow(series)),
            n_distinct(series$unit_id[series$level == 3]), n_distinct(series$block[series$level == 3])))
# Sense check: units' totals add up to the UK less Extra-Regio in each edition (all-industry, 2016)
uk <- cp %>% filter(industry == 'Total', level == 1, area_code %in% c('UK', 'UKX'), year == 2016) %>% group_by(edition) %>%
  summarise(uk = min(value))
print(series %>% filter(year == 2016) %>% group_by(level, edition) %>% summarise(sum_units = sum(cp, na.rm = TRUE)) %>%
        left_join(uk, by = 'edition') %>% mutate(share_of_uk = round(sum_units / uk, 4)) %>% select(-sum_units, -uk) %>%
        pivot_wider(names_from = level, values_from = share_of_uk, names_prefix = 'level ') %>% as.data.frame(), row.names = FALSE)
