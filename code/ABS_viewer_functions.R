# Functions for showing ABS uncertainty without a hard cut-off.
# Used by docs/chunks/uncertainty_from_the_ABS/viewer_options.qmd, the phase 0 bake-off in
# docs/chunks/uncertainty_from_the_ABS/ABS_viewers_plan.md. Meant to carry on into the viewer
# data export (phase 1).
#
# Conventions
# - Changes are on the log scale: d = ln(V_j) - ln(V_i), shown as a % change, exp(d) - 1.
# - A published value is treated as the median of a log-normal sampling distribution with
#   log-scale SD sigma = sqrt(log(1 + CoV^2)), CoV = SE / value. Monte Carlo draws for LQs are
#   mean-centred instead, so sums of draws (the LQ denominators) stay unbiased.
# - rho1 is the correlation between sampling errors in consecutive years. The ABS keeps half its
#   sample from one year to the next and nobody stays a third year (technical report 3.2), so
#   years two or more apart are treated as uncorrelated.
# - pd, the "probability of direction", is pnorm(d / se): the chance the later (or focal) value
#   really is the higher one, reading the sampling distribution with no prior lean.
library(tidyverse)
library(patchwork)


# COLOURS----

# Chart chrome from the dataviz reference palette (light mode), as in abs_firstpass.qmd.
# The diverging pair is blue (rises, higher) and orange (falls, lower) with a neutral grey midpoint:
# the Okabe-Ito blue (#0072B2) and orange (#E69F00) used in the uncertainty_in_regionalGVA triangle
# plots. Blue and orange stay apart under red-green colour blindness, including the pale, faded
# tints the B2 and VSUP scales produce. Both arms share the dataviz blue ramp's lightness steps, so
# a step is equally strong on either side. Blue keeps the Okabe-Ito hue (step 5 is #0070B5); orange
# drifts from the Okabe-Ito hue (78) towards red-orange (45) as it darkens, so the dark steps read
# as burnt orange rather than brown. Built in CIE LCh with farver:
#   L = the blue ramp's lightness; blue C = 11..45, h = 266; orange C = 22..70, h = 80 -> 45.
# Every matched pair passes the dataviz validator's colour-blindness checks (protan dE 15 to 24).
vc <- list(
  surface = '#fcfcfb',
  ink = '#0b0b0b',
  ink_2 = '#52514e',
  muted = '#898781',
  grid = '#e1e0d9',
  base = '#c3c2b7',
  neutral = '#f0efec',  # diverging midpoint: no change
  unsure = '#cfcec8',   # what colours fade to when we can't tell which way it went
  missing = '#ffffff'
)

blue_arm <- c('#D3E1F4', '#A8C4E8', '#78A7DB', '#368BCF', '#0070B5', '#00558F', '#003A66')
orange_arm <- c('#F7DCB7', '#ECB97A', '#DF9340', '#CC6D08', '#B14B00', '#902F00', '#691A00')

ramp_rise <- colorRamp(c(vc$neutral, blue_arm), space = 'Lab')
ramp_fall <- colorRamp(c(vc$neutral, orange_arm), space = 'Lab')

# size in [0, 1] (0 = no change, neutral; 1 = darkest step); sign > 0 rises (blue), < 0 falls (orange)
arm_colour <- function(size, sign) {
  size <- pmin(pmax(replace_na(size, 0), 0), 1)
  rise <- ramp_rise(size)
  fall <- ramp_fall(size)
  rgb_mat <- ifelse(replace_na(sign, 0) >= 0, 1, 0) * rise + ifelse(replace_na(sign, 0) < 0, 1, 0) * fall
  rgb(rgb_mat[, 1], rgb_mat[, 2], rgb_mat[, 3], maxColorValue = 255)
}

# Blend colours towards a target in Lab space. w = weight kept on the original colour (1 = unchanged).
mix_toward <- function(cols, target, w) {
  lab <- farver::decode_colour(cols, to = 'lab')
  tgt <- farver::decode_colour(target, to = 'lab')
  w <- pmin(pmax(w, 0), 1)
  out <- lab * w + matrix(tgt, nrow(lab), 3, byrow = TRUE) * (1 - w)
  farver::encode_colour(out, from = 'lab')
}


# FILL SCALES (each takes vectors and returns hex colours; NA in, NA out)----

# Old growth grid: three colours from the 95% CI overlap rule
fill_old_rule <- function(old_sig, d) {
  out <- case_when(
    is.na(old_sig) | is.na(d) ~ NA_character_,
    !old_sig ~ vc$unsure,
    d > 0 ~ blue_arm[4],
    TRUE ~ orange_arm[4]
  )
  out
}

# Option A: probability of direction only. 0.5 = neutral, towards 1 = blue, towards 0 = orange.
fill_pd <- function(pd) {
  out <- arm_colour(abs(2 * pd - 1), pd - 0.5)
  out[is.na(pd)] <- NA
  out
}

# Option B1: value-suppressing uncertainty palette (Correll, Moritz and Heer 2018). Uncertainty is
# the SE of the change, cut into four levels; the more uncertain, the fewer value bins (8, 4, 2, 1)
# and the closer to grey.
vsup_se_breaks <- c(0.05, 0.10, 0.20)

fill_vsup <- function(d, se, cap = log(1.5), se_breaks = vsup_se_breaks) {
  level <- findInterval(se, se_breaks)            # 0 (most certain) to 3
  n_bins <- 8 / 2^level
  v <- pmin(pmax(d / cap, -1), 1)
  bin <- pmin(floor((v + 1) / 2 * n_bins), n_bins - 1)
  centre <- -1 + (2 * bin + 1) / n_bins
  out <- mix_toward(arm_colour(abs(centre), centre), vc$unsure, 1 - level / 3)
  out[is.na(d) | is.na(se)] <- NA
  out
}

# Option B2: size and confidence in one colour. Hue = direction, depth = size of change (capped),
# fading to grey as confidence in the direction, |2 pd - 1|, falls. power > 1 makes middling
# confidence fade more.
fill_b2 <- function(d, pd, cap = log(1.5), power = 2) {
  out <- mix_toward(arm_colour(abs(d) / cap, d), vc$unsure, abs(2 * pd - 1)^power)
  out[is.na(d) | is.na(pd)] <- NA
  out
}

# Option C: "at least". The smallest change the data support at the given level: the bottom of the
# range for rises, the top for falls, zero if the range crosses zero.
at_least <- function(d, se, level = 0.90) {
  z <- qnorm(1 - (1 - level) / 2)
  ifelse(d > 0, pmax(d - z * se, 0), pmin(d + z * se, 0))
}

fill_at_least <- function(d, se, cap = log(1.5), level = 0.90) {
  lb <- at_least(d, se, level)
  out <- arm_colour(abs(lb) / cap, lb)
  out[is.na(d) | is.na(se)] <- NA
  out
}


# LABELS----

pct_lab <- function(d, digits = 0) {
  x <- 100 * (exp(d) - 1)
  paste0(ifelse(x > 0, '+', ''), formatC(x, format = 'f', digits = digits), '%')
}

region_short <- c(
  TLC = 'North East', TLD = 'North West', TLE = 'Yorkshire & Humber', TLF = 'East Midlands',
  TLG = 'West Midlands', TLH = 'East of England', TLI = 'London', TLJ = 'South East',
  TLK = 'South West', TLL = 'Wales', TLM = 'Scotland', TLN = 'Northern Ireland'
)

short_sector <- function(x, width = 38) {
  x %>%
    str_replace('^Manufacture of ', 'Mfr ') %>%
    str_replace(', except .*$', '') %>%
    str_replace(' and related activities$', '') %>%
    str_replace(' service activities$', ' services') %>%
    str_replace(' activities$', '') %>%
    str_replace(' and ', ' & ') %>%
    str_trunc(width)
}


# SERIES AND YEAR PAIRS----

# Add log value and log-scale SD to a series with columns year, value, SE.
# Values that are missing, zero or negative, or have no SE, get NA (they can't be compared).
add_log_scale <- function(series) {
  series %>%
    mutate(
      ok = !is.na(value) & value > 0 & !is.na(SE) & SE > 0,
      lv = log(ifelse(ok, value, NA_real_)),
      sigma = ifelse(ok, sqrt(log1p((SE / value)^2)), NA_real_)
    )
}

# Every pair of years i < j for one series. Needs columns year, lv, sigma; value and SE are used
# for the old overlap rule if present. Missing years are kept so their pairs show as gaps.
year_pairs <- function(series, years = 2012:2024, rho1 = 0) {
  s <- tibble(year = years) %>% left_join(series, by = 'year')
  if (!'value' %in% names(s)) s$value <- NA_real_
  if (!'SE' %in% names(s)) s$SE <- NA_real_
  expand_grid(i = seq_along(years), j = seq_along(years)) %>%
    filter(i < j) %>%
    mutate(
      year1 = years[i], year2 = years[j], gap = year2 - year1,
      d = s$lv[j] - s$lv[i],
      rho = ifelse(gap == 1, rho1, 0),
      se = sqrt(s$sigma[i]^2 + s$sigma[j]^2 - 2 * rho * s$sigma[i] * s$sigma[j]),
      pd = pnorm(d / se),
      old_sig = abs(s$value[j] - s$value[i]) > 1.96 * (s$SE[i] + s$SE[j])
    ) %>%
    select(-i, -j)
}

# Add every option's fill colour to a pairs table
add_fills <- function(pairs, cap = log(1.5)) {
  pairs %>%
    mutate(
      fill_old = fill_old_rule(old_sig, d),
      fill_A = fill_pd(pd),
      fill_B1 = fill_vsup(d, se, cap),
      fill_B2 = fill_b2(d, pd, cap),
      fill_C = fill_at_least(d, se, cap)
    )
}

# MA(1) weights: e_t = a z_t + b z_(t-1) has unit variance and lag-1 correlation rho1 (max 0.5)
ma1_weights <- function(rho1) {
  stopifnot(abs(rho1) <= 0.5)
  if (rho1 == 0) return(c(a = 1, b = 0))
  a2 <- (1 + sqrt(1 - 4 * rho1^2)) / 2
  c(a = sqrt(a2), b = rho1 / sqrt(a2))
}

# Draws of a whole series consistent with its SEs (median-centred on the published values)
series_draws <- function(series, n_draws = 40, rho1 = 0, seed = 1) {
  set.seed(seed)
  w <- ma1_weights(rho1)
  n <- nrow(series)
  z <- matrix(rnorm((n + 1) * n_draws), n + 1)
  e <- w['a'] * z[-1, , drop = FALSE] + w['b'] * z[-(n + 1), , drop = FALSE]
  vals <- exp(series$lv + series$sigma * e)
  as_tibble(vals, .name_repair = ~ paste0('draw_', seq_len(n_draws))) %>%
    mutate(year = series$year) %>%
    pivot_longer(-year, names_to = 'draw', values_to = 'value')
}


# PLOTS: SERIES OVER A HANGING TRIANGLE----

theme_viewer <- function(base_size = 10) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.background = element_rect(fill = vc$surface, colour = NA),
      panel.grid.major = element_line(colour = vc$grid, linewidth = 0.3),
      panel.grid.minor = element_blank(),
      axis.text = element_text(colour = vc$ink_2),
      axis.title = element_text(colour = vc$ink_2),
      plot.title = element_text(colour = vc$ink, face = 'bold', size = base_size + 1),
      plot.subtitle = element_text(colour = vc$ink_2, size = base_size - 0.5),
      plot.caption = element_text(colour = vc$muted, size = base_size - 2, hjust = 0),
      strip.text = element_text(colour = vc$ink, face = 'bold', hjust = 0),
      legend.position = 'top',
      legend.justification = 'left'
    )
}

year_axis <- function(years, short = FALSE) {
  scale_x_continuous(
    limits = c(min(years) - 0.5, max(years) + 0.5), breaks = years, expand = c(0, 0),
    labels = if (short) paste0("'", substr(years, 3, 4)) else years
  )
}

# The series: line and points, with nested 50/80/95% bands (or one 95% band, as the old pages had).
# Needs year, value, sigma (NA where hidden). Bands are value x exp(+-z sigma).
plot_series <- function(series, years = 2012:2024, bands = c(0.5, 0.8, 0.95), title = NULL,
                        subtitle = NULL, ylab = '£m', provisional = 2024, short_years = FALSE,
                        y_labels = scales::label_comma(), ref_line = NULL, base_size = 10) {
  s <- tibble(year = years) %>% left_join(series, by = 'year')
  band_fills <- c('0.5' = blue_arm[3], '0.8' = blue_arm[2], '0.95' = blue_arm[1])
  if (length(bands) == 1) band_fills <- c('0.95' = blue_arm[2])
  # Widest band first, so narrower ones are drawn on top of it
  band_order <- as.character(sort(bands, decreasing = TRUE))
  band_data <- map_dfr(sort(bands, decreasing = TRUE), function(b) {
    z <- qnorm(1 - (1 - b) / 2)
    s %>% transmute(year, band = as.character(b), lo = value * exp(-z * sigma), hi = value * exp(z * sigma))
  }) %>%
    mutate(band = factor(band, levels = band_order))
  p <- ggplot() +
    geom_ribbon(data = band_data, aes(year, ymin = lo, ymax = hi, fill = band, group = band)) +
    scale_fill_manual(values = band_fills, guide = 'none')
  if (!is.null(ref_line)) p <- p + geom_hline(yintercept = ref_line, colour = vc$ink_2, linewidth = 0.4, linetype = 'dashed')
  p <- p +
    geom_line(data = s, aes(year, value), colour = blue_arm[6], linewidth = 0.6) +
    geom_point(data = s %>% filter(year != provisional), aes(year, value), colour = blue_arm[6], size = 1.6) +
    geom_point(data = s %>% filter(year == provisional), aes(year, value), colour = blue_arm[6],
               fill = vc$surface, shape = 21, size = 1.6, stroke = 0.8) +
    year_axis(years, short_years) +
    scale_y_continuous(labels = y_labels) +
    labs(title = title, subtitle = subtitle, x = NULL, y = ylab) +
    theme_viewer(base_size) +
    theme(panel.grid.major.x = element_blank())
  hidden <- s %>% filter(is.na(value))
  if (nrow(hidden) > 0) {
    p <- p + geom_text(data = hidden, aes(year, -Inf, label = 'hidden'), vjust = -0.5,
                       size = base_size * 0.22, colour = vc$muted)
  }
  p
}

# Diamond polygons for the hanging triangle. Pair (i, j) sits under the midpoint of its two years,
# in row j - i; rows are half a year apart so the diamonds tile.
triangle_polygons <- function(pairs, fill_col) {
  pairs %>%
    mutate(id = row_number(), cx = (year1 + year2) / 2, cy = -gap / 2, fill = .data[[fill_col]]) %>%
    select(id, year1, year2, gap, cx, cy, fill) %>%
    crossing(vertex = 1:4) %>%
    mutate(
      px = cx + c(-0.5, 0, 0.5, 0)[vertex],
      py = cy + c(0, 0.5, 0, -0.5)[vertex]
    )
}

plot_triangle <- function(pairs, fill_col, years = 2012:2024, label_rows = c(1, 4, 8, 12),
                          title = NULL, base_size = 10, outline = NULL) {
  polys <- triangle_polygons(pairs, fill_col)
  missing_centres <- polys %>% filter(is.na(fill)) %>% distinct(id, cx, cy)
  n_rows <- length(years) - 1
  row_labels <- tibble(gap = label_rows[label_rows <= n_rows]) %>%
    mutate(x = min(years) + gap / 2 - 0.55, y = -gap / 2,
           label = ifelse(gap == 1, '1 year apart', paste(gap, 'years')))
  p <- ggplot(polys, aes(px, py, group = id)) +
    geom_polygon(aes(fill = fill), colour = vc$surface, linewidth = 0.35) +
    scale_fill_identity(na.value = vc$missing) +
    geom_text(data = missing_centres, aes(cx, cy, label = '×'), inherit.aes = FALSE,
              colour = vc$muted, size = base_size * 0.25) +
    geom_text(data = row_labels, aes(x, y, label = label), inherit.aes = FALSE, hjust = 1,
              colour = vc$muted, size = base_size * 0.26) +
    coord_cartesian(xlim = c(min(years) - 0.5, max(years) + 0.5), ylim = c(-n_rows / 2 - 0.5, 0),
                    expand = FALSE, clip = 'off') +
    labs(title = title, x = NULL, y = NULL) +
    theme_viewer(base_size) +
    theme(axis.text = element_blank(), panel.grid.major = element_blank())
  if (!is.null(outline)) {
    p <- p + geom_polygon(data = polys %>% filter(id %in% outline), fill = NA, colour = vc$ink, linewidth = 0.5)
  }
  p
}

# Stack a series over one or more triangles, sized so the diamonds come out roughly square.
# width_in is the figure width; the triangle panel is about half as tall as it is wide, plus a
# little for its title. Figure height = series_in + n triangles x triangle_height(width_in).
triangle_height <- function(width_in, axis_in = 0.9, title_in = 0.3) (width_in - axis_in) / 2 + title_in

stack_series_triangles <- function(series_plot, triangle_plots, width_in = 7.5, series_in = 2.3) {
  tri_in <- triangle_height(width_in)
  wrap_plots(c(list(series_plot), triangle_plots), ncol = 1,
             heights = c(series_in, rep(tri_in, length(triangle_plots))))
}


# LEGENDS FOR THE COLOUR OPTIONS----

legend_old <- function(base_size = 9) {
  tibble(x = 1:3, label = c('Lower (CIs apart)', 'CIs overlap', 'Higher (CIs apart)'),
         fill = c(orange_arm[4], vc$unsure, blue_arm[4])) %>%
    ggplot(aes(x, 1, fill = fill)) +
    geom_tile(colour = vc$surface, linewidth = 1, width = 0.95) +
    geom_text(aes(y = 0.35, label = label), size = base_size * 0.28, colour = vc$ink_2) +
    scale_fill_identity() +
    coord_cartesian(ylim = c(0.2, 1.5)) +
    labs(title = 'Old rule: 95% CIs overlap or not') +
    theme_void(base_size) + theme(plot.title = element_text(face = 'bold', size = base_size + 1))
}

legend_pd <- function(base_size = 9) {
  tibble(pd = seq(0.0025, 0.9975, by = 0.005)) %>%
    mutate(fill = fill_pd(pd)) %>%
    ggplot(aes(pd, 1, fill = fill)) +
    geom_tile(width = 0.005) +
    scale_fill_identity() +
    scale_x_continuous(breaks = c(0.025, 0.1, 0.25, 0.5, 0.75, 0.9, 0.975),
                       labels = c('2.5%', '10%', '25%', '50%', '75%', '90%', '97.5%')) +
    labs(title = 'A. Probability the later year is higher', x = NULL, y = NULL) +
    theme_minimal(base_size) +
    theme(axis.text.y = element_blank(), panel.grid = element_blank(),
          plot.title = element_text(face = 'bold', size = base_size + 1))
}

legend_b2 <- function(cap = log(1.5), power = 2, base_size = 9) {
  expand_grid(d = seq(-cap, cap, length.out = 40), conf = seq(0, 1, length.out = 21)) %>%
    mutate(pd = (1 + sign(d) * conf) / 2, fill = fill_b2(d, pd, cap, power)) %>%
    ggplot(aes(d, conf, fill = fill)) +
    geom_tile() +
    scale_fill_identity() +
    scale_x_continuous(breaks = log(c(1 / 1.5, 0.8, 1, 1.25, 1.5)), labels = function(x) pct_lab(x)) +
    scale_y_continuous(breaks = c(0, 0.5, 0.8, 0.95), labels = c('coin flip', '75%', '90%', '97.5%')) +
    labs(title = 'B2. Size of change × how sure of its direction',
         x = 'Change (capped)', y = 'Sure of direction') +
    theme_minimal(base_size) +
    theme(panel.grid = element_blank(), plot.title = element_text(face = 'bold', size = base_size + 1))
}

legend_vsup <- function(cap = log(1.5), se_breaks = vsup_se_breaks, base_size = 9) {
  map_dfr(0:3, function(level) {
    n_bins <- 8 / 2^level
    tibble(level, bin = seq_len(n_bins) - 1) %>%
      mutate(xmin = -1 + 2 * bin / n_bins, xmax = -1 + 2 * (bin + 1) / n_bins,
             centre = (xmin + xmax) / 2)
  }) %>%
    mutate(fill = mix_toward(arm_colour(abs(centre), centre), vc$unsure, 1 - level / 3),
           ymin = level, ymax = level + 1) %>%
    ggplot() +
    geom_rect(aes(xmin = xmin * cap, xmax = xmax * cap, ymin = ymin, ymax = ymax, fill = fill),
              colour = vc$surface, linewidth = 0.6) +
    scale_fill_identity() +
    scale_x_continuous(breaks = log(c(1 / 1.5, 0.8, 1, 1.25, 1.5)), labels = function(x) pct_lab(x)) +
    scale_y_reverse(breaks = 0:3 + 0.5,
                    labels = c(paste0('SE < ', se_breaks[1]), paste0(se_breaks[1], '–', se_breaks[2]),
                               paste0(se_breaks[2], '–', se_breaks[3]), paste0('> ', se_breaks[3]))) +
    labs(title = 'B1. VSUP: fewer colours as the SE of the change grows',
         x = 'Change (capped)', y = 'SE of change (log)') +
    theme_minimal(base_size) +
    theme(panel.grid = element_blank(), plot.title = element_text(face = 'bold', size = base_size + 1))
}

legend_at_least <- function(cap = log(1.5), base_size = 9) {
  tibble(lb = seq(-cap, cap, length.out = 201)) %>%
    mutate(fill = arm_colour(abs(lb) / cap, lb)) %>%
    ggplot(aes(lb, 1, fill = fill)) +
    geom_tile() +
    scale_fill_identity() +
    scale_x_continuous(breaks = log(c(1 / 1.5, 0.8, 1, 1.25, 1.5)), labels = function(x) pct_lab(x)) +
    labs(title = 'C. Smallest change the data support (90% range)', x = NULL, y = NULL) +
    theme_minimal(base_size) +
    theme(axis.text.y = element_blank(), panel.grid = element_blank(),
          plot.title = element_text(face = 'bold', size = base_size + 1))
}


# OPTION D: CHANGES FROM A CHOSEN YEAR----

# Every other year's change from base_year, from a pairs table (flipping pairs where base is later)
changes_from <- function(pairs, base_year) {
  bind_rows(
    pairs %>% filter(year1 == base_year) %>% transmute(year = year2, d, se, pd),
    pairs %>% filter(year2 == base_year) %>% transmute(year = year1, d = -d, se, pd = 1 - pd)
  )
}

plot_changes_from <- function(pairs, base_year, years = 2012:2024, title = NULL, base_size = 10) {
  ch <- changes_from(pairs, base_year) %>% filter(!is.na(d))
  span <- range(c(ch$d - 2.5 * ch$se, ch$d + 2.5 * ch$se, 0))
  breaks <- log(1 + c(-0.9, -0.75, -0.5, -0.25, -0.1, 0, 0.1, 0.25, 0.5, 1, 2))
  breaks <- breaks[breaks >= span[1] & breaks <= span[2]]
  ggplot(ch, aes(x = year)) +
    geom_hline(yintercept = 0, colour = vc$ink_2, linewidth = 0.4) +
    ggdist::stat_gradientinterval(aes(ydist = distributional::dist_normal(d, se)),
                                  fill = blue_arm[3], colour = blue_arm[6], point_size = 1.4,
                                  .width = c(0.8, 0.95), scale = 0.6) +
    annotate('point', x = base_year, y = 0, shape = 21, size = 2.2, fill = vc$surface, colour = vc$ink) +
    annotate('text', x = base_year, y = 0, label = 'base', vjust = -1.2, size = base_size * 0.28, colour = vc$ink) +
    year_axis(years) +
    scale_y_continuous(breaks = breaks, labels = function(x) pct_lab(x)) +
    labs(title = title, x = NULL, y = paste('Change from', base_year)) +
    theme_viewer(base_size) +
    theme(panel.grid.major.x = element_blank())
}


# OPTION E: SMOOTHED TREND THAT KNOWS THE SEs----

# gam on ln(value) with weights 1 / sigma^2 and the scale fixed at 1, so the published SEs are the
# noise and only wiggle beyond them shows up in the trend. Returns the trend on a fine grid, with
# the probability the trend is rising at each point (from 2,000 draws of the coefficients).
smooth_trend <- function(series, k = 6, n_sims = 2000, step = 0.1, seed = 1) {
  dat <- series %>% filter(!is.na(lv), !is.na(sigma))
  fit <- mgcv::gam(lv ~ s(year, k = min(k, nrow(dat) - 1)), data = dat,
                   weights = 1 / sigma^2, scale = 1, method = 'REML')
  grid <- tibble(year = seq(min(dat$year), max(dat$year), by = step))
  X <- predict(fit, grid, type = 'lpmatrix')
  set.seed(seed)
  B <- MASS::mvrnorm(n_sims, coef(fit), vcov(fit))
  fits <- X %*% t(B)
  slopes <- (fits[-1, , drop = FALSE] - fits[-nrow(fits), , drop = FALSE]) / step
  grid %>%
    mutate(
      trend = as.numeric(X %*% coef(fit)),
      lo80 = apply(fits, 1, quantile, 0.1), hi80 = apply(fits, 1, quantile, 0.9),
      p_rising = c(rowMeans(slopes > 0), NA)
    ) %>%
    mutate(p_rising = ifelse(is.na(p_rising), lag(p_rising), p_rising),
           edf = sum(fit$edf))
}


# LOCATION QUOTIENTS: JOINT MONTE CARLO DRAWS----

# legacy: data/abs_itl1_aGVA_legacyshape.csv (two-digit + remainder rows, 12 regions, 2012-2024).
# Draws every cell in every year, log-normal and mean-centred, with errors linked across consecutive
# years by rho1 (MA(1)). Cells with no SE, or a value that isn't positive, are held fixed.
# Returns a list by year: meta (one row per cell) and lq (cells x draws), plus central LQs.
lq_draws <- function(legacy, n_draws = 1000, rho1 = 0, seed = 1) {
  legacy <- legacy %>% filter(!is.na(value))
  cells <- legacy %>% distinct(ITL_code, SIC07_code) %>% mutate(cell = row_number())
  years <- sort(unique(legacy$year))
  w <- ma1_weights(rho1)
  set.seed(seed)
  z_prev <- matrix(rnorm(nrow(cells) * n_draws), nrow(cells))

  lq_from <- function(M, region, sector) {
    reg_tot <- rowsum(M, region)
    sec_tot <- rowsum(M, sector)
    tot <- colSums(M)
    (M / reg_tot[match(region, rownames(reg_tot)), , drop = FALSE]) /
      (sec_tot[match(sector, rownames(sec_tot)), , drop = FALSE] /
         matrix(tot, nrow(M), ncol(M), byrow = TRUE))
  }

  out <- list()
  for (t in years) {
    z_cur <- matrix(rnorm(nrow(cells) * n_draws), nrow(cells))
    e <- w['a'] * z_cur + w['b'] * z_prev
    z_prev <- z_cur
    yr <- legacy %>% filter(year == t) %>% left_join(cells, by = c('ITL_code', 'SIC07_code'))
    ok <- !is.na(yr$SE) & yr$SE > 0 & yr$value > 0
    sigma <- ifelse(ok, sqrt(log1p((yr$SE / yr$value)^2)), 0)
    M <- yr$value * exp(sigma * e[yr$cell, , drop = FALSE] - sigma^2 / 2)
    out[[as.character(t)]] <- list(
      meta = yr %>% mutate(LQ = as.numeric(lq_from(matrix(yr$value), yr$ITL_code, yr$SIC07_code))),
      lq = lq_from(M, yr$ITL_code, yr$SIC07_code)
    )
  }
  out
}

# LQ draws for one sector in one year: regions x draws, with central LQs
lq_sector_year <- function(draws, sector, year) {
  d <- draws[[as.character(year)]]
  rows <- which(d$meta$SIC07_code == sector & d$meta$value > 0)
  list(meta = d$meta[rows, ], lq = d$lq[rows, , drop = FALSE])
}

# One region x sector over all years: years x draws (NA where the cell is missing)
lq_cell_years <- function(draws, region, sector) {
  years <- names(draws)
  mats <- map(years, function(y) {
    d <- draws[[y]]
    row <- which(d$meta$ITL_code == region & d$meta$SIC07_code == sector & d$meta$value > 0)
    if (length(row) == 0) return(list(central = NA_real_, lq = rep(NA_real_, ncol(d$lq))))
    list(central = d$meta$LQ[row], lq = d$lq[row, ])
  })
  list(years = as.integer(years), central = map_dbl(mats, 'central'), lq = do.call(rbind, map(mats, 'lq')))
}

# Year pairs for an LQ series, from joint draws: central change, SE and P(later LQ higher)
lq_year_pairs <- function(cell_years) {
  yrs <- cell_years$years
  expand_grid(i = seq_along(yrs), j = seq_along(yrs)) %>%
    filter(i < j) %>%
    mutate(
      year1 = yrs[i], year2 = yrs[j], gap = year2 - year1,
      d = log(cell_years$central[j] / cell_years$central[i]),
      se = map2_dbl(i, j, ~ sd(log(cell_years$lq[.y, ] / cell_years$lq[.x, ]))),
      pd = map2_dbl(i, j, ~ mean(cell_years$lq[.y, ] > cell_years$lq[.x, ])),
      old_sig = NA
    ) %>%
    select(-i, -j)
}


# LQ VIEWER: INPUTS AND REFERENCE DRAWS----

# The LQ viewer (docs/chunks/uncertainty_from_the_ABS/viewers/lq/) draws its Monte Carlo samples in
# the browser, from the inputs built here, because its year sliders and 3-year averages make too many
# combinations to precompute. lq_window_summary() below is the same calculation in R, used by
# code/ABS_viewer_lq_check.R to check the browser's numbers.
#
# Denominators. lq_draws() above sums the visible cells, so where a region's cell is hidden the UK
# sector total comes out too small. Here the totals match the published ones:
# - each region-year gets an 'other' unit: published region total minus its visible cells at this
#   level (suppressed cells, [low] and [x] cells, and at division level the section remainders);
# - each sector-year gets a 'hidden' unit: published UK value minus the visible regions.
# Their SEs come from variances, sqrt(parent SE^2 - sum of visible SE^2), the same rule as the
# suppressed remainders in ABS_direct_functions.R. Where that isn't positive, the median CoV of the
# visible cells in that region-year (or sector-year) stands in. When nothing is hidden, the unit is
# just rounding and is held fixed. A hidden cell sits inside both its region's 'other' and its
# sector's 'hidden' unit; the two are drawn independently, which slightly overstates the noise in
# the denominators.

sector_short <- c(
  A = 'Agriculture, forestry & fishing', B = 'Mining & quarrying', C = 'Manufacturing',
  D = 'Electricity & gas', E = 'Water & waste', F = 'Construction', G = 'Wholesale & retail',
  H = 'Transport & storage', I = 'Accommodation & food', J = 'Information & communication',
  L = 'Real estate', M = 'Professional & scientific', N = 'Admin & support services',
  P = 'Education', Q = 'Health & social work', R = 'Arts & recreation', S = 'Other services',
  '01' = 'Crop & animal production', '02' = 'Forestry & logging', '03' = 'Fishing & aquaculture',
  '05' = 'Coal & lignite mining', '06' = 'Oil & gas extraction', '07' = 'Metal ore mining',
  '08' = 'Other mining & quarrying', '09' = 'Mining support services', '10' = 'Food products',
  '11' = 'Beverages', '12' = 'Tobacco products', '13' = 'Textiles', '14' = 'Clothing',
  '15' = 'Leather products', '16' = 'Wood products', '17' = 'Paper products',
  '18' = 'Printing & recorded media', '19' = 'Coke & refined petroleum', '20' = 'Chemicals',
  '21' = 'Pharmaceuticals', '22' = 'Rubber & plastic products', '23' = 'Non-metallic mineral products',
  '24' = 'Basic metals', '25' = 'Fabricated metal products', '26' = 'Computer & electronic products',
  '27' = 'Electrical equipment', '28' = 'Machinery & equipment n.e.c.', '29' = 'Motor vehicles & trailers',
  '30' = 'Other transport equipment', '31' = 'Furniture', '32' = 'Other manufacturing',
  '33' = 'Machinery repair & installation', '35' = 'Electricity & gas supply', '36' = 'Water supply',
  '37' = 'Sewerage', '38' = 'Waste collection & treatment', '39' = 'Remediation & waste services',
  '41' = 'Construction of buildings', '42' = 'Civil engineering', '43' = 'Specialised construction',
  '45' = 'Motor trades', '46' = 'Wholesale trade', '47' = 'Retail trade', '49' = 'Land transport',
  '50' = 'Water transport', '51' = 'Air transport', '52' = 'Warehousing & transport support',
  '53' = 'Postal & courier', '55' = 'Accommodation', '56' = 'Food & beverage services',
  '58' = 'Publishing', '59' = 'Film, TV & music production', '60' = 'Programming & broadcasting',
  '61' = 'Telecommunications', '62' = 'Computer programming & consultancy', '63' = 'Information services',
  '68' = 'Real estate', '69' = 'Legal & accounting', '70' = 'Head offices & management consultancy',
  '71' = 'Architecture & engineering', '72' = 'Scientific R&D', '73' = 'Advertising & market research',
  '74' = 'Other professional & technical', '75' = 'Veterinary', '77' = 'Rental & leasing',
  '78' = 'Employment activities', '79' = 'Travel agencies & tour operators', '80' = 'Security & investigation',
  '81' = 'Building services & landscaping', '82' = 'Office & business support', '85' = 'Education',
  '86' = 'Human health', '87' = 'Residential care', '88' = 'Social work', '90' = 'Creative arts & entertainment',
  '91' = 'Libraries, museums & culture', '92' = 'Gambling & betting', '93' = 'Sports & recreation',
  '94' = 'Membership organisations', '95' = 'Repair of computers & household goods',
  '96' = 'Other personal services'
)

# Cell flags, as stored in the viewer data: 0 published with an SE; 1 suppressed [c]; 2 [low];
# 3 [x] or missing; 4 zero or negative; 5 published but no SE
lq_flag_codes <- c(ok = 0, c = 1, low = 2, x = 3, neg = 4, nose = 5)

# SE for an 'other' or 'hidden' unit: from the variance difference, else median CoV x value.
# The difference is a small residual of two big numbers, so on a small unit it can imply a CoV of
# 5 or 25; capping the CoV at max_cov stops those few units throwing out extreme draws.
# Negative units (suppressed cells that net to a loss) are held fixed when drawing.
unit_se <- function(var_diff, value, med_cov, max_cov = 1) {
  se <- ifelse(!is.na(var_diff) & var_diff > 0, sqrt(pmax(var_diff, 0)), abs(value) * med_cov)
  pmin(se, abs(value) * max_cov)
}

unit_se_source <- function(n_hidden, var_diff, value, med_cov, max_cov = 1) {
  case_when(
    n_hidden == 0 ~ 'fixed: nothing hidden',
    is.na(value) ~ 'fixed: UK value missing',
    value <= 0 ~ 'fixed: not positive',
    !is.na(var_diff) & var_diff > 0 & sqrt(pmax(var_diff, 0)) > abs(value) * max_cov ~ 'variance, capped',
    !is.na(var_diff) & var_diff > 0 ~ 'variance',
    abs(value) * med_cov > abs(value) * max_cov ~ 'median CoV, capped',
    TRUE ~ 'median CoV'
  )
}

# Inputs for one SIC level ('section' or 'division'): cells (12 regions x sectors x years), with
# 'other' units by region-year and 'hidden' units by sector-year. Units with value <= 0 or SE NA are
# held fixed when drawing.
lq_inputs <- function(abs_long, lvl, var = 'aGVA', years = 2012:2024) {
  regions <- names(region_short)
  d <- abs_long %>% filter(variable == var, year %in% years)

  sectors <- d %>%
    filter(level == lvl) %>%
    distinct(SIC_code, SIC_description, section, partial_coverage) %>%
    mutate(section = if (lvl == 'section') SIC_code else section,
           short = unname(sector_short[SIC_code])) %>%
    arrange(SIC_code)
  stopifnot(!anyNA(sectors$short), !anyNA(sectors$section), !anyDuplicated(sectors$SIC_code))

  cells <- d %>%
    filter(level == lvl, ITL_code %in% regions) %>%
    select(ITL_code, SIC_code, year, value, SE, value_flag) %>%
    complete(ITL_code = regions, SIC_code = sectors$SIC_code, year = years) %>%
    mutate(
      visible = !is.na(value),
      flag = case_when(
        value_flag %in% '[c]' ~ 'c',
        value_flag %in% '[low]' ~ 'low',
        !visible ~ 'x',
        value <= 0 ~ 'neg',
        is.na(SE) | SE <= 0 ~ 'nose',
        TRUE ~ 'ok'
      ),
      var_known = ifelse(visible & !is.na(SE), SE^2, 0),
      cov = ifelse(flag == 'ok', SE / value, NA_real_)
    )

  totals <- d %>%
    filter(level == 'total', ITL_code %in% regions) %>%
    select(ITL_code, year, tot = value, tot_se = SE)
  other <- cells %>%
    group_by(ITL_code, year) %>%
    summarise(vis = sum(value[visible]), vis_var = sum(var_known), n_hidden = sum(!visible),
              med_cov = median(cov, na.rm = TRUE), .groups = 'drop') %>%
    left_join(totals, by = c('ITL_code', 'year')) %>%
    mutate(value = tot - vis,
           se = ifelse(n_hidden == 0 | value <= 0, NA_real_, unit_se(tot_se^2 - vis_var, value, med_cov)),
           se_from = unit_se_source(n_hidden, tot_se^2 - vis_var, value, med_cov))

  uk <- d %>%
    filter(level == lvl, ITL_code == 'UK') %>%
    select(SIC_code, year, uk = value, uk_se = SE)
  hidden <- cells %>%
    group_by(SIC_code, year) %>%
    summarise(vis = sum(value[visible]), vis_var = sum(var_known), n_hidden = sum(!visible),
              med_cov = median(cov, na.rm = TRUE), .groups = 'drop') %>%
    left_join(uk, by = c('SIC_code', 'year')) %>%
    mutate(se_from = unit_se_source(n_hidden, uk_se^2 - vis_var, uk - vis, med_cov),
           value = ifelse(n_hidden == 0 | is.na(uk), 0, uk - vis),
           se = ifelse(n_hidden == 0 | is.na(uk) | value <= 0, NA_real_, unit_se(uk_se^2 - vis_var, value, med_cov)))

  list(
    level = lvl, years = years, regions = regions,
    sectors = sectors,
    cells = cells %>% arrange(year, match(ITL_code, regions), match(SIC_code, sectors$SIC_code)),
    other = other %>% arrange(year, match(ITL_code, regions)),
    hidden = hidden %>% arrange(year, match(SIC_code, sectors$SIC_code))
  )
}

# Reference version of the browser's calculation. Joint draws for every unit in every year of a
# window (one year, or a 3-year average ending at end_year), log-normal and mean-centred, with
# errors linked across consecutive years by rho1. Returns, for every cell, the central LQ (from the
# published values), how many years it used, and the LQ draws (cells x draws; NA where there's no
# LQ).
#
# A window's LQ uses sums over its years: the LQ of the average values. A cell can use a year if
# it's visible that year and its sector's total is known. min_years (default: all of them) is how
# many years a cell needs. With fewer than all, a cell that can't use a year sums the years it can,
# in all four parts of the ratio, so it's the LQ of those years' combined values.
#
# exclude (an ITL code, optional) leaves that region out, so LQs compare with the rest of the UK.
# The all-industry total is the other regions' totals. A sector's total is the UK total minus the
# left-out region's cell, so hidden cells elsewhere stay in it. Where the left-out region is hidden
# too: if no other region is hidden, the sector's hidden remainder is the left-out region's cell,
# so it comes out; if another region is hidden as well, the rest-of-UK total isn't known that year.
# The left-out region's own cells are NA.
lq_window_draws <- function(inp, years, n_draws = 2000, rho1 = 0, seed = 1, exclude = NULL,
                            min_years = length(years)) {
  nR <- length(inp$regions)
  nS <- nrow(inp$sectors)
  nC <- nR * nS
  ex <- if (is.null(exclude)) 0L else match(exclude, inp$regions)
  stopifnot(!is.na(ex))
  kept <- setdiff(seq_len(nR), ex)
  region_of <- rep(seq_len(nR), each = nS)
  sector_of <- rep(seq_len(nS), times = nR)
  in_S <- region_of != ex
  w <- ma1_weights(rho1)
  # One set of normals per year, for every unit: cells, then 'other', then 'hidden'. Each year has
  # its own seed, so two windows that share a year share its draws.
  n_units <- nC + nR + nS
  all_years <- sort(unique(c(years, if (rho1 != 0) years - 1)))
  z <- map(set_names(all_years), function(t) {
    set.seed(seed + t)
    matrix(rnorm(n_units * n_draws), n_units)
  })
  draw_units <- function(v, se, e) {
    ok <- !is.na(v) & v > 0 & !is.na(se) & se > 0
    sigma <- ifelse(ok, sqrt(log1p((se / v)^2)), 0)
    replace_na(v, 0) * exp(sigma * e - sigma^2 / 2)
  }

  # Each year's draws and totals
  per_year <- map(years, function(t) {
    e <- w['a'] * z[[as.character(t)]]
    if (rho1 != 0) e <- e + w['b'] * z[[as.character(t - 1)]]
    cl <- inp$cells %>% filter(year == t)
    ot <- inp$other %>% filter(year == t)
    hd <- inp$hidden %>% filter(year == t)
    xc <- draw_units(ifelse(cl$visible, cl$value, 0), cl$SE, e[seq_len(nC), , drop = FALSE])
    xo <- draw_units(ot$value, ot$se, e[nC + seq_len(nR), , drop = FALSE])
    xh <- draw_units(hd$value, hd$se, e[nC + nR + seq_len(nS), , drop = FALSE])
    # With a region left out: its cells leave the sector totals, and so does a sector's hidden
    # remainder when the left-out region's cell is part of it
    keep_hidden <- rep(TRUE, nS)
    no_base <- rep(FALSE, nS)
    if (ex > 0) {
      hidden_mat <- matrix(!cl$visible, nR, nS, byrow = TRUE)
      ex_hidden <- hidden_mat[ex, ]
      others_hidden <- colSums(hidden_mat[-ex, , drop = FALSE]) > 0
      keep_hidden <- !ex_hidden
      no_base <- ex_hidden & !is.na(hd$uk) & others_hidden
    }
    v0 <- ifelse(cl$visible, cl$value, 0)
    list(X = xc,
         T_r = rowsum(xc, region_of, reorder = TRUE) + xo,
         S_s = rowsum(xc[in_S, , drop = FALSE], sector_of[in_S], reorder = TRUE) + xh * keep_hidden,
         x0 = v0,
         T0 = as.numeric(rowsum(v0, region_of, reorder = TRUE)) + ot$value,
         S0 = as.numeric(rowsum(v0[in_S], sector_of[in_S], reorder = TRUE)) + hd$value * keep_hidden,
         usable = cl$visible & !no_base[sector_of])
  })

  # Which years each cell can use; cells with the same set of years are worked out together
  usable <- matrix(map(per_year, 'usable') %>% unlist(), nC)
  n_used <- rowSums(usable)
  pattern <- apply(usable, 1, function(u) paste(as.integer(u), collapse = ''))
  lq <- matrix(NA_real_, nC, n_draws)
  central <- rep(NA_real_, nC)
  add_up <- function(parts, what) Reduce(`+`, map(parts, what))
  for (pat in unique(pattern[n_used >= min_years & in_S])) {
    yrs <- per_year[strsplit(pat, '')[[1]] == '1']
    cells <- which(pattern == pat & n_used >= min_years & in_S)
    X <- add_up(yrs, 'X')[cells, , drop = FALSE]
    T_r <- add_up(yrs, 'T_r'); S_s <- add_up(yrs, 'S_s')
    x0 <- add_up(yrs, 'x0')[cells]; T0 <- add_up(yrs, 'T0'); S0 <- add_up(yrs, 'S0')
    G <- colSums(T_r[kept, , drop = FALSE])
    G0 <- sum(T0[kept])
    r_i <- region_of[cells]; s_i <- sector_of[cells]
    lq_i <- (X / T_r[r_i, , drop = FALSE]) / (S_s[s_i, , drop = FALSE] / matrix(G, length(cells), n_draws, byrow = TRUE))
    central_i <- (x0 / T0[r_i]) / (S0[s_i] / G0)
    # Unstable: the sector total isn't clearly positive in every draw (negative cells can almost
    # cancel out the rest), or the LQ itself goes non-positive, so the LQ swings wildly
    sector_unstable <- S0 <= 0 | apply(S_s <= 0, 1, any)
    bad <- x0 <= 0 | sector_unstable[s_i] | rowSums(!is.finite(lq_i) | lq_i <= 0) > 0
    lq_i[bad, ] <- NA
    central_i[bad] <- NA
    lq[cells, ] <- lq_i
    central[cells] <- central_i
  }
  list(cells = tibble(ITL_code = rep(inp$regions, each = nS), SIC_code = rep(inp$sectors$SIC_code, times = nR),
                      central = central, years_used = n_used),
       lq = lq)
}


# GROWTH SLOPES----

# OLS slope of ln(value) on year, and the old "combined" SE: OLS SE and the measurement SD of the
# slope added in quadrature (the old code got the measurement SD by simulation; with independent
# errors it is exactly sqrt(sum(w_t^2 sigma_t^2)) for the OLS weights w_t).
slope_old <- function(year, lv, sigma) {
  w <- (year - mean(year)) / sum((year - mean(year))^2)
  fit <- lm(lv ~ year)
  se_ols <- summary(fit)$coefficients[2, 2]
  sd_meas <- sqrt(sum(w^2 * sigma^2))
  c(slope = unname(coef(fit)[2]), se_ols = se_ols, se_old_combined = sqrt(se_ols^2 + sd_meas^2))
}

# Random-effects meta-regression: ln(value_t) = a + b t + u_t + e_t, with var(e_t) known from the
# ABS (and consecutive-year correlation rho1) and var(u_t) = tau^2 estimated by REML.
slope_meta <- function(year, lv, sigma, rho1 = 0) {
  n <- length(lv)
  X <- cbind(1, year - mean(year))
  V <- diag(sigma^2, n)
  if (rho1 != 0) {
    for (k in seq_len(n - 1)) {
      if (year[k + 1] - year[k] == 1) V[k, k + 1] <- V[k + 1, k] <- rho1 * sigma[k] * sigma[k + 1]
    }
  }
  gls <- function(tau) {
    Si <- solve(V + diag(tau^2, n))
    XtSiX <- t(X) %*% Si %*% X
    b <- solve(XtSiX, t(X) %*% Si %*% lv)
    r <- lv - X %*% b
    list(b = b, vcov = solve(XtSiX),
         neg_reml = 0.5 * (as.numeric(determinant(V + diag(tau^2, n))$modulus) +
                             as.numeric(determinant(XtSiX)$modulus) + as.numeric(t(r) %*% Si %*% r)))
  }
  tau <- optimize(function(tau) gls(tau)$neg_reml, c(0, 1))$minimum
  g <- gls(tau)
  c(slope = g$b[2], se = sqrt(g$vcov[2, 2]), tau = tau)
}
