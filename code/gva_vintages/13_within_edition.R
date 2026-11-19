# STEP 13: through-time scores within the latest edition
#
# For every ITL3 unit and industry block (08_series.R), in the September 2026 edition, 1998-2023 (2024 is its
# provisional year). Movements are measured against the same block nationally (the sum of all units), so national
# growth, prices and national method changes drop out:
#   relative change   log change in the unit's GVA in the block minus log change in the block's national total
#   step              a relative change of 50% or more (up or down) that holds: the two years after move less than 15%,
#                     and so did the year before
#   spike             a relative change of 50% or more, half or more reversed the next year
#   Only moves worth at least 1% of the unit's all-industry GVA count, so tiny industries don't dominate
#   concentration     the block's share of the unit's GVA over its share of the UK's (location quotient)
#   negative          any year with negative GVA
#   GVA per job       the unit's GVA per BRES job in the block over Great Britain's, as three-year averages (GVA and
#                     jobs each summed over last, this and next year; 12_lag_illusion.R showed single years are
#                     distorted where jobs move). Units in Great Britain, 2016-2023; 'persistently extreme' means 3
#                     or more times Great Britain's, or a third or less, in at least three years
# Writes docs/chunks/gva_vintages/outputs/within_edition_scores.csv
# Run from the project root, after 08_series.R:  Rscript code/gva_vintages/13_within_edition.R
source('code/gva_vintages/functions.R')
options(width = 220, dplyr.summarise.inform = FALSE)

latest <- 'Sep 2026'
s <- read_parquet(file.path(gv_local, 'series.parquet')) %>% filter(level == 3, edition == latest, !provisional, !is.na(cp))
units <- read_csv(file.path(output_dir, 'series_units.csv'), show_col_types = FALSE) %>% filter(level == 3)
blocks <- read_csv(file.path(output_dir, 'series_blocks.csv'), show_col_types = FALSE) %>% filter(level == 3)

x <- s %>% group_by(unit_id, year) %>% mutate(unit_gva = sum(cp)) %>% ungroup() %>%
  group_by(block, year) %>% mutate(block_uk = sum(cp)) %>% ungroup() %>%
  group_by(year) %>% mutate(uk_gva = sum(cp)) %>% ungroup() %>%
  mutate(share = cp / unit_gva, lq = share / (block_uk / uk_gva)) %>%
  arrange(year) %>% group_by(unit_id, block) %>%
  mutate(rel = if_else(cp > 0 & lag(cp) > 0, log(cp / lag(cp)) - log(block_uk / lag(block_uk)), NA_real_),
         # the move in £ million beyond national growth, as a share of the unit's GVA
         move_share = (cp - lag(cp) * block_uk / lag(block_uk)) / unit_gva,
         step = abs(rel) >= log(1.5) & abs(move_share) >= 0.01 & coalesce(abs(lead(rel)) < log(1.15), FALSE) &
                coalesce(abs(lead(rel, 2)) < log(1.15), FALSE) & coalesce(abs(lag(rel)) < log(1.15), FALSE),
         spike = abs(rel) >= log(1.5) & abs(move_share) >= 0.01 & coalesce(sign(lead(rel)) == -sign(rel) & abs(lead(rel)) >= 0.5 * abs(rel), FALSE)) %>%
  ungroup()

within <- x %>% group_by(unit_id, block) %>%
  summarise(mean_share = mean(share), max_lq = max(lq), sd_rel = sd(rel, na.rm = TRUE),
            steps = sum(step, na.rm = TRUE), spikes = sum(spike, na.rm = TRUE),
            biggest_step_year = if (any(step, na.rm = TRUE)) year[which(step)[which.max(abs(move_share[which(step)]))]] else NA_integer_,
            biggest_step_share = if (any(step, na.rm = TRUE)) move_share[which(step)[which.max(abs(move_share[which(step)]))]] else NA_real_,
            biggest_spike_year = if (any(spike, na.rm = TRUE)) year[which(spike)[which.max(abs(move_share[which(spike)]))]] else NA_integer_,
            biggest_spike_share = if (any(spike, na.rm = TRUE)) move_share[which(spike)[which.max(abs(move_share[which(spike)]))]] else NA_real_,
            negative_years = sum(cp < 0), .groups = 'drop')

# GVA PER JOB, three-year averages, units in Great Britain on 2025 areas
lk <- lookup_itl2025() %>% group_by(lad) %>% slice(1) %>% ungroup() %>% select(lad, itl3)
unit_members <- units %>% transmute(unit_id, m = str_extract(members, 'ITL 2025: [^|]+')) %>%
  mutate(itl3 = str_split(str_squish(str_remove(m, 'ITL 2025: ')), ' ')) %>% select(-m) %>% unnest(itl3)
block_sic <- blocks %>% transmute(block, sic = str_split(sic_divisions, ',')) %>% unnest(sic) %>% filter(sic != '68IMP') %>% mutate(sic = as.integer(sic))
jobs <- read_parquet(file.path(gv_local, 'bres_lad.parquet')) %>% filter(lad_vintage == 2023L, year %in% 2015:2024) %>%
  inner_join(lk, by = 'lad') %>% inner_join(block_sic, by = 'sic', relationship = 'many-to-many') %>%
  inner_join(unit_members, by = 'itl3', relationship = 'many-to-many') %>%
  group_by(unit_id, block, year) %>% summarise(jobs = sum(employment), .groups = 'drop')
gb_units <- unit_members %>% group_by(unit_id) %>% filter(!any(str_starts(itl3, 'TLN'))) %>% distinct(unit_id)
gpj <- s %>% semi_join(gb_units, by = 'unit_id') %>% filter(year >= 2015) %>% select(unit_id, block, year, cp) %>%
  inner_join(jobs, by = c('unit_id', 'block', 'year')) %>%
  group_by(block, year) %>% mutate(gb_cp = sum(cp), gb_jobs = sum(jobs)) %>% ungroup() %>%
  arrange(year) %>% group_by(unit_id, block) %>%
  mutate(across(c(cp, jobs, gb_cp, gb_jobs), \(v) lag(v) + v + lead(v), .names = '{.col}_3'),
         rp3 = (cp_3 / gb_cp_3) / (jobs_3 / gb_jobs_3), ok = lag(jobs) >= 200 & jobs >= 200 & lead(jobs) >= 200 & cp_3 >= 30) %>%
  ungroup() %>% filter(!is.na(rp3), coalesce(ok, FALSE))
gpj_scores <- gpj %>% group_by(unit_id, block) %>%
  summarise(years_measured = n(), median_rp3 = median(rp3), years_extreme = sum(rp3 >= 3 | rp3 <= 1/3), .groups = 'drop') %>%
  mutate(persistently_extreme = years_extreme >= 3)
within <- within %>% left_join(gpj_scores, by = c('unit_id', 'block'))
write_output(within %>% mutate(across(c(mean_share, max_lq, sd_rel, biggest_step_share, biggest_spike_share, median_rp3), \(v) round(v, 4))),
             'within_edition_scores.csv')

cat(sprintf('Within the %s edition, 1998-2023: %d unit-blocks; %d with a step, %d with a spike, %d with negative years;\n',
            latest, nrow(within), sum(within$steps > 0), sum(within$spikes > 0), sum(within$negative_years > 0)))
cat(sprintf('GVA per job measured for %d unit-blocks; %d persistently 3x or a third of Great Britain\'s (three-year averages)\n',
            sum(!is.na(within$median_rp3)), sum(within$persistently_extreme, na.rm = TRUE)))
cat('\nSteps by year (count, and how many units move the same block the same year: national changes show as clusters):\n')
print(x %>% filter(step) %>% count(year) %>% as.data.frame(), row.names = FALSE)
