# STEP 12: the GVA-per-job illusion from the one-year lag, and whether averaging over years removes it
#
# 11_jobs_lag.R found that in market industries a large part of GVA follows BRES jobs a year late. So in the year an
# area's jobs in an industry step up, its GVA per job dips (the jobs have arrived, much of the value hasn't), and in
# the year they step down it spikes. This measures that, and whether two- or three-year averages remove it.
#
# Relative GVA per job: an area's share of an industry's GVA over its share of the industry's jobs, across the 162
# Great Britain ITL3 areas of the lag test (April 2024 edition, 2009-2021). 1 means the industry's average across
# those areas. Four versions, each from sums of GVA and jobs over a window of years (area and all areas alike):
#   annual           this year
#   two_year         this year and last
#   three_centred    last year, this year and next (a trailing three-year average is the same series a year later,
#                    so it isn't shown separately)
#   lag_matched      this year's GVA against jobs averaged over this year and last (matching GVA's timing, not a smooth)
#
# Three measures of the illusion:
#   1. Excursion at clean jobs steps (from 11_jobs_lag.R, 2012-2017 so every version has room either side): how far
#      relative GVA per job goes beyond both its level before the step and its settled level after, in the direction
#      the lag predicts (a dip when jobs rise, a spike when they fall). 'Before' and 'after' are measured with windows
#      that don't overlap the step year or the year after it. Compared with the same measure for cells whose jobs
#      were stable (the noise baseline)
#   2. Bounces: a move of 50% or more in relative GVA per job, reversed by at least half the next year; how many,
#      and how many sit within a year of a clean jobs step
#   3. Extreme flags: relative GVA per job of 3 or more, or a third or less, in one year only (transient) or not
# Writes docs/chunks/gva_vintages/outputs/lag_illusion_*.csv and local/gva_vintages/lag_illusion_cells.parquet and itl3_2021_map.gpkg
# Run from the project root, after 11_jobs_lag.R:  Rscript code/gva_vintages/12_lag_illusion.R
source('code/gva_vintages/functions.R')
options(width = 200, dplyr.summarise.inform = FALSE)

min_jobs <- 200; min_gva <- 10     # a cell counts in a year if it has at least this many jobs and £m
years <- 2009:2021                 # jobs from 2009; 2022 was the April 2024 edition's provisional year

variants <- tribble(
  ~variant,         ~label,                                      ~g_from, ~g_to, ~j_from, ~j_to,
  'annual',         'Single year',                                     0,     0,       0,     0,
  'two_year',       'Two-year average (this year and last)',          -1,     0,      -1,     0,
  'three_centred',  'Three-year average (last, this and next year)',  -1,     1,      -1,     1,
  'lag_matched',    'Jobs averaged over this year and last',           0,     0,      -1,     0)
write_output(variants, 'lag_illusion_variants.csv')

# THE PANEL----

p <- read_parquet(file.path(gv_local, 'jobs_lag_panel.parquet')) %>% filter(year %in% years, !is.na(jobs), gva > 0) %>%
  mutate(g_tot = gva / g_share, j_tot = jobs / j_share,
         ok = jobs >= min_jobs & gva >= min_gva) %>%
  select(area, industry, year, gva, jobs, g_tot, j_tot, ok, dj, dg)
# Every area-industry gets every year, so shifting by k rows is shifting by k years
p <- p %>% complete(nesting(area, industry), year = years)

shift <- function(x, k) if (k < 0) lag(x, -k) else if (k > 0) lead(x, k) else x
win_sum <- function(x, from, to) Reduce(`+`, map(from:to, \(k) shift(x, k)))
win_all <- function(x, from, to) Reduce(`&`, map(from:to, \(k) coalesce(shift(x, k), FALSE)))

cells <- p %>% arrange(area, industry, year) %>% group_by(area, industry)
for (i in seq_len(nrow(variants))) {
  v <- variants[i, ]
  cells <- cells %>% mutate(
    !!paste0('rp_', v$variant) := (win_sum(gva, v$g_from, v$g_to) / win_sum(g_tot, v$g_from, v$g_to)) /
                                    (win_sum(jobs, v$j_from, v$j_to) / win_sum(j_tot, v$j_from, v$j_to)),
    !!paste0('ok_', v$variant) := win_all(ok, min(v$g_from, v$j_from), max(v$g_to, v$j_to)))
}
cells <- cells %>% ungroup()
long <- cells %>% select(area, industry, year, starts_with('rp_'), starts_with('ok_')) %>%
  pivot_longer(-c(area, industry, year), names_to = c('.value', 'variant'), names_pattern = '(rp|ok)_(.*)') %>%
  filter(!is.na(rp), rp > 0) %>% mutate(lrp = log(rp))
write_parquet(long, file.path(gv_local, 'lag_illusion_cells.parquet'))

# 1. EXCURSIONS AT CLEAN JOBS STEPS----

events <- read_csv(file.path(output_dir, 'jobs_lag_events.csv'), show_col_types = FALSE) %>%
  mutate(big = abs(log(jobs / jobs_before)) >= log(2) & abs(jobs - jobs_before) >= 1000)
# Stable cells as a baseline: at least 500 jobs, jobs share within 5% of the year before, and within 10% in the
# years either side
stable <- cells %>% group_by(area, industry) %>% arrange(year) %>%
  mutate(dj_lag = lag(dj), dj_lead = lead(dj), jobs_before = lag(jobs)) %>% ungroup() %>%
  filter(!is.na(dj), abs(dj) < log(1.05), abs(dj_lag) < log(1.1), abs(dj_lead) < log(1.1),
         jobs >= 500, jobs_before >= 500, gva >= min_gva) %>%
  select(area, industry, year)

# For one variant: 'before' is the last year whose window ends before the step year; 'after' the first whose window
# starts two years after it; the excursion is the furthest the years between go beyond both, in the given direction
excursion <- function(steps, v, dir_col) {
  pre_k <- -1 - max(v$g_to, v$j_to); post_k <- 2 - min(v$g_from, v$j_from)
  path <- steps %>% select(id, area, industry, step_year = year, dir = all_of(dir_col)) %>%
    crossing(k = pre_k:post_k) %>% mutate(year = step_year + k) %>%
    left_join(long %>% filter(variant == v$variant) %>% select(area, industry, year, lrp, ok), by = c('area', 'industry', 'year'))
  path %>% group_by(id, dir) %>%
    summarise(complete = all(!is.na(lrp)) & all(coalesce(ok, FALSE)),
              before = lrp[k == pre_k][1], after = lrp[k == post_k][1],
              lowest = min(lrp[k > pre_k & k < post_k]), highest = max(lrp[k > pre_k & k < post_k]), .groups = 'drop') %>%
    filter(complete) %>%
    mutate(excursion = if_else(dir == 'dip', pmax(0, pmin(before, after) - lowest), pmax(0, highest - pmax(before, after))),
           settled_change = after - before, variant = v$variant) %>%
    select(id, variant, dir, before, after, settled_change, excursion)
}
ev <- events %>% filter(year %in% 2012:2017) %>% mutate(id = row_number(), dir = if_else(direction == 'jobs up', 'dip', 'spike'))
ev_exc <- map_dfr(seq_len(nrow(variants)), \(i) excursion(ev, variants[i, ], 'dir')) %>%
  left_join(ev %>% select(id, area, area_name, industry, year, direction, jobs_before, jobs, big), by = 'id')
# Stable cells: both directions, to match jobs-up steps (dips) and jobs-down steps (spikes)
st <- stable %>% filter(year %in% 2012:2017) %>% mutate(id = row_number()) %>% crossing(dir = c('dip', 'spike'))
st_exc <- map_dfr(seq_len(nrow(variants)), \(i) excursion(st %>% mutate(id = paste(id, dir)), variants[i, ], 'dir'))
# Only steps and stable cells that every version can measure, so the comparison is like for like
keep_ev <- ev_exc %>% count(id) %>% filter(n == nrow(variants)) %>% pull(id)
keep_st <- st_exc %>% count(id) %>% filter(n == nrow(variants)) %>% pull(id)
ev_exc <- ev_exc %>% filter(id %in% keep_ev); st_exc <- st_exc %>% filter(id %in% keep_st)
write_output(ev_exc %>% mutate(across(c(before, after, settled_change, excursion), \(x) round(x, 4))), 'lag_illusion_event_excursions.csv')

pct <- function(x) 100 * (exp(x) - 1)
summ <- function(d, group) d %>% group_by(variant) %>%
  summarise(group = group, n = n(), median_pct = round(pct(median(excursion)), 1), mean_pct = round(pct(mean(excursion)), 1),
            over_10pct = round(100 * mean(excursion > log(1.1)), 1), over_25pct = round(100 * mean(excursion > log(1.25)), 1))
exc_summary <- bind_rows(
  summ(ev_exc, 'clean jobs steps'),
  summ(ev_exc %>% filter(big), 'big steps (doubling or halving, 1,000+ jobs)'),
  summ(ev_exc %>% filter(direction == 'jobs up'), 'jobs up (dips)'),
  summ(ev_exc %>% filter(direction == 'jobs down'), 'jobs down (spikes)'),
  summ(st_exc, 'stable jobs (noise baseline)')) %>%
  left_join(variants %>% select(variant, label), by = 'variant') %>%
  mutate(variant = factor(variant, variants$variant)) %>% arrange(group, variant)
write_output(exc_summary, 'lag_illusion_excursions.csv')
cat(sprintf('Clean steps 2012-2017 measurable by every version: %d (big: %d). Stable cells: %d\n',
            n_distinct(ev_exc$id), n_distinct(ev_exc$id[ev_exc$big]), n_distinct(st_exc$id) / 2))
cat('\nExcursion beyond the before and after levels, in the direction the lag predicts (%):\n')
print(exc_summary %>% select(group, variant, n, median_pct, mean_pct, over_10pct, over_25pct) %>% as.data.frame(), row.names = FALSE)

# Average paths around the steps, for the chart: relative GVA per job against each version's own level before the step
# (the last year whose window ends before the step year, as for the excursions), so no version's reference point
# already contains the step
paths <- map_dfr(seq_len(nrow(variants)), \(i) {
  v <- variants[i, ]
  pre_k <- -1 - max(v$g_to, v$j_to)
  ev %>% filter(id %in% keep_ev) %>% select(id, area, industry, step_year = year, direction, big) %>%
    crossing(k = -4:4) %>% mutate(year = step_year + k) %>%
    left_join(long %>% filter(variant == v$variant) %>% select(area, industry, year, lrp), by = c('area', 'industry', 'year')) %>%
    group_by(id) %>% mutate(rel = lrp - lrp[k == pre_k][1]) %>% ungroup() %>% mutate(variant = v$variant, reference_k = pre_k)
}) %>% filter(!is.na(rel)) %>%
  group_by(variant, reference_k, direction, k) %>% summarise(steps = n(), median_rel = median(rel), q25 = quantile(rel, 0.25), q75 = quantile(rel, 0.75), .groups = 'drop')
write_output(paths %>% mutate(across(c(median_rel, q25, q75), \(x) round(x, 4))), 'lag_illusion_paths.csv')

# 2. BOUNCES----

step_years <- events %>% select(area, industry, step = year)
# Changes only between consecutive years (cells drop out in years they're too small)
bounces <- long %>% filter(year %in% 2009:2021) %>% group_by(variant, area, industry) %>% arrange(year) %>%
  mutate(ch = if_else(lag(year) == year - 1, lrp - lag(lrp), NA_real_), ch_next = lead(ch), ok_run = ok & lag(ok) & lead(ok)) %>%
  ungroup() %>% filter(year %in% 2010:2020) %>%
  filter(coalesce(ok_run, FALSE), !is.na(ch), !is.na(ch_next)) %>%
  mutate(bounce = abs(ch) >= log(1.5) & sign(ch_next) == -sign(ch) & abs(ch_next) >= 0.5 * abs(ch))
near_step <- bounces %>% filter(bounce) %>% select(variant, area, industry, year) %>%
  inner_join(step_years, by = c('area', 'industry'), relationship = 'many-to-many') %>%
  filter(abs(year - step) <= 1) %>% distinct(variant, area, industry, year) %>% mutate(near_step = TRUE)
bounces <- bounces %>% left_join(near_step, by = c('variant', 'area', 'industry', 'year')) %>% mutate(near_step = coalesce(near_step, FALSE))
# Which side drives a single-year bounce: the jobs share or the GVA share (their changes in the bounce year)
bounces <- bounces %>% left_join(cells %>% select(area, industry, year, dj, dg), by = c('area', 'industry', 'year')) %>%
  mutate(side = case_when(variant != 'annual' | !bounce ~ NA_character_,
                          abs(dj) > abs(dg) ~ 'jobs', TRUE ~ 'GVA'))
bounce_summary <- bounces %>% group_by(variant) %>%
  summarise(cells = n(), bounces = sum(bounce), per_1000 = round(1000 * mean(bounce), 1), near_a_step = sum(bounce & near_step),
            jobs_side = sum(side == 'jobs', na.rm = TRUE), gva_side = sum(side == 'GVA', na.rm = TRUE)) %>%
  left_join(variants %>% select(variant, label), by = 'variant') %>% mutate(variant = factor(variant, variants$variant)) %>% arrange(variant)
write_output(bounce_summary, 'lag_illusion_bounces.csv')
cat('\nBounces (a 50%+ move in relative GVA per job, half reversed the next year), 2010-2020:\n')
print(bounce_summary %>% select(-label) %>% as.data.frame(), row.names = FALSE)

# 3. EXTREME FLAGS----

# Transient: extreme this year, measured and not extreme in the years either side
flags <- long %>% filter(year %in% 2009:2021, ok) %>% group_by(variant, area, industry) %>% arrange(year) %>%
  mutate(extreme = rp >= 3 | rp <= 1/3,
         neighbours = coalesce(lag(year) == year - 1 & lead(year) == year + 1, FALSE),
         transient = extreme & neighbours & !coalesce(lag(extreme), TRUE) & !coalesce(lead(extreme), TRUE)) %>%
  ungroup() %>% filter(year %in% 2010:2020)
flag_summary <- flags %>% group_by(variant) %>%
  summarise(area_industries_ever_extreme = n_distinct(paste(area, industry)[extreme]),
            cell_years = n(), extreme_years = sum(extreme), transient_years = sum(transient)) %>%
  left_join(variants %>% select(variant, label), by = 'variant') %>% mutate(variant = factor(variant, variants$variant)) %>% arrange(variant)
write_output(flag_summary, 'lag_illusion_flags.csv')
cat('\nRelative GVA per job of 3+ or a third or less, 2010-2020:\n')
print(flag_summary %>% select(-label) %>% as.data.frame(), row.names = FALSE)

# FOR THE REPORT----

# Series for named cases and the largest steps (every version, every year)
area_names <- read_csv(file.path(output_dir, 'jobs_lag_events.csv'), show_col_types = FALSE) %>% distinct(area, area_name) %>%
  bind_rows(lookup_itl2021() %>% distinct(area = itl3, area_name = itl3_name)) %>% distinct(area, .keep_all = TRUE)
top_steps <- events %>% arrange(desc(abs(jobs - jobs_before))) %>% distinct(area, industry, .keep_all = TRUE) %>% head(12)
cases <- bind_rows(tibble(area = c('TLI74', 'TLI75'), industry = '49-51'), tibble(area = 'TLD63', industry = '72-73'),
                   top_steps %>% select(area, industry)) %>% distinct()
series <- cases %>% inner_join(cells, by = c('area', 'industry')) %>% filter(!is.na(gva)) %>%
  select(area, industry, year, gva, jobs, starts_with('rp_')) %>%
  left_join(area_names, by = 'area')
write_output(series %>% mutate(across(starts_with('rp_'), \(x) round(x, 4))), 'lag_illusion_series.csv')
write_output(top_steps %>% select(area, area_name, industry, year, direction, jobs_before, jobs), 'lag_illusion_top_steps.csv')

# London transport (49-51), every ITL3 area, for the map
write_output(long %>% filter(str_starts(area, 'TLI'), industry == '49-51', year %in% 2012:2018, variant %in% c('annual', 'three_centred')) %>%
               mutate(rp = round(rp, 4)) %>% select(area, year, variant, rp, ok), 'lag_illusion_london_transport.csv')

# By area, for the GB maps: clean steps, GVA that moved a year late (the change in the area's GVA share from the
# step year to the next, valued at the next year's industry total), transient flags and bounces by version
late <- events %>% select(area, industry, year) %>%
  left_join(cells %>% select(area, industry, year, gva, g_tot), by = c('area', 'industry', 'year')) %>%
  left_join(cells %>% transmute(area, industry, year = year - 1, gva_next = gva, g_tot_next = g_tot), by = c('area', 'industry', 'year')) %>%
  mutate(late_gva = abs(gva_next / g_tot_next - gva / g_tot) * g_tot_next)
by_area <- events %>% count(area, name = 'steps') %>%
  full_join(late %>% group_by(area) %>% summarise(late_gva = sum(late_gva, na.rm = TRUE)), by = 'area') %>%
  full_join(flags %>% filter(variant %in% c('annual', 'three_centred')) %>% group_by(area, variant) %>%
              summarise(transient = sum(transient)) %>% pivot_wider(names_from = variant, values_from = transient, names_prefix = 'transient_'),
            by = 'area') %>%
  full_join(bounces %>% filter(variant %in% c('annual', 'three_centred')) %>% group_by(area, variant) %>%
              summarise(b = sum(bounce)) %>% pivot_wider(names_from = variant, values_from = b, names_prefix = 'bounces_'), by = 'area') %>%
  mutate(across(-area, \(x) coalesce(x, 0))) %>% left_join(area_names, by = 'area')
write_output(by_area %>% mutate(late_gva = round(late_gva)), 'lag_illusion_by_area.csv')
# Each step, for the interactive map's pop-ups
write_output(events %>% left_join(late %>% select(area, industry, year, late_gva), by = c('area', 'industry', 'year')) %>%
               left_join(cells %>% select(area, industry, year, rp_annual, rp_three_centred), by = c('area', 'industry', 'year')) %>%
               select(area, area_name, industry, year, direction, jobs_before, jobs, late_gva, rp_annual, rp_three_centred) %>%
               mutate(across(c(late_gva, rp_annual, rp_three_centred), \(x) round(x, 2))), 'lag_illusion_steps.csv')
cat(sprintf('\nGVA that moved a year late at clean steps, 2011-2020: £%s million over %d steps in %d areas\n',
            fmt(sum(late$late_gva, na.rm = TRUE)), nrow(events), n_distinct(events$area)))

# Boundaries for the maps: ITL3 2021, West and East Cumbria joined as in the data
b <- itl3_2021_boundaries() %>% rename(area = ITL321CD, area_name = ITL321NM) %>%
  mutate(area = if_else(area %in% c('TLD11', 'TLD12'), 'TLD11+TLD12', area)) %>%
  group_by(area) %>% summarise(area_name = paste(area_name, collapse = ' and '), .groups = 'drop') %>%
  mutate(in_panel = area %in% unique(cells$area))
sf::st_write(b, file.path(gv_local, 'itl3_2021_map.gpkg'), delete_dsn = TRUE, quiet = TRUE)
cat(sprintf('Map areas: %d (%d in the panel)\n', nrow(b), sum(b$in_panel)))

# Industry names, as the April 2024 edition's ITL3 table gives them
write_output(open_ons() %>% filter(version == 'v11', level == 3, measure == 'cp') %>% distinct(industry, ind_desc) %>% collect() %>%
               filter(industry %in% unique(cells$industry)) %>% arrange(industry), 'lag_illusion_industries.csv')
