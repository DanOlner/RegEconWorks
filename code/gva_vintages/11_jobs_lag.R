# STEP 11: does ONS's GVA follow jobs a year late?
#
# Two case checks (Cheshire West research, Heathrow air transport) showed GVA moving a year after BRES jobs did.
# ONS shares a firm's survey data between its sites using employment held on the business register, which BRES
# updates (gva_vintages_documents.md). If the register used for year t holds employment from year t-1, value placed
# by it would follow jobs a year late. This tests that across every ITL3 area and industry.
#
# The test works on shares, so national revisions and national growth drop out: an area's share of an industry's
# GVA, against its share of the industry's BRES jobs, across the same set of areas. BRES counts jobs in September,
# and GVA covers the calendar year, so if ONS placed value with up-to-date employment, a jobs change counted at
# year t would show mostly in year t's GVA (and some in t-1), not in t+1.
#   1. Regression: the change in log GVA share in year t on the change in log jobs share in t+1 (a placebo), t and
#      t-1, with industry-by-year fixed effects and standard errors clustered by area
#   2. Events: clean steps in jobs (share up or down by half or more, at least 500 jobs, little change the year
#      before and after), and how much of the step the GVA share makes in each year around it
#   3. The same regression for each edition, each broad sector, and without the pandemic years
# Areas: ITL3 2021 areas in Great Britain (BRES has no Northern Ireland), West and East Cumbria combined, less five
# Scottish areas whose councils straddle ITL3 borders. Main edition: April 2024, the last on ITL 2021 areas, years to
# 2021 (2022 is provisional). Jobs changes are taken within one Nomis dataset (2009-2015 or 2015-2024).
# Writes docs/chunks/gva_vintages/outputs/:
#   jobs_lag_regressions.csv   coefficients for every specification
#   jobs_lag_events.csv        each clean jobs step, with the GVA share path around it
#   jobs_lag_same_year_share.csv  where GVA followed a step, the share of the move made in the step year
# Run from the project root:  Rscript code/gva_vintages/11_jobs_lag.R
source('code/gva_vintages/functions.R')
suppressPackageStartupMessages(library(fixest))
options(width = 200, dplyr.summarise.inform = FALSE)

files <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE) %>% filter(final) %>% arrange(data_to)
isic <- read_csv(file.path(gv_local, 'industry_sic.csv'), show_col_types = FALSE)
min_jobs <- 200; min_gva <- 10   # a cell counts in a year-on-year change if it has at least this many jobs and £m in both years

# AREAS----

l21 <- lookup_itl2021(); l25 <- lookup_itl2025()
straddle <- function(lk) lk %>% distinct(lad, itl3) %>% filter(str_starts(lad, 'S')) %>% group_by(lad) %>% filter(n() > 1) %>% pull(itl3) %>% unique()
drop21 <- straddle(l21); drop25 <- straddle(l25)
cat('Scottish ITL3s left out (a council straddles them): 2021 areas', paste(drop21, collapse = ', '), '| 2025 areas', paste(drop25, collapse = ', '), '\n')

# JOBS----

bres_new <- read_parquet(file.path(gv_local, 'bres_itl3.parquet')) %>% mutate(series = 'B')            # 2015-2024
bres_old <- read_parquet(file.path(gv_local, 'bres_itl3_2009_2015.parquet')) %>% mutate(series = 'A')  # 2009-2015, ITL 2021
jobs <- bind_rows(bres_old, bres_new) %>% select(geography, series, area = itl3, industry, year, jobs = employment)

# GVA----

# One edition's ITL3 current-price GVA on the areas of the jobs data. NUTS codes (UK...) become their ITL 2021
# equivalents; Cumbria is combined in 2021 areas. Areas whose names don't match the April 2024 edition's are dropped
# (the Dorset boundary change in December 2018 and December 2019)
cp3 <- open_ons() %>% filter(measure == 'cp', level == 3, version %in% files$version) %>%
  select(version, area_code, area_name, industry, year, value) %>% collect() %>%
  left_join(files %>% select(version, edition, data_to), by = 'version')
names24 <- cp3 %>% filter(edition == 'Apr 2024') %>% distinct(area_code, area_name)
gva_panel <- function(ed) {
  d <- cp3 %>% filter(edition == ed) %>% mutate(area_code = if_else(str_starts(area_code, 'UK'), paste0('TL', str_sub(area_code, 3)), area_code))
  geog <- if (n_distinct(d$area_code) >= 182) 'ITL 2025' else 'ITL 2021'
  if (geog == 'ITL 2021') {
    plain <- function(x) str_squish(str_to_lower(str_remove_all(str_replace_all(x, '&', ' and '), '[^A-Za-z ]')))
    nm <- d %>% distinct(area_code, area_name) %>% left_join(names24, by = 'area_code', suffix = c('', '_24')) %>%
      filter(is.na(area_name_24) | plain(area_name) != plain(area_name_24))
    if (nrow(nm)) cat(sprintf('  %s: left out, names differ from April 2024: %s\n', ed, paste(nm$area_code, collapse = ', ')))
    d <- d %>% filter(!area_code %in% nm$area_code, !area_code %in% drop21) %>%
      mutate(area_code = if_else(area_code %in% c('TLD11', 'TLD12'), 'TLD11+TLD12', area_code))
  } else d <- d %>% filter(!area_code %in% drop25)
  d %>% filter(!str_starts(area_code, 'TLN')) %>%
    group_by(edition, data_to, area = area_code, industry, year) %>% summarise(gva = sum(value), .groups = 'drop') %>%
    mutate(geography = geog)
}

# PANEL----

# Year-on-year changes in log shares. Shares are of the areas in the panel, by industry and year, for the most
# detailed industries in the edition's ITL3 table (less households, T). Jobs changes come from one dataset: 2010-2015
# from the 2009-2015 one, 2016-2024 from the 2015-2024 one
build_panel <- function(ed) {
  g <- gva_panel(ed)
  inds <- setdiff(leaf_keys(unique(g$industry), isic), 'T')
  g <- g %>% filter(industry %in% inds)
  j <- jobs %>% filter(geography == g$geography[1], industry %in% inds, area %in% unique(g$area))
  missing_areas <- setdiff(unique(g$area), unique(j$area))
  if (length(missing_areas)) stop(ed, ': areas with no jobs data: ', paste(missing_areas, collapse = ', '))
  gs <- g %>% filter(gva > 0) %>% group_by(industry, year) %>% mutate(g_share = gva / sum(gva)) %>% ungroup()
  js <- j %>% group_by(series, industry, year) %>% mutate(j_share = jobs / sum(jobs)) %>% ungroup() %>%
    arrange(year) %>% group_by(series, area, industry) %>%
    mutate(dj = if_else(jobs >= min_jobs & lag(jobs) >= min_jobs & lag(year) == year - 1, log(j_share / lag(j_share)), NA_real_)) %>%
    ungroup() %>%
    filter((series == 'A' & year <= 2015) | (series == 'B' & year >= 2016) | (series == 'B' & year == 2015 & !'A' %in% series)) %>%
    group_by(area, industry, year) %>% slice(1) %>% ungroup() %>% select(area, industry, year, jobs, j_share, dj)
  gs %>% arrange(year) %>% group_by(area, industry) %>%
    mutate(dg = if_else(gva >= min_gva & lag(gva) >= min_gva & lag(year) == year - 1, log(g_share / lag(g_share)), NA_real_)) %>%
    ungroup() %>% left_join(js, by = c('area', 'industry', 'year')) %>%
    group_by(area, industry) %>% arrange(year) %>%
    mutate(dj_lead = lead(dj), dj_lag = lag(dj), dj_lag2 = lag(dj, 2)) %>% ungroup() %>%
    mutate(area_ind = paste(area, industry), ind_year = paste(industry, year))
}
# Large changes are kept (they carry the signal) but capped, so a few tiny-base jumps don't dominate
cap <- function(x, k = 1.5) pmin(pmax(x, -k), k)

# REGRESSIONS----

fit <- function(p, label, years, f = dg ~ dj_lead + dj + dj_lag) {
  d <- p %>% filter(year %in% years) %>% mutate(across(c(dg, dj, dj_lead, dj_lag, dj_lag2), cap))
  m <- feols(as.formula(paste(deparse(f), '| ind_year')), data = d, cluster = ~area, notes = FALSE, warn = FALSE)
  ct <- coeftable(m)
  tibble(spec = label, term = rownames(ct), estimate = ct[, 1], se = ct[, 2], n = nobs(m),
         years = paste(range(years), collapse = '-'))
}
term_names <- c(dj_lead = 'jobs change, year after (placebo)', dj = 'jobs change, same year',
                dj_lag = 'jobs change, year before', dj_lag2 = 'jobs change, two years before')

main_ed <- 'Apr 2024'
cat('\nBuilding panels\n')
panels <- map(set_names(files$edition[files$edition != 'Dec 2017']), build_panel)
p <- panels[[main_ed]]
yrs_main <- 2011:(files$data_to[files$edition == main_ed] - 1)
# Kept for 12_lag_illusion.R: the main edition's panel, without its provisional year
write_parquet(p %>% filter(year <= max(yrs_main)) %>% select(area, industry, year, gva, g_share, jobs, j_share, dj, dg),
              file.path(gv_local, 'jobs_lag_panel.parquet'))

res <- bind_rows(
  fit(p, 'main', yrs_main),
  fit(p, 'main, with two years before', 2012:2021, dg ~ dj_lead + dj + dj_lag + dj_lag2),
  fit(p, 'without 2020-2021', 2011:2019),
  fit(p, '2011-2015 (older jobs dataset)', 2011:2015),
  fit(p, '2016-2021 (newer jobs dataset)', 2016:2021))

# Broad sectors, by the SIC divisions an industry key covers
sector_of <- function(k) {
  s <- min(isic$sic[isic$industry == k])
  case_when(s <= 9 ~ 'agriculture, mining', s <= 33 ~ 'manufacturing', s <= 39 ~ 'energy, water', s <= 43 ~ 'construction',
            s %in% c(84, 85, 86, 87, 88) ~ 'public services', TRUE ~ 'market services')
}
p <- p %>% mutate(sector = map_chr(industry, sector_of))
res <- bind_rows(res, map_dfr(sort(unique(p$sector)), \(s) fit(p %>% filter(sector == s), paste('sector:', s), yrs_main)))

# Each edition, on the years it had balanced (not its provisional year)
res <- bind_rows(res, map_dfr(names(panels), \(e) {
  dt <- files$data_to[files$edition == e]
  first <- if (panels[[e]]$geography[1] == 'ITL 2025') 2017 else 2011
  fit(panels[[e]], paste('edition:', e), first:(dt - 1))
}))
res <- res %>% mutate(term = term_names[term], lo = estimate - 1.96 * se, hi = estimate + 1.96 * se)
write_output(res %>% mutate(across(c(estimate, se, lo, hi), \(x) round(x, 4))), 'jobs_lag_regressions.csv')

cat('\nChange in log GVA share on change in log jobs share (industry-by-year fixed effects, standard errors clustered by area)\n')
print(res %>% transmute(spec, term = str_remove(term, 'jobs change, '), est = sprintf('%.3f (%.3f)', estimate, se), n) %>%
        pivot_wider(names_from = term, values_from = est) %>% as.data.frame(), row.names = FALSE)

# EVENTS: CLEAN STEPS IN JOBS----

# A clean step: the jobs share moves by half or more (up or down) between t-1 and t, by at least 500 jobs, and by
# less than 20% in the year before and the year after. The GVA share path is measured from t-1, as a fraction of the
# jobs step (both in logs): 1 means GVA moved as much as jobs; 0 means not at all
pp <- p %>% filter(year <= 2021) %>% group_by(area, industry) %>% arrange(year) %>%
  mutate(jobs_before = lag(jobs), gva_before = lag(gva), lg = log(g_share), lg_m1 = lag(lg), lg_m2 = lag(lg, 2),
         lg_p1 = lead(lg), lg_p2 = lead(lg, 2)) %>%
  ungroup()
events <- pp %>%
  filter(!is.na(dj), abs(dj) >= log(1.5), abs(jobs - jobs_before) >= 500, gva_before >= min_gva,
         !is.na(dj_lag), abs(dj_lag) < log(1.2), !is.na(dj_lead), abs(dj_lead) < log(1.2),
         !is.na(lg_m1), !is.na(lg_m2), !is.na(lg_p1)) %>%
  mutate(direction = if_else(dj > 0, 'jobs up', 'jobs down'),
         `t-2` = (lg_m2 - lg_m1) / dj, `t-1` = 0, t = (lg - lg_m1) / dj, `t+1` = (lg_p1 - lg_m1) / dj, `t+2` = (lg_p2 - lg_m1) / dj,
         moved_in_t = t, moved_in_t1 = `t+1` - t,
         timing = case_when(abs(`t+1`) < 0.25 ~ 'GVA hardly moved',
                            moved_in_t >= moved_in_t1 ~ 'mostly the same year', TRUE ~ 'mostly the year after')) %>%
  left_join(bind_rows(l21 %>% distinct(area = itl3, area_name = itl3_name), tibble(area = 'TLD11+TLD12', area_name = 'West and East Cumbria')),
            by = 'area') %>%
  select(area, area_name, industry, year, direction, jobs_before, jobs, gva, `t-2`, `t-1`, t, `t+1`, `t+2`, timing)
write_output(events %>% mutate(across(c(`t-2`, t, `t+1`, `t+2`), \(x) round(x, 3))), 'jobs_lag_events.csv')

cat(sprintf('\nClean jobs steps (April 2024 edition, 2010-2021): %d\n', nrow(events)))
cat('GVA share path as a fraction of the jobs step (median across steps):\n')
print(events %>% group_by(direction) %>% summarise(steps = n(), across(c(`t-2`, t, `t+1`, `t+2`), \(x) round(median(x, na.rm = TRUE), 2))) %>% as.data.frame(), row.names = FALSE)
cat('\nWhen the GVA moved:\n')
print(events %>% count(direction, timing) %>% group_by(direction) %>% mutate(share = round(n / sum(n), 2)) %>% as.data.frame(), row.names = FALSE)
cat('\nThe largest steps:\n')
print(events %>% arrange(desc(abs(jobs - jobs_before))) %>% head(25) %>%
        transmute(area_name = str_trunc(area_name, 32), industry, year, jobs_before, jobs, gva = round(gva),
                  t = round(t, 2), `t+1` = round(`t+1`, 2), `t+2` = round(`t+2`, 2), timing) %>% as.data.frame(), row.names = FALSE)

# How sure: among steps where GVA moved, is the move in the year after bigger than the move in the same year more
# often than not? A sign test. And the same summary for public services against the rest, and for bigger steps
# (doubling or halving, at least 1,000 jobs)
moved <- events %>% filter(timing != 'GVA hardly moved')
st <- binom.test(sum(moved$timing == 'mostly the year after'), nrow(moved))
cat(sprintf('\nSteps where GVA moved: %d; mostly the year after in %d (%.0f%%), sign test p = %.2f\n',
            nrow(moved), sum(moved$timing == 'mostly the year after'), 100 * mean(moved$timing == 'mostly the year after'), st$p.value))
ev_summary <- function(d, label) d %>% summarise(group = label, steps = n(), across(c(t, `t+1`, `t+2`), \(x) round(median(x, na.rm = TRUE), 2)),
                                                 year_after_share = round(mean(timing[timing != 'GVA hardly moved'] == 'mostly the year after'), 2))
ev_sec <- events %>% mutate(sector = map_chr(industry, sector_of))
print(bind_rows(
  ev_summary(events, 'all steps'),
  ev_summary(ev_sec %>% filter(sector == 'public services'), 'public services'),
  ev_summary(ev_sec %>% filter(sector != 'public services'), 'everything else'),
  ev_summary(ev_sec %>% filter(sector == 'manufacturing'), 'manufacturing'),
  ev_summary(ev_sec %>% filter(sector == 'market services'), 'market services'),
  ev_summary(events %>% filter(abs(log(jobs / jobs_before)) >= log(2), abs(jobs - jobs_before) >= 1000), 'doubling or halving, 1,000+ jobs')) %>%
    as.data.frame(), row.names = FALSE)

# Against correct timing. BRES counts jobs in September. If a move counted at year t happened at a random point in
# the twelve months to September t, a calendar-year measure would show on average 72% of it in year t and the rest
# in t+1 (the move is before 1 January in a quarter of cases, so all of year t is at the new place; otherwise year t
# is split, by on average 62.5% at the new place). So for steps where GVA ended up moving with jobs (by t+1, at least a
# quarter of the jobs step, in the same direction), the share of the t+1 move already made in year t should be about
# 0.72 if value tracked when work moved, 1 if ONS placed year t's value by September t's employment, and 0 if by the
# previous September's. Median and bootstrap 95% interval
expected_same_year <- 0.25 + integrate(\(u) 1 - u, 0, 0.75)$value
cat(sprintf('\nExpected share of the move in the same year: %.2f if value tracked when work moved; 1 with that year\'s count; 0 with the year before\'s\n', expected_same_year))
share_t <- function(d, label, B = 2000) {
  f <- d %>% filter(`t+1` >= 0.25) %>% mutate(f = t / `t+1`) %>% pull(f)
  set.seed(20261118)
  boot <- replicate(B, median(sample(f, replace = TRUE)))
  tibble(group = label, steps = length(f), median_share_in_same_year = round(median(f), 2),
         lo = round(quantile(boot, 0.025), 2), hi = round(quantile(boot, 0.975), 2))
}
big <- ev_sec %>% filter(abs(log(jobs / jobs_before)) >= log(2), abs(jobs - jobs_before) >= 1000)
same_year_share <- bind_rows(
  share_t(ev_sec, 'all steps'), share_t(ev_sec %>% filter(sector == 'public services'), 'public services'),
  share_t(ev_sec %>% filter(sector != 'public services'), 'everything else'),
  share_t(ev_sec %>% filter(sector == 'manufacturing'), 'manufacturing'),
  share_t(ev_sec %>% filter(sector == 'market services'), 'market services'),
  share_t(big, 'doubling or halving, 1,000+ jobs'))
write_output(same_year_share, 'jobs_lag_same_year_share.csv')
print(same_year_share %>% as.data.frame(), row.names = FALSE)
mb <- big %>% filter(timing != 'GVA hardly moved')
cat(sprintf('Bigger steps where GVA moved: %d; mostly the year after in %d, sign test p = %.3f\n',
            nrow(mb), sum(mb$timing == 'mostly the year after'), binom.test(sum(mb$timing == 'mostly the year after'), nrow(mb))$p.value))
