# Data for the ABS viewers in docs/chunks/uncertainty_from_the_ABS/viewers/
# Plan: docs/chunks/uncertainty_from_the_ABS/ABS_viewers_plan.md (section 6)
#
# Writes viewers/data/lq_inputs_aGVA.js for the LQ page (viewers/lq/). It holds values, SEs and
# flags for every region x sector x year at section and division level, plus the 'other' and
# 'hidden' units that make the LQ denominators add up to the published totals (see lq_inputs() in
# code/ABS_viewer_functions.R). The page draws its own Monte Carlo samples from these: its year
# sliders and 3-year averages make too many combinations to precompute.
# code/ABS_viewer_lq_check.R checks the page's numbers against the same calculation in R.
#
# It's a script that sets a global rather than a JSON file, so the page also works opened straight
# from disk (browsers block fetch() on file://).
#
# Needs data/abs_itl1_long.csv and data/abs_itl1_revisions.csv from code/ABS_direct_dataprep.R.
source('code/ABS_viewer_functions.R')
library(jsonlite)

out_dir <- 'docs/chunks/uncertainty_from_the_ABS/viewers/data'
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

var <- 'aGVA'
years <- 2012:2024

abs_long <- read_csv('data/abs_itl1_long.csv', col_types = cols(SIC_code = 'c'), show_col_types = FALSE)
revisions <- read_csv('data/abs_itl1_revisions.csv', col_types = cols(SIC_code = 'c'), show_col_types = FALSE)

edition <- abs_long %>% distinct(edition, release_date)
stopifnot(nrow(edition) == 1)
provisional_year <- max(abs_long$year[abs_long$provisional])


# HOW MUCH THE LATEST YEAR MOVES----

# The latest year is provisional and is revised in the next edition. These are the planned
# revisions to 2022 and 2023 for the 12 regions, when each went from provisional to revised.
revision_summary <- revisions %>%
  filter(variable == var, revision_type == 'planned', ITL_code %in% names(region_short),
         level %in% c('section', 'division'), value_from > 0, !is.na(value_to)) %>%
  group_by(level, year, from_edition, to_edition) %>%
  summarise(
    cells = n(),
    median_abs_pct = round(median(abs(revision_pct)), 1),
    p90_abs_pct = round(quantile(abs(revision_pct), 0.9), 1),
    share_over_1se = round(mean(abs(revision_over_SE) > 1, na.rm = TRUE), 3),
    .groups = 'drop'
  )

cat('Revisions to the provisional year, aGVA, 12 regions:\n')
print(as.data.frame(revision_summary))


# LQ INPUTS----

pack_level <- function(inp) {
  yrs <- map(set_names(as.character(inp$years)), function(y) {
    cl <- inp$cells %>% filter(year == as.integer(y))
    ot <- inp$other %>% filter(year == as.integer(y))
    hd <- inp$hidden %>% filter(year == as.integer(y))
    list(
      v = round(ifelse(cl$visible, cl$value, NA), 1),
      se = round(ifelse(cl$visible, cl$SE, NA), 2),
      f = unname(lq_flag_codes[cl$flag]),
      ov = round(ot$value, 1),
      ose = round(ot$se, 2),
      hv = round(hd$value, 1),
      hse = round(hd$se, 2),
      huk = as.integer(hd$se_from == 'fixed: UK value missing')
    )
  })
  list(
    sectors = inp$sectors %>% transmute(code = SIC_code, name = SIC_description, short, section, partial = partial_coverage),
    years = yrs
  )
}

inputs <- map(set_names(c('section', 'division')), ~ lq_inputs(abs_long, .x, var = var, years = years))

cat('\nHow the "other" (by region-year) and "hidden" (by sector-year) units got their SEs:\n')
imap_dfr(inputs, function(inp, lvl) {
  bind_rows(inp$other %>% count(se_from) %>% mutate(unit = 'other'),
            inp$hidden %>% count(se_from) %>% mutate(unit = 'hidden')) %>%
    mutate(level = lvl)
}) %>%
  select(level, unit, se_from, n) %>%
  as.data.frame() %>%
  print()

stopifnot(
  # Every cell has a flag, and sector and region counts line up with the arrays
  !anyNA(inputs$division$cells$flag), !anyNA(inputs$section$cells$flag),
  nrow(inputs$section$sectors) == 17, nrow(inputs$division$sectors) == 81,
  # Region totals are published for every region-year
  !anyNA(inputs$division$other$tot)
)

lq_data <- list(
  meta = list(
    variable = var,
    variable_label = 'approximate gross value added (aGVA)',
    unit = '£m',
    source = paste0('ONS Annual Business Survey regional results, ', edition$edition, ' edition (', edition$release_date, ')'),
    years = years,
    provisional_year = provisional_year,
    regions = tibble(code = names(region_short), name = unname(region_short)),
    flags = as.list(lq_flag_codes),
    revisions = revision_summary,
    built = format(Sys.Date())
  ),
  levels = map(inputs, pack_level)
)

out_file <- file.path(out_dir, paste0('lq_inputs_', var, '.js'))
json <- toJSON(lq_data, dataframe = 'rows', na = 'null', auto_unbox = TRUE, digits = NA)
writeLines(paste0('// Built by code/ABS_viewer_dataprep.R. Do not edit by hand.\nwindow.LQ_INPUTS = ', json, ';'), out_file)
cat(sprintf('\nWritten: %s (%.0f KB)\n', out_file, file.size(out_file) / 1e3))
