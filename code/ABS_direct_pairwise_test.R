# Tests behind docs/chunks/uncertainty_from_the_ABS/ABS_viewers_plan.md:
# - Section 1: how the old growth-grid rule (two 95% CIs don't overlap) compares with a proper test of
#   the difference between two years, and how many year pairs sit between "likely" and "95% sure".
# - Section 2: how big the within-England correlation is per pair of regions (from the England SE
#   vs its nine regions), to judge whether pairwise comparisons need it.
#
# Needs data/abs_itl1_long.csv from code/ABS_direct_dataprep.R. Prints results only, writes nothing.
library(tidyverse)

abs_long <- read_csv('data/abs_itl1_long.csv', col_types = cols(SIC_code = 'c'), show_col_types = FALSE)

english_regions <- c('TLC', 'TLD', 'TLE', 'TLF', 'TLG', 'TLH', 'TLI', 'TLJ', 'TLK')
regions <- c(english_regions, 'TLL', 'TLM', 'TLN')


# 1. YEAR PAIRS: CI-overlap rule vs a test of the difference----

# For each region x sector series, every pair of years 2012-2024. rho1 is the correlation between
# sampling errors in consecutive years: the ABS keeps half its sample from one year to the next
# (technical report 3.2), so it's positive but unpublished. Years two or more apart share no sample,
# so they get 0. 'confidence' is the probability of the observed direction, max(P, 1 - P), where
# P = pnorm(difference / SE of difference). A two-sided 95% test is confidence above 0.975.
cat('==== 1. Share of year pairs called different, aGVA, 12 regions, 2012-2024 ====\n')

pair_shares <- function(lvl) {
  series <- abs_long %>%
    filter(variable == 'aGVA', level == lvl, ITL_code %in% regions, year >= 2012, has_se, positive) %>%
    select(ITL_code, SIC_code, year, v = value, se = SE)

  pairs <- series %>%
    inner_join(series, by = c('ITL_code', 'SIC_code'), suffix = c('1', '2'), relationship = 'many-to-many') %>%
    filter(year1 < year2) %>%
    mutate(gap = year2 - year1, diff = v2 - v1)

  map_dfr(c(0, 0.25, 0.45), function(rho1) {
    pairs %>%
      mutate(
        rho = ifelse(gap == 1, rho1, 0),
        se_diff = sqrt(se1^2 + se2^2 - 2 * rho * se1 * se2),
        confidence = pmax(pnorm(diff / se_diff), 1 - pnorm(diff / se_diff)),
        old_rule = abs(diff) > 1.96 * (se1 + se2)
      ) %>%
      summarise(
        level = lvl, rho1, series = n_distinct(paste(ITL_code, SIC_code)), pairs = n(),
        old_overlap_rule = mean(old_rule),
        test_95 = mean(confidence > 0.975),
        between_80_and_975 = mean(confidence >= 0.8 & confidence <= 0.975),
        below_80 = mean(confidence < 0.8),
        adjacent_test_95 = mean(confidence[gap == 1] > 0.975),
        five_plus_apart_test_95 = mean(confidence[gap >= 5] > 0.975)
      )
  })
}

bind_rows(pair_shares('division'), pair_shares('section')) %>%
  mutate(across(old_overlap_rule:five_plus_apart_test_95, ~ round(., 3))) %>%
  as.data.frame() %>%
  print()

uk_total <- abs_long %>%
  filter(variable == 'aGVA', level == 'total', ITL_code == 'UK', year %in% c(2012, 2024)) %>%
  arrange(year) %>%
  pull(value)
cat('\nUK whole-economy aGVA, nominal change 2012 to 2024:', round(100 * (uk_total[2] / uk_total[1] - 1), 1), '%\n')


# 2. WITHIN ENGLAND: implied correlation per pair of regions----

# If every pair of English regions shares one correlation rho, then
# SE_England^2 = sum(SE_i^2) + 2 * rho * sum over pairs (SE_i * SE_j). Solve for rho in each
# division-year, then show what it does to the SE of a difference between two regions.
cat('\n==== 2. Implied correlation between two English regions, aGVA by division, 2012-2024 ====\n')

implied_rho <- abs_long %>%
  filter(variable == 'aGVA', level == 'division', year >= 2012, ITL_code %in% c('TLB', english_regions)) %>%
  select(SIC_code, year, ITL_code, SE) %>%
  group_by(SIC_code, year) %>%
  filter(n() == 10, !any(is.na(SE))) %>%
  summarise(
    se_england = SE[ITL_code == 'TLB'],
    sum_sq = sum(SE[ITL_code != 'TLB']^2),
    sum_cross = (sum(SE[ITL_code != 'TLB'])^2 - sum_sq) / 2,
    .groups = 'drop'
  ) %>%
  mutate(rho = (se_england^2 - sum_sq) / (2 * sum_cross))

implied_rho %>%
  summarise(
    division_years = n(),
    median_rho = round(median(rho), 3),
    p25 = round(quantile(rho, 0.25), 3),
    p75 = round(quantile(rho, 0.75), 3),
    # For two regions with equal SEs, the SE of their difference scales by sqrt(1 - rho)
    median_se_of_difference_change_pct = round(100 * (sqrt(1 - median(rho)) - 1), 1)
  ) %>%
  as.data.frame() %>%
  print()
