# STEP 15: the cases. Firms' GVA from their accounts against ONS's series for the areas they should explain
#
# The firms' figures come from companieshouseopen's case dig (analysis/gva_vintage_cases/ in that repo, which needs its
# database, a Companies House API key and OCR), read here read-only from its local/reports/gva_vintage_cases/data/
# firm_years.csv. Set the environment variable GV_CH_CASES to read them from somewhere else. Without that file this
# script says so and writes nothing.
#
# Which firms go with which areas is in code/gva_vintages/inputs/case_areas.csv: for each case, firm groups (company
# numbers), the units and industry blocks of 08_series.R they should explain, and the two editions to compare (the one
# that changed and the one before).
#
# For each case, firm group and year:
#   firm GVA      the group's companies summed (operating profit less disposal gains, plus staff costs, plus
#                 depreciation, amortisation and impairment; from 03_firm_years.R in companieshouseopen). Left out of the
#                 sum, and counted: a P&L that's a whole group's (consolidated, so including companies abroad), and
#                 holding companies with no staff of their own, whose operating profit is mostly dividends from
#                 subsidiaries and gains or write-downs on investments. A group's P&L is used where companieshouseopen's
#                 cases.csv says so (use_group_pnl): a group that is one UK business and its financing companies
#   with research the same, plus the year's research and development spending. National accounts treat research as
#                 investment, so a firm's own research adds to its output and GVA; company accounts treat it as a cost.
#                 This is an upper bound: research bought from another company (in the group or not) adds to the
#                 seller's GVA, not the buyer's
#   ONS           the areas' GVA in the block, summed, in every edition, and the change between the two editions
#   ratios        firm GVA over ONS (new and old), and ONS's change over firm GVA
# And the shape: year-to-year changes in firm GVA against changes in ONS's new edition in the same year and in the next
# year (11_jobs_lag.R found ONS's regional GVA often moves a year after jobs).
# Writes docs/chunks/gva_vintages/outputs/case_firm_years.csv (the firms' figures used, for the record),
# case_firm_vs_ons.csv (the two editions compared), case_firm_vs_editions.csv (ONS in every edition, with the firm
# group's GVA alongside) and case_shape.csv
# Run from the project root, after 08_series.R:  Rscript code/gva_vintages/15_cases.R
source('code/gva_vintages/functions.R')
options(width = 220, dplyr.summarise.inform = FALSE)

ch_dir <- Sys.getenv('GV_CH_CASES', path.expand('~/Code/companieshouseopen/local/reports/gva_vintage_cases/data'))
firm_file <- file.path(ch_dir, 'firm_years.csv')
if (!file.exists(firm_file)) {
  cat('No case results from companieshouseopen at', firm_file, '- nothing to compare.\n')
  quit(save = 'no')
}
firms <- read_csv(firm_file, show_col_types = FALSE, col_types = cols(company_number = 'c', .default = col_guess()))
areas <- read_csv('code/gva_vintages/inputs/case_areas.csv', show_col_types = FALSE, col_types = cols(.default = 'c', level = 'i'))
units <- read_csv(file.path(output_dir, 'series_units.csv'), show_col_types = FALSE)
s <- read_parquet(file.path(gv_local, 'series.parquet'))

# The firms' figures, one row per company and year, for the record
firm_cols <- c('case', 'company_number', 'company_name', 'role', 'year', 'year_end', 'from_own', 'filled', 'currency', 'pnl_scope', 'use_group_pnl', 'holding', 'sales',
               'pay', 'op_profit', 'disposals', 'dep', 'gva', 'research_spend', 'employees_own', 'employees_research',
               'employees_manufacturing', 'people', 'principal_activity')
firms <- firms %>% select(any_of(firm_cols))
write_output(firms %>% mutate(across(c(sales, pay, op_profit, disposals, dep, gva, research_spend), \(v) round(v / 1e6, 1))),
             'case_firm_years.csv')

# Firm groups: the sum of their companies. A year is complete where the group's lead company (role 'lead' in
# companieshouseopen's cases.csv) has a figure, and so does every other company whose figures span that year (from its
# first year with a figure to its last): a company that didn't yet exist, or had stopped trading, doesn't make a year
# incomplete
membership <- areas %>% distinct(case, firm_group, companies) %>% filter(!is.na(companies)) %>%
  mutate(company_number = str_split(companies, ';')) %>% unnest(company_number) %>% select(-companies)
in_group <- membership %>% inner_join(firms %>% filter(!is.na(gva)), by = c('case', 'company_number')) %>%
  mutate(group_pnl = coalesce(pnl_scope == 'group', FALSE) & !coalesce(use_group_pnl, FALSE) | coalesce(holding, FALSE),
         across(c(gva, pay, research_spend, people, employees_research), \(v) if_else(group_pnl, NA_real_, v)))
spans <- in_group %>% filter(!is.na(gva)) %>% group_by(case, firm_group, company_number) %>%
  summarise(first = min(year), last = max(year), .groups = 'drop')
expected <- in_group %>% distinct(case, firm_group, year) %>% inner_join(spans, by = c('case', 'firm_group'), relationship = 'many-to-many') %>%
  group_by(case, firm_group, year) %>% summarise(expected = sum(year >= first & year <= last), .groups = 'drop')
leads <- membership %>% inner_join(firms %>% distinct(case, company_number, role), by = c('case', 'company_number')) %>%
  filter(role == 'lead') %>% count(case, firm_group, name = 'leads_needed')
group_years <- in_group %>% group_by(case, firm_group, year) %>%
  summarise(left_out = sum(group_pnl), companies = sum(!is.na(gva)), firm_gva = sum(gva, na.rm = TRUE) / 1e6,
            firm_gva_research = sum(gva + coalesce(research_spend, 0), na.rm = TRUE) / 1e6, firm_pay = sum(pay, na.rm = TRUE) / 1e6,
            firm_people = sum(people, na.rm = TRUE), firm_research_staff = sum(employees_research, na.rm = TRUE),
            .groups = 'drop') %>% filter(companies > 0) %>%
  left_join(expected, by = c('case', 'firm_group', 'year')) %>%
  left_join(leads, by = c('case', 'firm_group')) %>%
  left_join(in_group %>% filter(role == 'lead') %>% count(case, firm_group, year, name = 'leads_have'), by = c('case', 'firm_group', 'year')) %>%
  mutate(complete = companies >= expected & coalesce(leads_have, 0L) >= coalesce(leads_needed, 0L)) %>%
  select(-expected, -leads_needed, -leads_have)

# ONS: the areas summed, every edition
ons <- areas %>% select(case, firm_group, level, unit_id, block) %>%
  inner_join(s %>% select(level, unit_id, block, edition, year, cp, provisional), by = c('level', 'unit_id', 'block'), relationship = 'many-to-many') %>%
  group_by(case, firm_group, edition, year) %>%
  summarise(ons = sum(cp), units = n(), missing = sum(is.na(cp)), provisional = any(provisional), .groups = 'drop')
eds <- areas %>% distinct(case, firm_group, edition_new, edition_old)
cmp <- ons %>% inner_join(eds, by = c('case', 'firm_group')) %>% filter(edition == edition_new | edition == edition_old) %>%
  mutate(which = if_else(edition == edition_new, 'ons_new', 'ons_old')) %>%
  select(case, firm_group, year, which, ons, provisional) %>%
  pivot_wider(names_from = which, values_from = c(ons, provisional)) %>%
  rename(ons_new = ons_ons_new, ons_old = ons_ons_old, provisional_new = provisional_ons_new, provisional_old = provisional_ons_old) %>%
  mutate(ons_change = ons_new - ons_old) %>%
  left_join(group_years, by = c('case', 'firm_group', 'year')) %>%
  mutate(firm_over_ons_new = firm_gva / ons_new, firm_over_ons_old = firm_gva / ons_old, change_over_firm = ons_change / firm_gva,
         research_over_ons_new = firm_gva_research / ons_new, research_over_ons_old = firm_gva_research / ons_old) %>%
  arrange(case, firm_group, year)
write_output(cmp %>% mutate(across(where(is.double), \(v) round(v, 3))), 'case_firm_vs_ons.csv')

# Every edition, for cases where the question is which edition the firm fits
every <- ons %>% select(case, firm_group, edition, year, ons) %>%
  left_join(group_years %>% select(case, firm_group, year, firm_gva, firm_gva_research, complete), by = c('case', 'firm_group', 'year')) %>%
  arrange(case, firm_group, year, edition)
write_output(every %>% mutate(across(where(is.double), \(v) round(v, 1))), 'case_firm_vs_editions.csv')

# Shape: year-to-year changes, firm against ONS's new edition in the same year and the next. ONS's changes come from
# its full series; the firm's only from adjacent years where every company in the group has a figure
safe_cor <- \(x, y) { ok <- !is.na(x) & !is.na(y); if (sum(ok) >= 3) cor(x[ok], y[ok]) else NA_real_ }
shape <- cmp %>% arrange(year) %>% group_by(case, firm_group) %>%
  mutate(d_ons = ons_new - lag(ons_new), d_ons_next = lead(ons_new) - ons_new,
         d_ons_next = if_else(coalesce(lead(provisional_new), FALSE), NA_real_, d_ons_next),
         ok = !is.na(firm_gva) & coalesce(complete, FALSE), ok_prev = lag(ok) & lag(year) == year - 1,
         d_firm = if_else(ok & ok_prev, firm_gva - lag(firm_gva), NA_real_),
         d_firm_r = if_else(ok & ok_prev, firm_gva_research - lag(firm_gva_research), NA_real_)) %>%
  filter(!is.na(d_firm), !coalesce(provisional_new, FALSE)) %>%
  summarise(years = n(), same_year = safe_cor(d_firm, d_ons), next_year = safe_cor(d_firm, d_ons_next),
            same_year_with_research = safe_cor(d_firm_r, d_ons), next_year_with_research = safe_cor(d_firm_r, d_ons_next),
            same_sign_same_year = mean(sign(d_firm) == sign(d_ons), na.rm = TRUE),
            same_sign_next_year = mean(sign(d_firm) == sign(d_ons_next), na.rm = TRUE), .groups = 'drop')
write_output(shape %>% mutate(across(where(is.double), \(v) round(v, 3))), 'case_shape.csv')

# What to look at
cat('Firm groups against ONS (£ million; ONS is the areas\' block summed; new and old editions):\n')
print(cmp %>% filter(year >= 2012) %>%
        transmute(case, firm_group, year, firm_gva = round(firm_gva), with_research = round(firm_gva_research), companies,
                  left_out, ons_old = round(ons_old), ons_new = round(ons_new),
                  ons_change = round(ons_change), firm_over_new = round(firm_over_ons_new, 2), change_over_firm = round(change_over_firm, 2)) %>%
        as.data.frame(), row.names = FALSE)
cat('\nShape: correlation of year-to-year changes, firm against ONS (new edition), same year and next year:\n')
print(as.data.frame(shape), row.names = FALSE, digits = 2)
