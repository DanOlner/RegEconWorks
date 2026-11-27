# Test behind "Site SIC vs business SIC" in section 4 of docs/chunks/uncertainty_from_the_ABS/ABS_guide.md:
# how much aGVA changes industry because the regional ABS classifies each site by its own SIC?
#
# The national ABS classifies by the business's SIC; the regional file classifies each local unit by its
# own SIC (technical report 5.8; regional quality file note 3). Both come from the same returns, so the
# regional file's UK row minus the national figure, by two-digit division, shows the net effect of site
# classification. It's a lower bound on the gross effect: value moving into and out of a division nets off.
# Estimator differences between the two systems are in there too, but they're small next to the gaps
# found (shown in units of the regional SE).
#
# Needs data/abs_itl1_long.csv from code/ABS_direct_dataprep.R, and downloads the national values file
# into local/abs_raw/ (once). Prints results only, writes nothing else.
library(tidyverse)
source('code/ABS_direct_functions.R')

national_path <- get_abs_file(
  'https://www.ons.gov.uk/file?uri=/businessindustryandtrade/business/businessservices/datasets/uknonfinancialbusinesseconomyannualbusinesssurveysectionsas/current/abssectionsas.xlsx',
  'abs_national_values_2024ed.xlsx'
)

# Every section sheet (plus divisions 45 to 47), columns SIC, description, year, enterprises, turnover, aGVA
national <- setdiff(excel_sheets(national_path), c('Cover Sheet', 'Contents', 'Notes', 'Sections A to S')) %>%
  map_dfr(~ suppressMessages(read_excel(national_path, sheet = .x, col_names = FALSE, col_types = 'text', skip = 8)) %>%
            select(SIC = 1, description = 2, year = 3, aGVA = 6)) %>%
  distinct() %>%
  mutate(year = as.integer(year), aGVA_national = suppressWarnings(as.numeric(aGVA)))

# Two-digit rows, plus D, L and P, which are single divisions (35, 68, 85) published only as sections
national_div <- bind_rows(
  national %>% filter(str_detect(SIC, '^\\d{2}( \\(part\\))?$')) %>% mutate(SIC_code = str_sub(SIC, 1, 2)),
  national %>% filter(SIC %in% c('D', 'L', 'P (part)')) %>%
    mutate(SIC_code = recode(str_sub(SIC, 1, 1), D = '35', L = '68', P = '85'))
) %>%
  select(SIC_code, year, description, aGVA_national)

stopifnot(n_distinct(national_div$SIC_code) == 81, !anyDuplicated(national_div[c('SIC_code', 'year')]))

regional_uk <- read_csv('data/abs_itl1_long.csv', col_types = cols(SIC_code = 'c'), show_col_types = FALSE) %>%
  filter(ITL_code == 'UK', level == 'division', variable == 'aGVA') %>%
  select(SIC_code, year, aGVA_regional = value, SE_regional = SE)

compare <- national_div %>%
  inner_join(regional_uk, by = c('SIC_code', 'year')) %>%
  filter(!is.na(aGVA_national), !is.na(aGVA_regional), year >= 2012) %>%
  mutate(diff = aGVA_regional - aGVA_national, pct = 100 * diff / aGVA_national, diff_in_SE = diff / SE_regional)


# 1. EVERY YEAR: how much aGVA changes division, net----

cat('==== 1. Regional UK row (site SIC) vs national (business SIC), aGVA by two-digit division ====\n')

compare %>%
  group_by(year) %>%
  summarise(
    divisions_compared = n(),
    national_bn = round(sum(aGVA_national) / 1000),
    regional_bn = round(sum(aGVA_regional) / 1000),
    net_reallocated_pct = round(100 * sum(abs(diff)) / 2 / sum(aGVA_national), 1),
    median_abs_pct = round(median(abs(pct)), 1),
    share_over_2SE = round(mean(abs(diff_in_SE) > 2, na.rm = TRUE), 2),
    .groups = 'drop'
  ) %>%
  as.data.frame() %>%
  print()


# 2. WHICH DIVISIONS GAIN AND LOSE (latest revised year, 2023)----

cat('\n==== 2. Largest gaps, 2023 (£bn; diff_in_SE = gap / regional SE) ====\n')

compare %>%
  filter(year == 2023) %>%
  arrange(desc(abs(diff))) %>%
  head(15) %>%
  transmute(SIC_code, description = str_trunc(description, 50),
            national_bn = round(aGVA_national / 1000, 1), regional_bn = round(aGVA_regional / 1000, 1),
            diff_bn = round(diff / 1000, 1), pct = round(pct), diff_in_SE = round(diff_in_SE)) %>%
  as.data.frame() %>%
  print()
