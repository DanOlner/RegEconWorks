# STEP 5: what ONS changed when it corrected a release
#
# Six files replaced the one before within the same edition. Each is compared with the one it replaced, cell by cell:
# every table (levels 1-3; current prices, chained volume index and pounds, implied deflators), area, industry and
# year. These are the errors ONS caught itself, so they show what an error looks like in the data. The correction
# notices from the dataset's version list are alongside.
# Writes docs/chunks/gva_vintages/outputs/:
#   corrections_summary.csv   correction x level x measure: cells compared, changed, added, removed, size of changes
#   corrections_largest.csv   the largest changes in each correction (current prices and chained volume pounds)
# Run from the project root:  Rscript code/gva_vintages/05_corrections.R
source('code/gva_vintages/functions.R')
options(width = 220, dplyr.summarise.inform = FALSE)

versions <- read_csv(file.path(output_dir, 'ons_versions.csv'), show_col_types = FALSE)
files <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE)
order <- files$version
# Each correction: a file and the one it replaced, within one edition
pairs <- files %>% mutate(prev = lag(version), prev_edition = lag(edition)) %>%
  filter(!is.na(prev), edition == prev_edition) %>% select(edition, old = prev, new = version) %>%
  left_join(versions %>% select(new = version, published), by = 'new') %>%
  left_join(versions %>% transmute(old = version, notice = correction_notice), by = 'old')
cat('Corrections:\n'); print(pairs %>% mutate(notice = str_trunc(notice, 110)) %>% as.data.frame(), row.names = FALSE)

# Cells are keyed on area code and name: the first two May 2021 files gave 'UK less Extra-Regio' the same code as
# Extra-Regio (TLZ), which the third corrected to UKX. Names lose their footnote markers ('[note 4]', 'Extra-Regio4')
read_v <- function(v) open_ons() %>% filter(version == v) %>%
  select(level, measure, area_code, area_name, industry, year, value, flag) %>% collect() %>%
  mutate(area_key = str_squish(str_to_lower(str_remove_all(str_remove_all(area_name, '\\[note [0-9]+\\]'), '[0-9]+$'))))

# A cell has changed if its value differs by more than rounding (values are published to whole units or one or
# two decimals), or its flag changed (a suppressed cell filled in, say)
compare <- function(old, new) {
  full_join(read_v(old) %>% rename(old_value = value, old_flag = flag),
            read_v(new) %>% rename(new_value = value, new_flag = flag),
            by = c('level', 'measure', 'area_key', 'industry', 'year'), suffix = c('', '_new')) %>%
    mutate(code_changed = coalesce(area_code != area_code_new, FALSE), area_code = coalesce(area_code, area_code_new)) %>%
    mutate(area_name = coalesce(area_name, area_name_new),
           status = case_when(is.na(old_value) & is.na(old_flag) ~ 'added',
                              is.na(new_value) & is.na(new_flag) ~ 'removed',
                              coalesce(old_flag, '') != coalesce(new_flag, '') ~ 'flag changed',
                              abs(coalesce(new_value, 0) - coalesce(old_value, 0)) > 0.005 ~ 'changed',
                              TRUE ~ 'same'),
           change = new_value - old_value, pct = 100 * change / abs(old_value)) %>%
    select(-area_name_new, -area_code_new)
}
diffs <- pmap_dfr(pairs, \(edition, old, new, published, notice) compare(old, new) %>%
                    mutate(edition = edition, old = old, new = new, published = published))

summary <- diffs %>% group_by(edition, old, new, published, level, measure) %>%
  summarise(cells = n(), changed = sum(status == 'changed'), flag_changed = sum(status == 'flag changed'), code_changed = sum(code_changed),
            added = sum(status == 'added'), removed = sum(status == 'removed'),
            areas_changed = n_distinct(area_code[status == 'changed']),
            industries_changed = n_distinct(industry[status == 'changed']),
            years_changed = if (any(status == 'changed')) paste(range(year[status == 'changed']), collapse = '-') else '',
            median_abs_pct = round(median(abs(pct[status == 'changed']), na.rm = TRUE), 2),
            max_abs_pct = round(suppressWarnings(max(abs(pct[status == 'changed' & is.finite(pct)]))), 1)) %>%
  ungroup() %>% mutate(across(c(median_abs_pct, max_abs_pct), \(x) if_else(is.finite(x), x, NA_real_))) %>%
  arrange(match(new, order), level, measure)
write_output(summary, 'corrections_summary.csv')
cat('\nCells changed, by correction, level and measure:\n')
print(summary %>% filter(changed + flag_changed + code_changed + added + removed > 0) %>%
        select(new, level, measure, cells, changed, flag_changed, code_changed, added, removed, areas_changed, industries_changed, years_changed,
               median_abs_pct, max_abs_pct) %>% as.data.frame(), row.names = FALSE)

largest <- diffs %>% filter(status == 'changed', measure %in% c('cp', 'cvm_pounds')) %>%
  group_by(new, measure) %>% slice_max(abs(change), n = 15, with_ties = FALSE) %>% ungroup() %>%
  select(edition, old, new, level, measure, area_code, area_name, industry, year, old_value, new_value, change, pct) %>%
  mutate(pct = round(pct, 1))
write_output(largest, 'corrections_largest.csv')
cat('\nLargest changes per correction (current prices and chained volume pounds):\n')
print(largest %>% group_by(new, measure) %>% slice_head(n = 4) %>% ungroup() %>%
        mutate(area_name = str_trunc(area_name, 28)) %>% select(new, level, measure, area_name, industry, year, old_value, new_value, pct) %>%
        as.data.frame(), row.names = FALSE)
