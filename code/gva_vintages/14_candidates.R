# STEP 14: the ranked list of candidates
#
# Brings together the across-edition scores (10_revisions.R) and the within-edition scores (13_within_edition.R) for
# every ITL3 unit and industry block, on one scale: share of the unit's all-industry GVA.
#   revised      the largest local revision (beyond the unit's share of the national revision), balanced years only
#   step, spike  the largest in the latest edition, beyond national growth
#   booking      GVA per job persistently 3 or more times Great Britain's (three-year averages); scored by the
#                block's mean share of the unit's GVA
# A candidate scores at least 3% on one of these (or is a booking signature worth at least 2% of its unit). Each gets a
# description made by rule and a suggested kind, also by rule, for checking by hand (plan, section 5):
#   'imputed rent'       owner-occupiers' imputed rent: modelled from housing data, so company accounts can't test it
#   'allocation slip?'   a revision reversed, largest in December 2019 or in May 2021 (which undid December 2019)
#   'booking?'           GVA per job persistently far above Great Britain's
#   'real event?'        a step in the latest edition with ordinary GVA per job
#   'revised'            otherwise
# The ten cases already picked are marked, with their rank. Kinds sorted by hand, with evidence, come from
# code/gva_vintages/inputs/candidate_kinds.csv (keyed on unit and block, so they survive reruns).
# Writes docs/chunks/gva_vintages/outputs/candidates.csv
# Run from the project root, after 10 and 13:  Rscript code/gva_vintages/14_candidates.R
source('code/gva_vintages/functions.R')
options(width = 220, dplyr.summarise.inform = FALSE)

units <- read_csv(file.path(output_dir, 'series_units.csv'), show_col_types = FALSE) %>% filter(level == 3)
blocks <- read_csv(file.path(output_dir, 'series_blocks.csv'), show_col_types = FALSE) %>% filter(level == 3)
rev <- read_csv(file.path(output_dir, 'area_revision_scores.csv'), show_col_types = FALSE)
win <- read_csv(file.path(output_dir, 'within_edition_scores.csv'), show_col_types = FALSE)

c0 <- full_join(rev, win, by = c('unit_id', 'block')) %>%
  left_join(units %>% select(unit_id, unit = name, kind_of_unit = kind), by = 'unit_id') %>%
  left_join(blocks %>% select(block, industry = name, sic_divisions), by = 'block') %>%
  mutate(revised = abs(coalesce(max_local_share, 0)), step = abs(coalesce(biggest_step_share, 0)), spike = abs(coalesce(biggest_spike_share, 0)),
         booking = if_else(coalesce(persistently_extreme, FALSE) & coalesce(median_rp3, 0) >= 3, mean_share, 0),
         score = pmax(revised, step, spike, booking))
imputed_rent <- blocks$block[blocks$sic_divisions == '68IMP']
cands <- c0 %>% filter(revised >= 0.03 | step >= 0.03 | spike >= 0.03 | booking >= 0.02) %>%
  mutate(suggested_kind = case_when(
           block == imputed_rent ~ 'imputed rent (modelled, not firms)',
           revised >= 0.03 & max_local_edition %in% c('Dec 2019', 'May 2021') & years_reversed > 0 ~ 'allocation slip?',
           booking >= 0.02 ~ 'booking?',
           step >= 0.03 & coalesce(median_rp3, 1) < 3 ~ 'real event?',
           TRUE ~ 'revised'),
         description = pmap_chr(list(revised, max_local_edition, worst_year, max_rev_gbp, national_at_max, years_reversed, years_drifting,
                                     step, biggest_step_year, biggest_step_share, spike, biggest_spike_year, median_rp3, booking),
           \(rv, ed, yr, gbp, nat, rvs, dr, st, sty, sts, sp, spy, rp, bk) paste(c(
             if (rv >= 0.03) sprintf('%s revised %d by £%s m (%+.0f%% of the area\'s GVA; national part £%s m)%s%s', ed, yr, fmt(gbp), 100 * sign(gbp) * rv, fmt(nat),
                                     if (rvs > 0) sprintf(', reversed (%d year%s of data)', rvs, if (rvs > 1) 's' else '') else '', if (dr > 0) ', drifting' else ''),
             if (st >= 0.03) sprintf('step %s in %d (%+.0f%% of GVA)', if (sts > 0) 'up' else 'down', sty, 100 * sts),
             if (sp >= 0.03) sprintf('spike in %d', spy),
             if (!is.na(rp) && (rp >= 3 || rp <= 1/3)) sprintf('GVA per job %.1fx Great Britain\'s', rp)), collapse = '; '))) %>%
  arrange(desc(score)) %>% mutate(rank = row_number())

# The ten cases already picked, matched by area code and the block that holds their industry
isic <- read_csv(file.path(gv_local, 'industry_sic.csv'), show_col_types = FALSE)
case_areas <- read_csv(file.path(output_dir, 'case_areas.csv'), show_col_types = FALSE)
block_sic <- blocks %>% transmute(block, sic = str_split(sic_divisions, ',')) %>% unnest(sic) %>% filter(sic != '68IMP') %>% mutate(sic = as.integer(sic))
case_cells <- case_areas %>% mutate(code = coalesce(itl3_2025, itl3_2021)) %>%
  left_join(isic %>% group_by(industry) %>% summarise(sic = min(sic)), by = 'industry') %>%
  left_join(block_sic, by = 'sic') %>%
  mutate(unit_id = map_chr(code, \(cd) { u <- units$unit_id[str_detect(units$members, paste0('\\b', cd, '\\b'))]; if (length(u)) u[1] else NA_character_ })) %>%
  group_by(unit_id, block) %>% summarise(case = paste(sort(unique(case)), collapse = ', '), .groups = 'drop')
cands <- cands %>% left_join(case_cells, by = c('unit_id', 'block'))

# Mirror pairs (10_revisions.R): the largest for each candidate, as evidence for the kind
mirrors <- read_csv(file.path(output_dir, 'mirror_pairs.csv'), show_col_types = FALSE)
mirror_best <- mirrors %>% group_by(unit_id, block) %>% slice_max(abs(moved_gbp), n = 1, with_ties = FALSE) %>% ungroup() %>%
  left_join(units %>% select(partner = unit_id, partner_unit = name), by = 'partner') %>%
  left_join(blocks %>% select(partner_block = block, partner_block_name = name), by = 'partner_block') %>%
  transmute(unit_id, block, mirror = sprintf('%s: %s, %s %d-%d (£%s m over %d years)', type, if_else(type == 'place', partner_unit, partner_block_name),
                                             edition, first_year, last_year, fmt(moved_gbp), years))
cands <- cands %>% left_join(mirror_best, by = c('unit_id', 'block'))

# Kinds sorted by hand (inputs/candidate_kinds.csv), where they exist; otherwise the suggested kind stands
kinds_file <- 'code/gva_vintages/inputs/candidate_kinds.csv'
if (file.exists(kinds_file)) {
  hand <- read_csv(kinds_file, show_col_types = FALSE) %>% select(unit_id, block, kind, confidence, documented, accounts_can_test, evidence)
  stopifnot(!anyDuplicated(hand[c('unit_id', 'block')]))
  missing <- anti_join(hand, cands, by = c('unit_id', 'block'))
  if (nrow(missing)) { print(missing); stop('Hand-sorted kinds for unit-blocks that are not candidates') }
  cands <- cands %>% left_join(hand, by = c('unit_id', 'block'))
} else cands <- cands %>% mutate(kind = NA_character_, confidence = NA_character_, documented = NA_character_, accounts_can_test = NA_character_, evidence = NA_character_)

write_output(cands %>% transmute(rank, unit, industry, unit_id, block, kind_of_unit, score = round(score, 4), suggested_kind, kind, confidence, documented,
                                 accounts_can_test, evidence, description, mirror, case,
                                 revised = round(revised, 4), step = round(step, 4), spike = round(spike, 4), booking = round(booking, 4),
                                 max_local_edition, worst_year, years_reversed, years_drifting, median_rp3 = round(median_rp3, 2), mean_share = round(mean_share, 4)),
             'candidates.csv')

cat(sprintf('Candidates: %d unit-blocks (of %d). By suggested kind:\n', nrow(cands), nrow(c0)))
print(cands %>% count(suggested_kind) %>% as.data.frame(), row.names = FALSE)
cat('\nThe top 40:\n')
print(cands %>% head(40) %>% transmute(rank, unit = str_trunc(unit, 30), industry = str_trunc(industry, 30), score = round(100 * score, 1), kind = suggested_kind,
                                       case = coalesce(case, ''), description = str_trunc(description, 120)) %>% as.data.frame(), row.names = FALSE)
cat('\nThe ten cases already picked: rank (blank = not a candidate)\n')
print(case_cells %>% left_join(cands %>% select(unit_id, block, rank, score, suggested_kind, description), by = c('unit_id', 'block')) %>%
        left_join(units %>% select(unit_id, unit = name), by = 'unit_id') %>% left_join(blocks %>% select(block, industry = name), by = 'block') %>%
        transmute(case, unit = str_trunc(unit, 30), industry = str_trunc(industry, 28), rank, score = round(100 * score, 1), suggested_kind) %>%
        arrange(rank) %>% as.data.frame(), row.names = FALSE)

if (any(!is.na(cands$kind))) {
  cat('\nSorted by hand (inputs/candidate_kinds.csv): kind by whether company accounts can test it\n')
  print(cands %>% filter(!is.na(kind)) %>% count(kind, accounts_can_test) %>% pivot_wider(names_from = accounts_can_test, values_from = n, values_fill = 0) %>%
          as.data.frame(), row.names = FALSE)
  cat('\nFor the accounts dig (accounts can test it, sorted by score):\n')
  print(cands %>% filter(accounts_can_test %in% c('yes', 'maybe')) %>%
          transmute(rank, unit = str_trunc(unit, 30), industry = str_trunc(industry, 30), kind, can = accounts_can_test, confidence, case = coalesce(case, '')) %>%
          as.data.frame(), row.names = FALSE)
}

# THE DOSSIER FOR SORTING BY HAND----
# The top 50 and every booking or real-event candidate: the worst year's value in each edition, the unit's BRES jobs
# in the block (2015-2023, 2025 areas), GVA per job against Great Britain and the mirror partner
series <- read_parquet(file.path(gv_local, 'series.parquet')) %>% filter(level == 3)
eds3 <- c('Dec 2018', 'Dec 2019', 'May 2021', 'May 2022', 'Apr 2023', 'Apr 2024', 'Apr 2025', 'Sep 2026')
sel <- cands %>% filter(rank <= 50 | suggested_kind %in% c('booking?', 'real event?'))
hist <- series %>% semi_join(sel, by = c('unit_id', 'block')) %>% inner_join(sel %>% select(unit_id, block, worst_year), by = c('unit_id', 'block')) %>%
  filter(year == worst_year) %>% mutate(edition = factor(edition, eds3)) %>% arrange(edition) %>%
  group_by(unit_id, block) %>% summarise(worst_year_by_edition = paste(round(cp), collapse = ' / '), .groups = 'drop')
latest_path <- series %>% filter(edition == 'Sep 2026', year %in% seq(2008, 2023, 3)) %>% semi_join(sel, by = c('unit_id', 'block')) %>%
  arrange(year) %>% group_by(unit_id, block) %>% summarise(latest_2008_to_2023_every_3 = paste(round(cp), collapse = ' / '), .groups = 'drop')
lk <- lookup_itl2025() %>% group_by(lad) %>% slice(1) %>% ungroup() %>% select(lad, itl3)
members25 <- units %>% transmute(unit_id, itl3 = str_split(str_squish(str_remove(str_extract(members, 'ITL 2025: [^|]+'), 'ITL 2025: ')), ' ')) %>% unnest(itl3)
jobs <- read_parquet(file.path(gv_local, 'bres_lad.parquet')) %>% filter(lad_vintage == 2023L, year %in% c(2015, 2017, 2019, 2021, 2023)) %>%
  inner_join(lk, by = 'lad') %>% inner_join(block_sic, by = 'sic', relationship = 'many-to-many') %>%
  inner_join(members25, by = 'itl3', relationship = 'many-to-many') %>% semi_join(sel, by = c('unit_id', 'block')) %>%
  group_by(unit_id, block, year) %>% summarise(jobs = sum(employment), .groups = 'drop') %>% arrange(year) %>%
  group_by(unit_id, block) %>% summarise(jobs_2015_to_2023_every_2 = paste(round(jobs), collapse = ' / '), .groups = 'drop')
dossier <- sel %>% select(rank, unit, industry, unit_id, block, suggested_kind, case, description, mirror, median_rp3, mean_share) %>%
  left_join(hist, by = c('unit_id', 'block')) %>% left_join(latest_path, by = c('unit_id', 'block')) %>% left_join(jobs, by = c('unit_id', 'block')) %>%
  arrange(rank)
write_output(dossier %>% mutate(median_rp3 = round(median_rp3, 2), mean_share = round(mean_share, 4)), 'candidate_dossier.csv')
cat(sprintf('\nDossier for sorting by hand: %d candidates (editions in each worst-year row: %s)\n', nrow(dossier), paste(eds3, collapse = ', ')))
