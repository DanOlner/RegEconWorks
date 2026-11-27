# Checks for the LQ viewer (docs/chunks/uncertainty_from_the_ABS/viewers/lq/).
# The page draws its own Monte Carlo samples in the browser (viewers/shared/lq_sim.js). This runs
# that same JavaScript in node and compares it with the R version, lq_window_draws() in
# code/ABS_viewer_functions.R. The two use different random numbers, so draws-based numbers should
# agree to within Monte Carlo error, and central LQs exactly (up to the rounding in the data file).
#
# 1. Central LQs, P(LQ > 1), 95% ranges and P(LQ rose): JS against R
# 2. How much the new denominators (published UK totals) move central LQs, against lq_draws(),
#    which summed the visible regions only
# 3. Browser timings
# 4. Leaving London out: the browser's central LQs against a hand calculation from the published
#    numbers, LQ = (x_rs / T_r) / ((UK_s - London_s) / (sum of the other regions' totals))
# 5. 3-year windows that use 2 years where one is missing: JS against R on the 2-year cells
#
# Needs node, and viewers/data/lq_inputs_aGVA.js from code/ABS_viewer_dataprep.R.
# Prints results only, writes nothing. Takes about a minute.
source('code/ABS_viewer_functions.R')
library(jsonlite)

abs_long <- read_csv('data/abs_itl1_long.csv', col_types = cols(SIC_code = 'c'), show_col_types = FALSE)
inputs <- map(set_names(c('section', 'division')), ~ lq_inputs(abs_long, .x))

n_check <- 4000
configs <- tribble(
  ~name,                          ~level,     ~end,          ~start,        ~rho, ~exclude, ~min_years,
  'division 2024',                'division', list(2024),    list(NULL),    0,    NA,       NA,
  'division 2024 vs 2012',        'division', list(2024),    list(2012),    0,    NA,       NA,
  'division 2022-24 vs 2012-14, rho 0.45', 'division', list(2022:2024), list(2012:2014), 0.45, NA, NA,
  'division 2023 vs 2022, rho 0.45', 'division', list(2023), list(2022), 0.45,  NA,       NA,
  'section 2024 vs 2015',         'section',  list(2024),    list(2015),    0,    NA,       NA,
  'division 2024, no London',     'division', list(2024),    list(NULL),    0,    'TLI',    NA,
  'division 2022-24 vs 2012-14, rho 0.45, no London', 'division', list(2022:2024), list(2012:2014), 0.45, 'TLI', NA,
  'section 2024 vs 2015, no London', 'section', list(2024),  list(2015),    0,    'TLI',    NA,
  'division 2022-24 vs 2012-14, 2 of 3', 'division', list(2022:2024), list(2012:2014), 0, NA, 2,
  'division 2022-24 vs 2012-14, rho 0.45, no London, 2 of 3', 'division', list(2022:2024), list(2012:2014), 0.45, 'TLI', 2
)

js_config <- configs %>%
  transmute(level, end = map(end, ~ as.list(.x[[1]])), start = map(start, ~ if (is.null(.x[[1]])) NULL else as.list(.x[[1]])),
            n = n_check, rho, exclude, min_years)
js_json <- toJSON(js_config, dataframe = 'rows', auto_unbox = TRUE, null = 'null')
js_out <- fromJSON(system2('node', c('code/ABS_viewer_lq_check.js', shQuote(js_json)), stdout = TRUE),
                   simplifyDataFrame = TRUE)


# 1. JS AGAINST R----

cat('==== 1. Browser (JS) against R, ', n_check, ' draws each ====\n', sep = '')

r_summary <- function(inp, end, start, rho, exclude = NULL, min_years = NULL) {
  mins <- function(yrs) if (is.null(min_years)) length(yrs) else min_years
  we <- lq_window_draws(inp, end, n_draws = n_check, rho1 = rho, seed = 1000, exclude = exclude, min_years = mins(end))
  out <- we$cells %>%
    mutate(p_above1 = rowMeans(we$lq > 1),
           q025 = apply(we$lq, 1, quantile, 0.025, na.rm = TRUE),
           q975 = apply(we$lq, 1, quantile, 0.975, na.rm = TRUE))
  if (!is.null(start)) {
    ws <- lq_window_draws(inp, start, n_draws = n_check, rho1 = rho, seed = 1000, exclude = exclude, min_years = mins(start))
    ratio <- we$lq / ws$lq
    out <- out %>% mutate(p_rose = rowMeans(ratio > 1),
                          change_q025 = apply(ratio, 1, quantile, 0.025, na.rm = TRUE),
                          change_q975 = apply(ratio, 1, quantile, 0.975, na.rm = TRUE))
  }
  out
}

comparison <- map_dfr(seq_len(nrow(configs)), function(i) {
  cf <- configs[i, ]
  r <- r_summary(inputs[[cf$level]], cf$end[[1]][[1]], cf$start[[1]][[1]], cf$rho,
                 exclude = if (is.na(cf$exclude)) NULL else cf$exclude,
                 min_years = if (is.na(cf$min_years)) NULL else cf$min_years)
  js <- js_out$rows[[i]] %>% as_tibble()
  both <- inner_join(r, js, by = c('ITL_code', 'SIC_code'), suffix = c('_r', '_js')) %>%
    filter(!is.na(central_r), !is.na(central_js))
  # Monte Carlo SD of a difference between two independent estimates of the same probability
  mc_sd <- function(p) sqrt(2 * p * (1 - p) / n_check)
  res <- tibble(
    config = cf$name,
    cells = nrow(both),
    # Cells left out (hidden, negative or unstable). 'Unstable' depends on the draws, so a borderline
    # cell can differ between the two
    left_out_r = sum(is.na(r$central)), left_out_js = sum(is.na(js$central)),
    central_max_rel_diff = max(abs(both$central_js / both$central_r - 1)),
    p_above1_max_diff = max(abs(both$p_above1_js - both$p_above1_r)),
    p_above1_within_3sd = mean(abs(both$p_above1_js - both$p_above1_r) <= 3 * pmax(mc_sd((both$p_above1_r + both$p_above1_js) / 2), 1 / n_check)),
    range95_median_rel_diff = median(abs(log((both$q975_js / both$q025_js)) / log(both$q975_r / both$q025_r) - 1))
  )
  if ('p_rose_r' %in% names(both)) {
    b2 <- both %>% filter(!is.na(p_rose_r), !is.na(p_rose_js))
    res <- res %>% mutate(
      p_rose_max_diff = max(abs(b2$p_rose_js - b2$p_rose_r)),
      p_rose_within_3sd = mean(abs(b2$p_rose_js - b2$p_rose_r) <= 3 * pmax(mc_sd((b2$p_rose_r + b2$p_rose_js) / 2), 1 / n_check)),
      change_range95_median_rel_diff = median(abs(log(b2$change_q975_js / b2$change_q025_js) / log(b2$change_q975_r / b2$change_q025_r) - 1))
    )
  }
  res
})

comparison %>%
  mutate(across(where(is.double), ~ signif(., 3))) %>%
  pivot_longer(-config, values_transform = as.character) %>%
  pivot_wider(names_from = config) %>%
  as.data.frame() %>%
  print()
cat('\nAbout 99.7% of probabilities should be within 3 Monte Carlo SDs if the two agree.\n')


# 2. NEW DENOMINATORS AGAINST THE OLD ROW SUMS----

cat('\n==== 2. Central LQs, 2023, division: published UK totals vs summing the visible regions ====\n')

legacy <- read_csv('data/abs_itl1_aGVA_legacyshape.csv', col_types = cols(SIC07_code = 'c'), show_col_types = FALSE)
old <- lq_draws(legacy %>% filter(year == 2023), n_draws = 2, rho1 = 0)[['2023']]$meta %>%
  filter(!is_remainder, value > 0) %>%
  select(ITL_code, SIC_code = SIC07_code, LQ_old = LQ)
new <- lq_window_draws(inputs$division, 2023, n_draws = 2)$cells %>% rename(LQ_new = central)
hidden_2023 <- inputs$division$hidden %>% filter(year == 2023) %>% select(SIC_code, n_hidden)

inner_join(old, new, by = c('ITL_code', 'SIC_code')) %>%
  left_join(hidden_2023, by = 'SIC_code') %>%
  filter(!is.na(LQ_new)) %>%
  mutate(change_pct = 100 * (LQ_new / LQ_old - 1), any_hidden = n_hidden > 0) %>%
  group_by(any_hidden) %>%
  summarise(cells = n(), median_change_pct = round(median(change_pct), 1),
            share_moved_over_5pct = round(mean(abs(change_pct) > 5), 3), .groups = 'drop') %>%
  as.data.frame() %>%
  print()
cat('any_hidden: the sector has at least one hidden region that year, so the old UK sector total was too small.\n')


# 3. TIMINGS----

cat('\n==== 3. Browser calculation time in node (', n_check, ' draws; the page uses 1,000) ====\n', sep = '')
tibble(config = configs$name, ms = round(js_out$ms)) %>% as.data.frame() %>% print()


# 4. LEAVING LONDON OUT: HAND CALCULATION----

cat('\n==== 4. Leaving London out, 2024: browser central LQs against a hand calculation ====\n')

# Straight from the published numbers, for cells where London's value is published. The
# rest-of-UK total is the other 11 regions' totals. The rest-of-UK sector total is the sum of the
# other 11 regions where none is hidden (as everywhere on the page: with nothing hidden, a sector's
# total is the sum of its regions, which can differ slightly from the published UK value), and
# UK - London where some are.
hand_ex_london <- function(lvl, yr) {
  regions <- names(region_short)
  d <- abs_long %>% filter(variable == 'aGVA', year == yr)
  tot <- d %>% filter(level == 'total', ITL_code %in% regions) %>% select(ITL_code, T_r = value)
  G_rest <- sum(tot$T_r[tot$ITL_code != 'TLI'])
  uk <- d %>% filter(level == lvl, ITL_code == 'UK') %>% select(SIC_code, uk = value)
  cells <- d %>% filter(level == lvl, ITL_code %in% regions) %>% select(ITL_code, SIC_code, x = value) %>%
    complete(ITL_code = regions, SIC_code)
  lon <- cells %>% filter(ITL_code == 'TLI') %>% select(SIC_code, x_lon = x)
  rest <- cells %>% filter(ITL_code != 'TLI') %>%
    group_by(SIC_code) %>% summarise(rest_sum = sum(x), .groups = 'drop')   # NA if any is hidden
  cells %>%
    filter(ITL_code != 'TLI') %>%
    left_join(tot, by = 'ITL_code') %>% left_join(uk, by = 'SIC_code') %>%
    left_join(lon, by = 'SIC_code') %>% left_join(rest, by = 'SIC_code') %>%
    filter(!is.na(x), x > 0, !is.na(uk), !is.na(x_lon)) %>%
    mutate(rest_s = ifelse(is.na(rest_sum), uk - x_lon, rest_sum),
           lq_hand = (x / T_r) / (rest_s / G_rest))
}

js_rows <- function(name) js_out$rows[[match(name, configs$name)]] %>% as_tibble()
hand_vs_js <- function(lvl, name) {
  js <- js_rows(name)
  both <- hand_ex_london(lvl, 2024) %>% inner_join(js %>% filter(!is.na(central)), by = c('ITL_code', 'SIC_code'))
  tibble(level = lvl, cells_compared = nrow(both),
         max_rel_diff = signif(max(abs(both$central / both$lq_hand - 1)), 3),
         js_left_out_rest_of_uk_unknown = sum(js$flag == 7),
         js_london_cells_dropped = sum(js$flag == 8))
}
bind_rows(hand_vs_js('division', 'division 2024, no London'),
          hand_vs_js('section', 'section 2024 vs 2015, no London')) %>%
  as.data.frame() %>% print()
cat('Flag 7: London and another region hidden, so the rest-of-UK total for that division is unknown.\n')

# Within one industry, leaving London out multiplies every other region's LQ by the same factor
ratios <- inner_join(js_rows('division 2024') %>% select(ITL_code, SIC_code, full = central),
                     js_rows('division 2024, no London') %>% select(ITL_code, SIC_code, rest = central),
                     by = c('ITL_code', 'SIC_code')) %>%
  filter(!is.na(full), !is.na(rest)) %>%
  group_by(SIC_code) %>%
  summarise(spread = max(rest / full) / min(rest / full) - 1, .groups = 'drop')
cat('Same factor within each division: largest spread of (no London / whole UK) across regions =',
    signif(max(ratios$spread), 3), 'over', nrow(ratios), 'divisions\n')


# 5. TWO YEARS OF THREE----

cat('\n==== 5. 3-year windows using 2 years where one is missing (2022-24) ====\n')

# The new code path: cells that use 2 of the 3 years. JS against R on those cells only, and how
# many cells each setting shows next to the plain 3-year window.
two_of_three <- function(strict_name, flex_name, rho, exclude = NULL) {
  r <- r_summary(inputs$division, 2022:2024, NULL, rho, exclude = exclude, min_years = 2)
  js <- js_rows(flex_name)
  both <- inner_join(r, js, by = c('ITL_code', 'SIC_code'), suffix = c('_r', '_js')) %>%
    filter(!is.na(central_r), !is.na(central_js), years_used_r == 2)
  mc_sd <- function(p) sqrt(2 * p * (1 - p) / n_check)
  tibble(setting = if (is.null(exclude)) 'whole UK' else 'no London',
         cells_3yr = sum(!is.na(js_rows(strict_name)$central)),
         cells_2_of_3 = sum(!is.na(js$central)),
         of_which_2yr_js = sum(!is.na(js$central) & js$years_used == 2),
         of_which_2yr_r = sum(!is.na(r$central) & r$years_used == 2),
         central_max_rel_diff_2yr = signif(max(abs(both$central_js / both$central_r - 1)), 3),
         p_above1_within_3sd_2yr = signif(mean(abs(both$p_above1_js - both$p_above1_r) <= 3 * pmax(mc_sd((both$p_above1_r + both$p_above1_js) / 2), 1 / n_check)), 3))
}
bind_rows(two_of_three('division 2022-24 vs 2012-14, rho 0.45', 'division 2022-24 vs 2012-14, 2 of 3', 0),
          two_of_three('division 2022-24 vs 2012-14, rho 0.45, no London', 'division 2022-24 vs 2012-14, rho 0.45, no London, 2 of 3', 0.45, 'TLI')) %>%
  as.data.frame() %>% print()
cat('cells_3yr and cells_2_of_3: cells with an LQ for 2022-24 (end window), of', nrow(js_rows('division 2024')), '\n')
