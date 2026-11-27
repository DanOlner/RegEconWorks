# Tests behind docs/chunks/uncertainty_from_the_ABS/ABS_guide.md:
# - Sections 1 and 2 (guide section 5): where does the correlation between regional sampling errors sit?
# - Section 3 (guide section 4, "The scaling factor and the SEs"): does the regional file's UK SE
#   match the national system's SE for the same total?
#
# Sections 1 and 2 compare each published aggregate SE with its parts' SEs combined as if independent
# (square root of the summed squared SEs). A ratio below 1 means the parts are negatively
# correlated; 1 means independent; above 1 means positively correlated.
#
# Needs data/abs_itl1_long.csv from code/ABS_direct_dataprep.R. Section 3 also downloads the national
# quality file into local/abs_raw/ (once). Prints results only, writes nothing else.
library(tidyverse)
source('code/ABS_direct_functions.R')

abs_long <- read_csv('data/abs_itl1_long.csv', col_types = cols(SIC_code = 'c'), show_col_types = FALSE)

english_regions <- c('TLC', 'TLD', 'TLE', 'TLF', 'TLG', 'TLH', 'TLI', 'TLJ', 'TLK')
countries <- c('TLB', 'TLL', 'TLM', 'TLN')  # England, Wales, Scotland, Northern Ireland
all_regions <- c(english_regions, 'TLL', 'TLM', 'TLN')

# SE of a sum of independent parts
quad <- function(df) sqrt(rowSums(df^2))

summarise_ratio <- function(x) {
  x <- x[is.finite(x)]
  tibble(n = length(x), median = round(median(x), 3),
         p05 = round(quantile(x, 0.05), 3), p95 = round(quantile(x, 0.95), 3))
}

# One row per variable x level x sector x year, one SE column per geography.
# Rows where any part's SE is missing come out NA and are dropped by summarise_ratio().
se_wide <- abs_long %>%
  filter(year >= 2012, level %in% c('division', 'section', 'total'),
         variable %in% c('aGVA', 'turnover', 'employment_costs')) %>%
  select(variable, level, SIC_code, SIC_description, year, ITL_code, SE) %>%
  pivot_wider(names_from = ITL_code, values_from = SE) %>%
  mutate(
    england_vs_regions = TLB / quad(pick(all_of(english_regions))),
    uk_vs_countries = UK / quad(pick(all_of(countries))),
    uk_vs_regions = UK / quad(pick(all_of(all_regions))),  # the comparison in the first-pass note
    # England-Wales correlation implied if Scotland and NI are independent of everything else
    rho_england_wales = (UK^2 - TLB^2 - TLL^2 - TLM^2 - TLN^2) / (2 * TLB * TLL)
  )


# 1. WHERE THE CORRELATION SITS: England vs its regions, UK vs the four countries----

cat('==== 1. Published SE / SE of parts combined as if independent, 2012-2024 ====\n')

se_wide %>%
  pivot_longer(c(england_vs_regions, uk_vs_countries, uk_vs_regions, rho_england_wales),
               names_to = 'comparison', values_to = 'ratio') %>%
  group_by(variable, level, comparison) %>%
  reframe(summarise_ratio(ratio)) %>%
  mutate(
    variable = factor(variable, levels = c('aGVA', 'turnover', 'employment_costs')),
    level = factor(level, levels = c('division', 'section', 'total'))
  ) %>%
  arrange(variable, level, comparison) %>%
  as.data.frame() %>%
  print()


# 2. BY SECTOR: England vs its nine regions, aGVA, two-digit----

# Multi-region businesses feed several regions from one sampled return, which pushes the
# ratio up; domain estimation within shared strata pushes it down.
cat('\n==== 2. England vs its nine regions by two-digit division, aGVA (divisions with 8+ years) ====\n')

by_division <- se_wide %>%
  filter(variable == 'aGVA', level == 'division', is.finite(england_vs_regions)) %>%
  group_by(SIC_code) %>%
  summarise(n = n(), median = round(median(england_vs_regions), 3),
            description = str_trunc(first(SIC_description), 55), .groups = 'drop') %>%
  filter(n >= 8) %>%
  arrange(median)

cat('Most negative correlation:\n')
print(as.data.frame(head(by_division, 10)))
cat('\nLeast negative or positive:\n')
print(as.data.frame(tail(by_division, 12)))

cat('\nShare of division-years with ratio above 1:',
    round(mean(se_wide$england_vs_regions[se_wide$variable == 'aGVA' & se_wide$level == 'division'] > 1, na.rm = TRUE), 2), '\n')


# 3. NATIONAL VS REGIONAL SYSTEM: SE of the UK whole-economy total----

# Regional values are scaled so all regions x all industries equal the national total (technical
# report 5.8). The scaled total then has the national estimate's sampling error, so if the regional
# SEs allowed for the scaling, the regional file's UK SE would match the national one.
# The national quality file has no whole-economy row and no section G row, so combine its section
# SEs as if independent (true by design: strata are within four-digit SIC), using divisions 45 to 47 for G.
cat('\n==== 3. UK whole-economy SE: regional file vs national file (sections combined), 2012-2024 ====\n')

national_path <- get_abs_file(
  'https://www.ons.gov.uk/file?uri=/businessindustryandtrade/business/businessservices/datasets/uknonfinancialbusinesseconomyannualbusinesssurveyqualitymeasures/current/absnationalqualitymeasures.xlsx',
  'abs_national_quality_2024ed.xlsx'
)

national_se <- suppressMessages(read_excel(national_path, sheet = 'Quality Measures', col_names = FALSE,
                                           col_types = 'text', skip = 8)) %>%
  select(SIC = 1, year = 3, turnover = 4, aGVA = 5) %>%
  filter(!str_detect(SIC, '^[0-9]') | SIC %in% c('45', '46', '47')) %>%
  mutate(year = as.integer(year), across(c(turnover, aGVA), as.numeric)) %>%
  group_by(year) %>%
  summarise(n_parts = n(), national_aGVA = sqrt(sum(aGVA^2)), national_turnover = sqrt(sum(turnover^2)),
            .groups = 'drop')

stopifnot(all(national_se$n_parts == 19))  # 16 section rows + 45, 46, 47

regional_se <- abs_long %>%
  filter(ITL_code == 'UK', level == 'total', year >= 2012, variable %in% c('aGVA', 'turnover')) %>%
  select(year, variable, SE) %>%
  pivot_wider(names_from = variable, values_from = SE)

se_compare <- national_se %>%
  inner_join(regional_se, by = 'year') %>%
  transmute(
    year,
    aGVA_regional = round(aGVA), aGVA_national = round(national_aGVA), aGVA_ratio = round(aGVA / national_aGVA, 2),
    turnover_regional = round(turnover), turnover_national = round(national_turnover),
    turnover_ratio = round(turnover / national_turnover, 2)
  )

cat('SEs in £m; ratio = regional / national\n')
print(as.data.frame(se_compare))
cat('Median ratio: aGVA', median(se_compare$aGVA_ratio), '| turnover', median(se_compare$turnover_ratio), '\n')
