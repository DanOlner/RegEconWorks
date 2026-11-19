# STEP 10: revisions across editions
#
# So far: the UK by industry, each edition against the one before, in current prices. Regional figures are
# constrained to the UK totals, so a national revision shows up in every region; this table separates national
# revisions from regional ones. The full area-industry scores (plan, section 5) are still to come.
# Uses the final file of each edition. Writes docs/chunks/gva_vintages/outputs/:
#   uk_revisions.csv   edition x industry x year: the UK figure in this edition and the one before, and the revision
# Run from the project root:  Rscript code/gva_vintages/10_revisions.R
source('code/gva_vintages/functions.R')
options(width = 200)

files <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE) %>% filter(final) %>% arrange(data_to)
eds <- files$edition
uk <- open_ons() %>% filter(measure == 'cp', level == 1, area_code == 'UK', version %in% files$version) %>%
  select(version, industry, ind_desc, year, value) %>% collect() %>%
  left_join(files %>% select(version, edition), by = 'version')
desc <- uk %>% left_join(files %>% select(version, data_to), by = 'version') %>% arrange(desc(data_to)) %>%
  distinct(industry, .keep_all = TRUE) %>% select(industry, ind_desc)

uk_rev <- map_dfr(seq_along(eds)[-1], \(i) {
  inner_join(uk %>% filter(edition == eds[i]) %>% select(industry, year, new = value),
             uk %>% filter(edition == eds[i - 1]) %>% select(industry, year, old = value), by = c('industry', 'year')) %>%
    mutate(edition = eds[i], previous = eds[i - 1])
}) %>% left_join(desc, by = 'industry') %>%
  mutate(revision = new - old, pct = 100 * revision / abs(old)) %>%
  select(edition, previous, industry, ind_desc, year, old, new, revision, pct)
write_output(uk_rev %>% mutate(pct = round(pct, 2)), 'uk_revisions.csv')

# For the write-up: the national revisions behind the case checks
show <- function(ed, inds, yrs) {
  cat(sprintf('\n%s against %s, £ million:\n', ed, uk_rev$previous[uk_rev$edition == ed][1]))
  uk_rev %>% filter(edition == ed, industry %in% inds, year %in% yrs) %>%
    transmute(industry, year, old = round(old), new = round(new), revision = round(revision)) %>%
    pivot_longer(c(old, new, revision)) %>% unite(row, industry, name, sep = ' ') %>%
    pivot_wider(names_from = year, values_from = value) %>% as.data.frame() %>% print(row.names = FALSE)
}
show('Sep 2026', c('CF', '72', 'CD-CE', '46', '70', '77'), 2012:2023)
cat('Sum of revisions, 2015-2023:\n')
print(uk_rev %>% filter(edition == 'Sep 2026', year %in% 2015:2023, industry %in% c('CF', '72', '46', 'Total')) %>%
        group_by(industry) %>% summarise(old = sum(old), new = sum(new), revision = sum(revision)) %>% mutate(pct = round(100 * revision / old, 1)))
show('Apr 2024', c('51', '49', 'H'), 2019:2021)
show('Apr 2025', c('51', '49'), 2020:2022)
cat('\nAir transport (51) in the edition where 2021 was first published, and its ratio to 2020:\n')
print(uk %>% filter(industry == '51', edition == 'Apr 2023', year %in% 2019:2021) %>% select(year, value) %>%
        mutate(ratio_to_previous_year = round(value / lag(value), 2)))

# Documented fixes, checked in the data. The May 2021 bulletin says it 'addressed some specific issues with the water
# and tobacco industries, mostly affecting Scotland and Northern Ireland': food, drink and tobacco (CA) in Northern
# Ireland and Mid and East Antrim (the Southampton report's second case, a factory closure), in the editions either side
cp_all <- open_ons() %>% filter(measure == 'cp', industry == 'CA', version %in% files$version,
                                (level == 1 & area_code %in% c('UKN', 'TLN')) | (level == 3 & area_name == 'Mid and East Antrim')) %>%
  select(version, level, year, value) %>% collect() %>% left_join(files %>% select(version, edition), by = 'version')
cat('\nFood, drink and tobacco (CA), £ million: Northern Ireland (ITL1) and Mid and East Antrim (ITL3)\n')
print(cp_all %>% filter(year %in% 2012:2019, edition %in% c('Dec 2018', 'Dec 2019', 'May 2021', 'Sep 2026')) %>%
        mutate(area = if_else(level == 1, 'Northern Ireland', 'Mid and East Antrim'), edition = factor(edition, eds), value = round(value)) %>%
        arrange(desc(area), edition) %>% select(area, edition, year, value) %>%
        pivot_wider(names_from = year, values_from = value) %>% as.data.frame(), row.names = FALSE)

# The latest year of each edition. ONS says it's made by applying growth in national output by industry, then
# constraining to the income and production component totals. If that were all, every area in an industry would
# grow at the same rate in that year. The test: the spread of area growth rates within each of the most detailed
# industries (those with no finer industry inside them in the same table), as the interquartile range of the
# ratio to the year before, for areas with at least £20 million; in the latest year and in the year before it.
# 'Same growth' counts industries where that range is under 0.5 percentage points
isic <- read_csv(file.path(gv_local, 'industry_sic.csv'), show_col_types = FALSE)
cp_recent <- open_ons() %>% filter(measure == 'cp', version %in% files$version, level %in% c(1, 3)) %>%
  select(version, level, area_code, industry, year, value) %>% collect() %>%
  left_join(files %>% select(version, edition, data_to), by = 'version') %>%
  filter(year >= data_to - 2, year <= data_to, !area_code %in% c('UK', 'UKX', 'TLB', 'UK0', 'TLZ', 'UKZ'))
# Most detailed industries in each edition and level (leaf_keys, in functions.R)
leaves <- cp_recent %>% distinct(edition, level, industry) %>% group_by(edition, level) %>%
  group_modify(\(d, k) tibble(industry = leaf_keys(d$industry, isic))) %>% ungroup()
by_industry <- cp_recent %>% semi_join(leaves, by = c('edition', 'level', 'industry')) %>%
  arrange(year) %>% group_by(edition, level, area_code, industry) %>%
  mutate(ratio = value / lag(value), base = lag(value)) %>% ungroup() %>%
  filter(!is.na(ratio), base >= 20) %>%
  mutate(which_year = if_else(year == data_to, 'latest year', 'year before')) %>%
  group_by(edition, level, which_year, industry) %>% filter(n() >= 5) %>%
  summarise(areas = n(), iqr = IQR(ratio), .groups = 'drop')
latest_test <- by_industry %>% group_by(edition, level, which_year) %>%
  summarise(industries = n(), median_iqr = median(iqr), same_growth = sum(iqr < 0.005), .groups = 'drop') %>%
  mutate(edition = factor(edition, eds)) %>% arrange(level, edition)
write_output(by_industry %>% mutate(iqr = round(iqr, 5)), 'latest_year_test.csv')
cat('\nSpread of area growth rates within the most detailed industries: median interquartile range of the ratio to the year before,\nand how many industries have every area within half a point of the same growth\n')
print(latest_test %>% pivot_wider(names_from = which_year, values_from = c(industries, median_iqr, same_growth)) %>%
        mutate(across(where(is.double), \(x) round(x, 4))) %>% as.data.frame(), row.names = FALSE)
cat('\nIndustries with the same growth in every area in the latest year, ITL1:\n')
print(by_industry %>% filter(level == 1, which_year == 'latest year', iqr < 0.005) %>% group_by(industry) %>%
        summarise(editions = paste(edition, collapse = ', ')) %>% as.data.frame(), row.names = FALSE)

# AREA REVISIONS (ITL3 units and industry blocks from 08_series.R)----
#
# For every unit, industry block and year, each edition against the one before, in current prices:
#   revision        new - old, £ million
#   national part   the unit's share of the block's GVA in the old edition, times the change in the block's total
#                   across all units: what the unit would have got if the revision were spread in proportion
#   local part      revision - national part: what the revision did to this place in particular
# Both are scored as shares of the unit's all-industry GVA in that year (latest edition), so small industries in big
# places don't dominate. Revisions to an edition's provisional (latest) year are kept apart (07 and 12 found that
# year carries less regional information).
# Per unit and block, over all years:
#   largest local revision (share of the unit's GVA), and when
#   reversals: a local revision of at least 1% of the unit's GVA undone by at least half in the next edition
#   drift: three or more editions in a row revising the same way, each by at least 0.5% of the unit's GVA
#   settling: editions after first publication until the value stays within 2% of its latest value
s <- read_parquet(file.path(gv_local, 'series.parquet')) %>% filter(level == 3, !is.na(cp))
ed3 <- eds[eds %in% unique(s$edition)]
unit_total <- s %>% filter(edition == last(ed3)) %>% group_by(unit_id, year) %>% summarise(unit_gva = sum(cp), .groups = 'drop')
revs <- map_dfr(seq_along(ed3)[-1], \(i) {
  o <- s %>% filter(edition == ed3[i - 1]) %>% select(unit_id, block, year, old = cp, old_provisional = provisional)
  n <- s %>% filter(edition == ed3[i]) %>% select(unit_id, block, year, new = cp)
  inner_join(o, n, by = c('unit_id', 'block', 'year')) %>% mutate(edition = ed3[i], previous = ed3[i - 1])
}) %>%
  group_by(edition, block, year) %>%
  mutate(block_old = sum(old), block_change = sum(new) - sum(old),
         revision = new - old, national_part = if_else(block_old > 0, old / block_old * block_change, 0), local_part = revision - national_part) %>%
  ungroup() %>% left_join(unit_total, by = c('unit_id', 'year')) %>%
  mutate(rev_share = revision / unit_gva, local_share = local_part / unit_gva)
write_parquet(revs, file.path(gv_local, 'area_revisions.parquet'))

flag_runs <- function(x, min_len = 3) { r <- rle(sign(x) * (abs(x) >= 0.005)); any(r$lengths[r$values != 0] >= min_len) }
scores <- revs %>% filter(!old_provisional) %>% arrange(edition) %>% group_by(unit_id, block, year) %>%
  summarise(editions = n() + 1, max_local = local_share[which.max(abs(local_share))], max_local_edition = edition[which.max(abs(local_share))],
            max_rev_gbp = revision[which.max(abs(local_share))], national_at_max = national_part[which.max(abs(local_share))],
            reversal = any(abs(local_share) >= 0.01 & sign(lead(local_share)) == -sign(local_share) & abs(lead(local_share)) >= 0.5 * abs(local_share), na.rm = TRUE),
            drift = flag_runs(local_share), .groups = 'drop')
settle <- s %>% filter(!provisional) %>% group_by(unit_id, block, year) %>% arrange(match(edition, ed3)) %>%
  summarise(settling = { latest <- last(cp); ok <- abs(cp / latest - 1) <= 0.02 | abs(cp - latest) <= 2
                         k <- which(rev(cumprod(rev(ok))) == 1)[1]; if (is.na(k)) NA_integer_ else k - 1L }, .groups = 'drop')
area_scores <- scores %>% left_join(settle, by = c('unit_id', 'block', 'year')) %>% group_by(unit_id, block) %>%
  summarise(worst_year = year[which.max(abs(max_local))], max_local_share = max_local[which.max(abs(max_local))],
            max_local_edition = max_local_edition[which.max(abs(max_local))], max_rev_gbp = max_rev_gbp[which.max(abs(max_local))],
            national_at_max = national_at_max[which.max(abs(max_local))],
            years_reversed = sum(reversal), years_drifting = sum(drift), median_settling = median(settling, na.rm = TRUE), .groups = 'drop')
write_output(area_scores %>% mutate(across(c(max_local_share), \(x) round(x, 4)), across(c(max_rev_gbp, national_at_max), round)), 'area_revision_scores.csv')

cat('\nArea revisions (ITL3 units x industry blocks, balanced years): revisions of more than 5% of the unit\'s GVA, by edition\n')
print(revs %>% filter(!old_provisional) %>% group_by(edition) %>%
        summarise(cells = n(), over_5pct_total = sum(abs(rev_share) > 0.05), over_5pct_local = sum(abs(local_share) > 0.05),
                  median_abs_rev_pct = round(100 * median(abs(revision / pmax(abs(old), 1))), 2)) %>% as.data.frame(), row.names = FALSE)
cat('\nThe same for provisional years (the edition before\'s latest year):\n')
print(revs %>% filter(old_provisional) %>% group_by(edition) %>%
        summarise(cells = n(), over_5pct_total = sum(abs(rev_share) > 0.05), over_5pct_local = sum(abs(local_share) > 0.05)) %>% as.data.frame(), row.names = FALSE)

# MIRROR PAIRS----
#
# A local revision matched by an opposite one of similar size (within a factor of two) in the same edition and year:
#   place      another unit, same industry block: value moved between places (an allocation rule)
#   industry   the same unit, another block: value moved between industries (a booking or classification rule)
# With 167 units some matches are chance, so a pair counts only if the same partner turns up in three or more years
# of data in that edition change, or, for places, is in the same ITL1 region and matched within 20% in some year.
# Revisions considered: local part at least £50 million and 2% of the unit's GVA; partners at least £25 million.
units3 <- read_csv(file.path(output_dir, 'series_units.csv'), show_col_types = FALSE) %>% filter(level == 3) %>%
  mutate(region = substr(str_extract(members, 'ITL 2025: (\\S+)', group = 1), 1, 3)) %>% select(unit_id, unit = name, region)
rv <- revs %>% filter(!old_provisional)
big <- rv %>% filter(abs(local_part) >= 50, abs(local_share) >= 0.02) %>% select(edition, block, year, unit_id, local_part)
best_match <- function(pairs, by_partner) pairs %>%
  mutate(match = pmin(abs(local_part), abs(partner_part)) / pmax(abs(local_part), abs(partner_part))) %>%
  filter(sign(partner_part) == -sign(local_part), match >= 0.5) %>%
  group_by(edition, block, year, unit_id) %>% slice_max(match, n = 1, with_ties = FALSE) %>% ungroup()
place <- big %>% inner_join(rv %>% filter(abs(local_part) >= 25) %>% select(edition, block, year, partner = unit_id, partner_part = local_part),
                            by = c('edition', 'block', 'year'), relationship = 'many-to-many') %>% filter(partner != unit_id) %>% best_match() %>%
  mutate(type = 'place', partner_block = block)
industry <- big %>% inner_join(rv %>% filter(abs(local_part) >= 25) %>% select(edition, partner_block = block, year, unit_id, partner_part = local_part),
                               by = c('edition', 'year', 'unit_id'), relationship = 'many-to-many') %>% filter(partner_block != block) %>% best_match() %>%
  mutate(type = 'industry', partner = unit_id)
mirrors <- bind_rows(place, industry) %>%
  left_join(units3 %>% select(unit_id, region), by = 'unit_id') %>% left_join(units3 %>% select(partner = unit_id, partner_region = region), by = 'partner') %>%
  group_by(type, edition, block, unit_id, partner, partner_block) %>%
  summarise(years = n(), first_year = min(year), last_year = max(year), moved_gbp = sum(local_part), best_match = max(match),
            same_region = first(region == partner_region), .groups = 'drop') %>%
  filter(years >= 3 | (type == 'place' & same_region & best_match >= 0.8)) %>%
  arrange(desc(abs(moved_gbp)))
write_output(mirrors %>% mutate(moved_gbp = round(moved_gbp), best_match = round(best_match, 3)), 'mirror_pairs.csv')
cat('\nMirror pairs (local revisions matched by an opposite one): by type and edition\n')
print(mirrors %>% count(type, edition) %>% pivot_wider(names_from = type, values_from = n, values_fill = 0) %>% as.data.frame(), row.names = FALSE)
blocks3 <- read_csv(file.path(output_dir, 'series_blocks.csv'), show_col_types = FALSE) %>% filter(level == 3) %>% select(block, block_name = name)
cat('\nThe largest mirror pairs:\n')
print(mirrors %>% head(20) %>% left_join(units3 %>% select(unit_id, unit), by = 'unit_id') %>%
        left_join(units3 %>% select(partner = unit_id, partner_unit = unit), by = 'partner') %>%
        left_join(blocks3, by = 'block') %>% left_join(blocks3 %>% rename(partner_block = block, partner_block_name = block_name), by = 'partner_block') %>%
        transmute(type, edition, unit = str_trunc(unit, 24), industry = str_trunc(block_name, 24),
                  partner = str_trunc(if_else(type == 'place', partner_unit, partner_block_name), 26), years = paste0(first_year, '-', last_year, ' (', years, ')'),
                  moved_gbp = round(moved_gbp), same_region) %>% as.data.frame(), row.names = FALSE)
