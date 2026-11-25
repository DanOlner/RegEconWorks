# STEP 16: how far each figure moves across editions, for the report
#
# For every unit, industry block and year in 08_series.R's matched series, the range of its value across the editions
# that publish it as a balanced (not provisional) year, as a share of its latest value. Two versions:
#   value   the figure itself, in current prices: what a user sees change
#   share   the unit's share of the UK total for that block and year, in each edition: the local part, with national
#           revisions (Blue Book changes, prices) taken out
# And the same for whole areas (all blocks summed), against single industries.
# Editions: the eight from December 2018 (the first with ITL3 tables), at every level.
# Kept: figures seen as balanced years in at least five editions, and at least £50 million in the latest edition, so
# small cells and rounding don't dominate. Years from 1998 to the latest edition's last balanced year.
# Writes docs/chunks/gva_vintages/outputs/:
#   spread_summary.csv    by level and measure: how many figures, the median, upper quartile and 90th percentile range,
#                         and the shares that moved by more than 10%, 25% and 50%
#   spread_by_block.csv   ITL3 industry blocks: the same, by block
# Run from the project root, after 08_series.R:  Rscript code/gva_vintages/16_spread.R
source('code/gva_vintages/functions.R')
options(width = 200)

#The eight editions from December 2018, the first with ITL3 tables, at every level, so the levels compare fairly
s <- read_parquet(file.path(gv_local, 'series.parquet')) %>% filter(!is.na(cp), !provisional, edition != 'Dec 2017')
blocks <- read_csv(file.path(output_dir, 'series_blocks.csv'), show_col_types = FALSE) %>% select(level, block, name)
latest <- 'Sep 2026'
MIN_EDITIONS <- 5; MIN_VALUE <- 50

#Each unit's share of the UK total for its block, year and edition (the matched units cover the UK at each level)
s <- s %>% group_by(level, block, edition, year) %>% mutate(share = cp / sum(cp)) %>% ungroup()

spread <- function(d, keys) {
  d %>% group_by(across(all_of(keys))) %>%
    filter(n_distinct(edition) >= MIN_EDITIONS, any(edition == latest)) %>%
    summarise(editions = n_distinct(edition), latest_cp = cp[edition == latest][1], latest_share = share[edition == latest][1],
              value = (max(cp) - min(cp)) / abs(latest_cp), share = (max(share) - min(share)) / abs(latest_share), .groups = 'drop') %>%
    filter(latest_cp >= MIN_VALUE)
}
cells <- spread(s, c('level', 'unit_id', 'block', 'year')) %>% mutate(what = 'one industry')
#Whole areas: every block summed, each edition (shares of the UK total likewise)
areas <- s %>% group_by(level, unit_id, edition, year) %>% summarise(cp = sum(cp), .groups = 'drop') %>%
  group_by(level, edition, year) %>% mutate(share = cp / sum(cp)) %>% ungroup() %>%
  mutate(block = 'all') %>% spread(c('level', 'unit_id', 'block', 'year')) %>% mutate(what = 'whole area')

summ <- function(d) d %>% pivot_longer(c(value, share), names_to = 'measure', values_to = 'range') %>%
  group_by(across(any_of(c('level', 'what', 'block', 'measure')))) %>%
  summarise(figures = n(), median = median(range), p75 = quantile(range, 0.75), p90 = quantile(range, 0.9),
            over_10 = mean(range > 0.10), over_25 = mean(range > 0.25), over_50 = mean(range > 0.50), .groups = 'drop')
summary_tab <- summ(bind_rows(cells, areas) %>% select(-block))
write_output(summary_tab %>% mutate(across(where(is.double), \(v) round(v, 3))), 'spread_summary.csv')
by_block <- summ(cells %>% filter(level == 3)) %>% left_join(blocks, by = c('level', 'block')) %>% arrange(measure, desc(median))
write_output(by_block %>% mutate(across(where(is.double), \(v) round(v, 3))), 'spread_by_block.csv')

cat('Range across editions as a share of the latest value (figures of £50m+ seen as balanced years in 5+ editions):\n')
print(as.data.frame(summary_tab %>% mutate(across(where(is.double), \(v) round(v, 2)))), row.names = FALSE)
cat('\nITL3 blocks, the figure itself, widest first:\n')
print(as.data.frame(by_block %>% filter(measure == 'value') %>% transmute(block, name = str_trunc(name, 45), figures, median = round(median, 2), over_25 = round(over_25, 2)) %>% head(12)), row.names = FALSE)
