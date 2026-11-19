# STEP 7: can real-terms series be added up across areas?
#
# Chained volume figures can't simply be summed. The standard way round it (annual chain-linking, as in the national
# accounts): a group's real growth from year t-1 to t is the average of its members' real growth, weighted by their
# current-price GVA in t-1. Chaining those growth rates gives the group's index.
# The test, before using it for merged areas: rebuild every published ITL2 (NUTS2) from its ITL3s, and every ITL1 from
# its ITL2s, in every file, and compare the rebuilt annual growth with the published. If they match within rounding,
# the method can build real-terms series for merged groups of areas. Every file is tested, not just each edition's
# last: two corrections fixed real-terms errors at ITL3 (June 2021 and October 2025), so the files before them should
# fail where the errors were, and the corrected files pass.
# Writes docs/chunks/gva_vintages/outputs/:
#   real_terms_test.csv          file x level x industry group: how closely rebuilt growth matches published
#   real_terms_test_worst.csv    the largest gaps in each file
# Run from the project root:  Rscript code/gva_vintages/07_real_terms_test.R
source('code/gva_vintages/functions.R')
options(width = 220, dplyr.summarise.inform = FALSE)

versions <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE)
parent_code <- function(code, level) if_else(level == 2 & str_detect(code, '^UKN1[0-9]$'), 'UKN0', substr(code, 1, level + 2))
aggregates <- '^(UK|UKX|UK0|TLB|TLZ|UKZ|UKZZ|TLZZ)$|Z$'

d <- open_ons() %>% filter(measure %in% c('cp', 'cvm_pounds')) %>%
  select(version, level, measure, area_code, area_name, industry, year, value) %>% collect() %>%
  filter(!str_detect(area_code, aggregates)) %>%
  pivot_wider(names_from = measure, values_from = value)

# Rebuild parent areas at level L from their children at level L+1, industry by industry (for industries published at
# both levels), and compare annual real growth
rebuild <- function(v, child_level) {
  kids <- d %>% filter(version == v, level == child_level) %>% mutate(parent = parent_code(area_code, child_level - 1))
  pars <- d %>% filter(version == v, level == child_level - 1) %>% select(parent = area_code, parent_name = area_name, industry, year, cp_p = cp, cvm_p = cvm_pounds)
  if (!nrow(kids) || !nrow(pars)) return(NULL)
  common <- intersect(unique(kids$industry), unique(pars$industry))
  k <- kids %>% filter(industry %in% common) %>% arrange(year) %>% group_by(area_code, industry) %>%
    mutate(cp_prev = lag(cp), growth = cvm_pounds / lag(cvm_pounds)) %>% ungroup() %>%
    filter(!is.na(cp_prev)) %>%
    group_by(parent, industry, year) %>%
    summarise(children = n(), ok = all(is.finite(growth) & cp_prev > 0), rebuilt = sum(cp_prev * growth) / sum(cp_prev), weight = sum(cp_prev), .groups = 'drop')
  p <- pars %>% arrange(year) %>% group_by(parent, industry) %>% mutate(published = cvm_p / lag(cvm_p)) %>% ungroup()
  k %>% inner_join(p %>% select(parent, parent_name, industry, year, published), by = c('parent', 'industry', 'year')) %>%
    filter(ok, is.finite(published)) %>%
    mutate(version = v, level = child_level - 1, gap_pp = 100 * (rebuilt - published))
}
tests <- map_dfr(versions$version, \(v) bind_rows(rebuild(v, 3), rebuild(v, 2))) %>%
  left_join(versions %>% select(version, edition, data_to), by = 'version')

# Summaries: all industries, and the all-industry total, weighting each comparison equally. Rounding: published
# figures are whole £ million, so small cells are noisy; 'large' cells have at least £1 billion in the year before
summ <- function(x, grp) x %>% summarise(group = grp, comparisons = n(), median_abs_pp = median(abs(gap_pp)),
                                         p95_abs_pp = quantile(abs(gap_pp), 0.95), p99_abs_pp = quantile(abs(gap_pp), 0.99),
                                         within_0.1pp = mean(abs(gap_pp) <= 0.1), max_abs_pp = max(abs(gap_pp)), .groups = 'drop')
by_file <- bind_rows(
  tests %>% group_by(version, edition, level) %>% summ('all industries'),
  tests %>% filter(industry == 'Total') %>% group_by(version, edition, level) %>% summ('all-industry total'),
  tests %>% filter(weight >= 1000) %>% group_by(version, edition, level) %>% summ('cells of £1 billion or more')) %>%
  mutate(across(c(median_abs_pp, p95_abs_pp, p99_abs_pp, max_abs_pp), \(x) round(x, 3)), within_0.1pp = round(within_0.1pp, 4)) %>%
  arrange(match(version, versions$version), level, group)
write_output(by_file, 'real_terms_test.csv')
cat('Rebuilt against published annual real growth, percentage points:\n')
print(by_file %>% select(version, edition, level, group, comparisons, median_abs_pp, p95_abs_pp, p99_abs_pp, within_0.1pp, max_abs_pp) %>% as.data.frame(), row.names = FALSE)

worst <- tests %>% group_by(version) %>% slice_max(abs(gap_pp), n = 10, with_ties = FALSE) %>% ungroup() %>%
  transmute(version, edition, level, parent, parent_name, industry, year, children, rebuilt_growth_pct = round(100 * (rebuilt - 1), 2),
            published_growth_pct = round(100 * (published - 1), 2), gap_pp = round(gap_pp, 2))
write_output(worst, 'real_terms_test_worst.csv')
cat('\nLargest gaps in the files before and after the two real-terms corrections:\n')
print(worst %>% filter(version %in% c('v6', 'v7', 'v8', 'v12', 'v13')) %>% group_by(version) %>% slice_head(n = 4) %>%
        mutate(parent_name = str_trunc(parent_name, 30)) %>% as.data.frame(), row.names = FALSE)
cat('\nGaps by year, the 2021 files (ITL2 rebuilt from ITL3): share of comparisons more than 0.1 points out\n')
print(tests %>% filter(version %in% c('v6', 'v7', 'v8'), level == 2, year >= 2015) %>% group_by(version, year) %>%
        summarise(out = round(mean(abs(gap_pp) > 0.1), 3)) %>% pivot_wider(names_from = year, values_from = out) %>% as.data.frame(), row.names = FALSE)
