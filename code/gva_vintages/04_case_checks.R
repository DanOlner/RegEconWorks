# STEP 4: quick checks on the ten cases Dan picked, before any company accounts are read
#
# The cases and what they test are in docs/chunks/gva_vintages/gva_vintages_case_plans.md. For each one:
#   1. jobs: BRES employment by SIC division in the case's local authorities, 2009-2024
#   2. GVA per job: ONS current-price GVA in each edition, over BRES jobs in the same area and industry, and the
#      same ratio for Great Britain. Several million pounds a job points to value booked, not produced
#   3. the finer split: ITL2 and ITL1 tables carry more detailed industries than ITL3 (pharmaceuticals apart from
#      chemicals, aircraft apart from cars, air apart from land transport). Which one moved, in which edition
# Uses the final file of each edition from December 2018 (the first with ITL3 tables).
# BRES caveats: rounded open-access figures; workplace jobs, not full-time equivalents; 2009-2014 come from a
# different Nomis dataset from 2015-2024, so there is a small break at 2015 (0.9% for Great Britain).
# Writes docs/chunks/gva_vintages/outputs/:
#   case_areas.csv         each case area: ITL3 codes by geography, and its local authorities
#   case_jobs.csv          case area x SIC division x year
#   case_gva_per_job.csv   case area x edition x year: GVA, jobs, GVA per job, and the Great Britain figure
#   case_finer_split.csv   ITL2 and ITL1 area x finer industry x edition x year
# Run from the project root:  Rscript code/gva_vintages/04_case_checks.R
source('code/gva_vintages/functions.R')
options(width = 220, dplyr.summarise.inform = FALSE)

files <- read_csv(file.path(output_dir, 'ons_files.csv'), show_col_types = FALSE) %>% filter(final, data_to >= 2017)
ed_levels <- files$edition
isic <- read_csv(file.path(gv_local, 'industry_sic.csv'), show_col_types = FALSE)
cp <- open_ons() %>% filter(measure == 'cp', version %in% files$version) %>%
  select(version, level, area_code, area_name, industry, year, value) %>% collect() %>%
  left_join(files %>% select(version, edition), by = 'version') %>% mutate(edition = factor(edition, ed_levels))

# THE CASE AREAS----
# ITL3 codes in each geography (NUTS 2016 codes are the ITL 2021 ones with UK for TL), and the industry checked
areas <- tribble(
  ~case, ~area,                          ~itl3_2021, ~itl3_2025, ~industry,
  '2',   'Cambridgeshire',               'TLH12',    'TLH42',    'CD-CG',
  '2',   'Cheshire East',                'TLD62',    'TLD62',    'CD-CG',
  '3-4', 'Wandsworth',                   'TLI34',    'TLI34',    'CD-CG',
  '3-4', 'Camden',                       NA,         'TLI36',    'CD-CG',
  '3-4', 'Westminster and City',         NA,         'TLI35',    'CD-CG',
  '3-4', 'Hounslow and Richmond',        'TLI75',    'TLI75',    'CD-CG',
  '8',   'East Lancashire',              'TLD46',    'TLD46',    'CK-CL',
  '8',   'Mid Lancashire',               'TLD45',    'TLD45',    'CK-CL',
  '8',   'Blackpool',                    'TLD42',    'TLD42',    'CM',
  '13',  'Cheshire West and Chester',    'TLD63',    'TLD63',    '72-73',
  '14',  'Hounslow and Richmond',        'TLI75',    'TLI75',    '49-51',
  '14',  'Harrow and Hillingdon',        'TLI74',    'TLI74',    '49-51',
  '15',  'BANES, N Somerset, S Glos',    'TLK12',    NA,         '77',
  '15',  'BANES and S Glos',             NA,         'TLK52',    '77',
  '18-22', 'Luton',                      'TLH21',    'TLH21',    '49-51',
  '18-22', 'Luton (tour operators etc)', 'TLH21',    'TLH21',    '78-80',
  '18-22', 'West Sussex (North East)',   'TLJ28',    'TLJ28',    '49-51',
  '18-22', 'Manchester',                 'TLD33',    'TLD33',    '49-51',
  '23',  'Lambeth',                      'TLI45',    'TLI45',    '46',
  '24',  'Milton Keynes',                'TLJ12',    'TLJ12',    '45',
  '26',  'North and NE Lincolnshire',    'TLE13',    'TLE13',    'CD-CG')
l21 <- lookup_itl2021(); l25 <- lookup_itl2025()
area_lads <- areas %>% rowwise() %>%
  mutate(lads = list(if (!is.na(itl3_2025)) l25$lad[l25$itl3 == itl3_2025] else l21$lad[l21$itl3 == itl3_2021])) %>% ungroup()
stopifnot(all(lengths(area_lads$lads) > 0))
lad_names <- bind_rows(l21, l25) %>% distinct(lad, lad_name)
write_output(area_lads %>% mutate(lads = map_chr(lads, \(l) paste(lad_names$lad_name[match(l, lad_names$lad)], collapse = '; '))),
             'case_areas.csv')

# SIC divisions to show for each case
sics <- list('2' = c(19:23, 70, 72), '3-4' = c(19:23, 70, 72), '8' = c(28:30, 31:33), '13' = c(70:74, 82),
             '14' = 49:52, '15' = c(64, 70, 77), '18-22' = c(49:52, 78:80), '23' = c(6, 19, 35, 46, 70),
             '24' = c(45, 46, 70, 77), '26' = 19:23)

# 1. JOBS----
lad <- read_parquet(file.path(gv_local, 'bres_lad.parquet')) %>%
  filter((lad_vintage == 2019 & year <= 2014) | (lad_vintage == 2023 & year >= 2015))
gb <- read_parquet(file.path(gv_local, 'bres_gb.parquet'))
jobs_div <- area_lads %>% distinct(case, area, lads) %>% unnest(lads) %>% rename(lad = lads) %>%
  inner_join(lad, by = 'lad', relationship = 'many-to-many') %>%
  group_by(case, area, year, sic) %>% summarise(employment = sum(employment), lads = n_distinct(lad), .groups = 'drop')
# Each area's local authorities must all be found in both series (codes unchanged 2009-2024)
chk <- jobs_div %>% group_by(case, area, year) %>% summarise(lads = max(lads)) %>%
  inner_join(area_lads %>% distinct(case, area, n = lengths(lads)), by = c('case', 'area'))
if (any(chk$lads != chk$n)) { print(chk %>% filter(lads != n)); stop('Local authorities missing in some years') }
write_output(jobs_div %>% select(-lads), 'case_jobs.csv')

# 2. GVA PER JOB----
# Jobs in each ONS industry key, from the divisions it covers
key_jobs <- jobs_div %>% inner_join(isic %>% select(industry, sic), by = 'sic', relationship = 'many-to-many') %>%
  group_by(case, area, industry, year) %>% summarise(jobs = sum(employment), .groups = 'drop')
# GVA: the area's ITL3 row in each edition. NUTS 2016 codes (UK...) are matched to their ITL 2021 equivalents
itl3_cp <- cp %>% filter(level == 3) %>% mutate(code21 = if_else(str_starts(area_code, 'UK'), paste0('TL', str_sub(area_code, 3)), area_code))
geog <- itl3_cp %>% group_by(edition) %>% summarise(geography = if_else(n_distinct(area_code) == 182, 'ITL 2025', 'ITL 2021'))
area_gva <- areas %>% select(case, area, itl3_2021, itl3_2025, industry) %>%
  crossing(geog) %>% mutate(code = if_else(geography == 'ITL 2025', itl3_2025, itl3_2021)) %>% filter(!is.na(code)) %>%
  inner_join(itl3_cp %>% select(edition, code = code21, industry, year, gva = value), by = c('edition', 'code', 'industry'))
# Great Britain: every ITL3 outside Northern Ireland
gb_gva <- itl3_cp %>% filter(!str_detect(code21, '^TLN')) %>% group_by(edition, industry, year) %>%
  summarise(gb_gva = sum(value, na.rm = TRUE), .groups = 'drop')
gpj <- area_gva %>% left_join(key_jobs, by = c('case', 'area', 'industry', 'year')) %>%
  left_join(gb_gva, by = c('edition', 'industry', 'year')) %>%
  left_join(gb %>% rename(gb_jobs = employment), by = c('industry', 'year')) %>%
  mutate(gva_per_job = 1000 * gva / jobs, gb_gva_per_job = 1000 * gb_gva / gb_jobs, ratio = gva_per_job / gb_gva_per_job) %>%
  filter(year >= 2009) %>%
  select(case, area, industry, edition, geography, code, year, gva, jobs, gva_per_job, gb_gva_per_job, ratio)
write_output(gpj, 'case_gva_per_job.csv')

# 3. THE FINER SPLIT----
finer <- tribble(
  ~case,  ~level, ~codes,                 ~industries,
  '2',    2,      c('TLH1', 'TLH4'),      c('CD-CF', 'CG', '72', '73'),
  '2',    1,      'TLH',                  c('CD-CE', 'CF', 'CG', '72'),
  '3-4',  2,      'TLI3',                 c('CD-CF', 'CG', '72'),
  '3-4',  1,      'TLI',                  c('CD-CE', 'CF', 'CG'),
  '8',    2,      'TLD4',                 c('CK', 'CL', '29', '30', 'CM'),
  '13',   2,      'TLD6',                 c('72', '73', '70', '74'),
  '14',   2,      'TLI7',                 c('49', '50-51', '52'),
  '14',   1,      'TLI',                  c('49', '50', '51'),
  '15',   2,      c('TLK1', 'TLK5'),      c('77', '64'),
  '18-22', 2,     c('TLH2', 'TLJ2', 'TLI7', 'TLD3'), c('49', '50-51', '79'),
  '18-22', 1,     c('TLH', 'TLJ', 'TLD'), c('49', '50', '51', '79'),
  '23',   2,      'TLI4',                 c('46', 'D', '70'),
  '24',   2,      'TLJ1',                 c('45', '77'),
  '26',   2,      'TLE1',                 c('CD-CF', 'CG'),
  '26',   1,      'TLE',                  c('CD-CE', 'CF', 'CG'))
fs <- finer %>% unnest(codes) %>% unnest(industries) %>% rename(code = codes, industry = industries) %>%
  inner_join(cp %>% filter(level %in% 1:2) %>% mutate(code = if_else(str_starts(area_code, 'UK'), paste0('TL', str_sub(area_code, 3)), area_code)) %>%
               select(level, code, area_name, edition, industry, year, gva = value), by = c('level', 'code', 'industry'),
             relationship = 'many-to-many')
write_output(fs, 'case_finer_split.csv')


# PRINTED SUMMARIES, for the write-up----
wide <- function(d, val, yrs) d %>% filter(year %in% yrs) %>% mutate(v = {{ val }}) %>% select(row, year, v) %>%
  pivot_wider(names_from = year, values_from = v) %>% as.data.frame()
show_case <- function(cs, gva_yrs, gva_eds = ed_levels, job_yrs = 2009:2024, split_yrs = gva_yrs) {
  cat('\n\n==================== CASE', cs, '====================\n')
  for (a in unique(areas$area[areas$case == cs])) {
    ind <- areas$industry[areas$case == cs & areas$area == a]
    cat('\n---', a, '|', ind, '\n')
    cat('Jobs (BRES) by SIC division:\n')
    j <- jobs_div %>% filter(case == cs, area == a, sic %in% sics[[cs]]) %>% mutate(row = sprintf('%02d', sic))
    print(wide(j, employment, job_yrs), row.names = FALSE)
    g <- gpj %>% filter(case == cs, area == a, edition %in% gva_eds)
    if (!nrow(g)) next
    cat('GVA (£m) by edition:\n'); print(wide(g %>% mutate(row = as.character(edition)), round(gva), gva_yrs), row.names = FALSE)
    cat('Jobs in', ind, ':\n'); print(wide(g %>% filter(edition == last(levels(droplevels(edition)))) %>% mutate(row = 'jobs'), jobs, gva_yrs), row.names = FALSE)
    cat('GVA per job (£k) by edition:\n'); print(wide(g %>% mutate(row = as.character(edition)), round(gva_per_job), gva_yrs), row.names = FALSE)
    cat('...as a multiple of Great Britain\'s in the same industry and edition:\n')
    print(wide(g %>% mutate(row = as.character(edition)), round(ratio, 1), gva_yrs), row.names = FALSE)
  }
  f <- fs %>% filter(case == cs, edition %in% gva_eds)
  if (nrow(f)) {
    cat('\nFiner industries at ITL2/ITL1, GVA (£m):\n')
    for (k in unique(paste(f$level, f$code))) {
      ff <- f %>% filter(paste(level, code) == k) %>% mutate(row = paste(industry, edition, sep = ' | '))
      cat(' ', ff$area_name[1], '(ITL', ff$level[1], ')\n')
      print(wide(ff %>% arrange(industry, edition), round(gva), split_yrs), row.names = FALSE)
    }
  }
}
show_case('2', 2012:2024, c('Apr 2025', 'Sep 2026'))
show_case('3-4', 2012:2024, c('Apr 2025', 'Sep 2026'))
show_case('8', c(1998, 2002, 2005, 2009:2017), c('Dec 2018', 'Dec 2019', 'May 2021'), job_yrs = 2009:2018)
show_case('13', 2010:2018, job_yrs = 2009:2018)
show_case('14', 2012:2019, c('Dec 2018', 'May 2021', 'Apr 2024', 'Sep 2026'), job_yrs = 2009:2019)
show_case('15', 2009:2024, c('Dec 2018', 'Apr 2024', 'Apr 2025', 'Sep 2026'))
show_case('18-22', 2017:2024, c('Apr 2023', 'Apr 2024', 'Apr 2025', 'Sep 2026'), job_yrs = 2015:2024)
show_case('23', 2012:2024, c('Apr 2024', 'Apr 2025', 'Sep 2026'), job_yrs = 2012:2024)
show_case('24', 2015:2024, c('Apr 2023', 'Apr 2024', 'Apr 2025', 'Sep 2026'), job_yrs = 2012:2024)
show_case('26', 2015:2024, c('Apr 2024', 'Apr 2025', 'Sep 2026'), job_yrs = 2012:2024)
