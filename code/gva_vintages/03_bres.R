# STEP 3: jobs by area and industry, from the Business Register and Employment Survey (BRES), through Nomis
#
# BRES open access (rounded) counts employment (employees plus working owners) at the workplace, by SIC 2007
# division. Two Nomis datasets: NM_172_1 for 2009-2015 and NM_189_1 for 2015-2024 (2015 is in both, as a check).
# Downloaded for:
#   local authorities: April 2019 areas for 2009-2015; April 2023 areas for 2015-2024
#   ITL3 2021 areas as Nomis builds them, to check our own build (Nomis has figures only for 2022-2024)
#   Great Britain (BRES doesn't cover Northern Ireland)
# Nomis keeps a separate series for each local authority vintage, and they differ: the April 2021 series gives
# different totals for 2015-2019 (status 'T', unexplained) and has no Scottish figures for 2023-2024. The April
# 2023 series is complete, so both ITL3 geographies are built from it, with ONS's lookups. Exceptions, flagged:
#   - 2021 areas: West Cumbria and East Cumbria can't be built from the 2023 councils, so they're reported as one
#     combined area, 'TLD11+TLD12'
#   - Highland, Argyll and Bute and North Ayrshire (2021 areas) and North Ayrshire (2025 areas) cross ITL3 borders;
#     each is put wholly in the first ITL3 the lookup lists, so those Scottish areas are slightly out
# ITL3 tables run 2015-2024. For 2009-2014 there are local authorities only (2019 areas).
# Each Nomis query is cached as a CSV in local/gva_vintages/bres/. Writes local/gva_vintages/:
#   bres_lad.parquet     local authority x SIC division x year (2019 areas 2009-2015, 2023 areas 2015-2024)
#   bres_itl3.parquet    ITL3 (2021 and 2025 areas) x ONS industry key x year, 2015-2024
#   bres_gb.parquet      Great Britain x ONS industry key x year, 2009-2024
# Run from the project root:  Rscript code/gva_vintages/03_bres.R
source('code/gva_vintages/functions.R')

div <- nomis_divisions('NM_189_1')
stopifnot(nrow(div) == 88)

queries <- bind_rows(
  tibble(dataset = 'NM_172_1', geography_type = 'TYPE434', year = 2009:2015),
  tibble(dataset = 'NM_189_1', geography_type = 'TYPE424', year = 2015:2024),
  tibble(dataset = 'NM_189_1', geography_type = 'TYPE428', year = 2022:2024),
  tibble(dataset = 'NM_172_1', geography_type = 'TYPE499', year = 2009:2015),
  tibble(dataset = 'NM_189_1', geography_type = 'TYPE499', year = 2015:2024))
t0 <- Sys.time()
bres <- pmap_dfr(queries, \(dataset, geography_type, year) get_bres(dataset, geography_type, year, div$nomis_code))
cat(sprintf('BRES: %s rows from %d queries (%.1f min)\n', format(nrow(bres), big.mark = ','), nrow(queries),
            as.numeric(Sys.time() - t0, units = 'mins')))
print(bres %>% count(dataset, geography_type, status) %>% pivot_wider(names_from = status, values_from = n))
stopifnot(all(bres$status == 'A'))

# The two datasets in 2015, Great Britain
gb_rows <- bres %>% filter(geography_type == 'TYPE499', code == 'K03000001')
gb_check <- gb_rows %>% filter(year == 2015) %>% select(dataset, sic, employment) %>%
  pivot_wider(names_from = dataset, values_from = employment)
cat(sprintf('\n2015 in both datasets, Great Britain: %s (2009-2015 dataset) and %s (2015-2024); largest difference in one division: %s\n',
            fmt(sum(gb_check$NM_172_1)), fmt(sum(gb_check$NM_189_1)), fmt(max(abs(gb_check$NM_172_1 - gb_check$NM_189_1)))))

lad <- bres %>% filter(geography_type %in% c('TYPE434', 'TYPE424')) %>%
  mutate(lad_vintage = if_else(geography_type == 'TYPE434', 2019L, 2023L)) %>%
  select(dataset, lad_vintage, year, lad = code, lad_name = name, sic, employment)
write_parquet(lad, file.path(gv_local, 'bres_lad.parquet'))

# ONS industry keys from SIC divisions
isic <- read_csv(file.path(gv_local, 'industry_sic.csv'), show_col_types = FALSE)
to_keys <- function(d, ...) d %>% inner_join(isic %>% select(industry, sic), by = 'sic', relationship = 'many-to-many') %>%
  group_by(..., industry, year) %>% summarise(employment = sum(employment, na.rm = TRUE), .groups = 'drop')

# ITL3 from the 2023 local authorities. A council area split across ITL3s goes wholly to the first listed, except
# the two Cumbrian councils in 2021 areas, which make one combined area. 'd' is local authority data on 2023 codes
build_itl3 <- function(lookup, combine = character(), d = lad %>% filter(lad_vintage == 2023L)) {
  lk <- lookup %>% group_by(lad) %>% slice(1) %>% ungroup() %>%
    mutate(itl3_name = if_else(itl3 %in% combine, paste(sort(unique(lookup$itl3_name[lookup$itl3 %in% combine])), collapse = ' + '), itl3_name),
           itl3 = if_else(itl3 %in% combine, paste(sort(combine), collapse = '+'), itl3))
  miss <- setdiff(unique(d$lad), lk$lad)
  if (length(miss)) stop('Local authorities missing from the lookup: ', paste(miss, collapse = ', '))
  d %>% inner_join(lk %>% select(lad, itl3, itl3_name), by = 'lad') %>%
    group_by(itl3, itl3_name, year, sic) %>% summarise(employment = sum(employment, na.rm = TRUE), .groups = 'drop')
}
itl3_2021 <- build_itl3(lookup_itl2021(), combine = c('TLD11', 'TLD12'))
itl3_2025 <- build_itl3(lookup_itl2025())

# Check the 2021-area build against Nomis's own ITL3 2021 figures, 2022-2024
nomis_itl3 <- bres %>% filter(geography_type == 'TYPE428') %>% select(itl3 = code, year, sic, nomis = employment)
chk <- itl3_2021 %>% inner_join(nomis_itl3, by = c('itl3', 'year', 'sic')) %>% mutate(diff = employment - nomis)
cat(sprintf('\nITL3 2021 built from local authorities against Nomis, 2022-2024: %s cells, %s differ; jobs %s against %s\n',
            fmt(nrow(chk)), fmt(sum(chk$diff != 0)), fmt(sum(chk$employment)), fmt(sum(chk$nomis))))
print(chk %>% group_by(itl3, itl3_name) %>% summarise(abs_diff = sum(abs(diff)), jobs = sum(nomis), .groups = 'drop') %>%
        filter(abs_diff > 0) %>% arrange(desc(abs_diff)) %>% head(10))

itl3 <- bind_rows(itl3_2021 %>% mutate(geography = 'ITL 2021'), itl3_2025 %>% mutate(geography = 'ITL 2025')) %>%
  to_keys(geography, itl3, itl3_name)
write_parquet(itl3, file.path(gv_local, 'bres_itl3.parquet'))

# ITL3 2021 areas for 2009-2015 too, from the older dataset (April 2019 local authorities). The 28 councils merged
# between 2019 and 2023 are mapped to their successors, so the areas are the same as the 2015-2024 build. Kept in a
# separate file because 2015 is in both: year-on-year changes should be taken within one dataset
lad19_to_23 <- tribble(
  ~lad19, ~lad,
  'E07000026', 'E06000063', 'E07000028', 'E06000063', 'E07000029', 'E06000063',   # Cumberland
  'E07000027', 'E06000064', 'E07000030', 'E06000064', 'E07000031', 'E06000064',   # Westmorland and Furness
  'E07000163', 'E06000065', 'E07000164', 'E06000065', 'E07000165', 'E06000065', 'E07000166', 'E06000065',
  'E07000167', 'E06000065', 'E07000168', 'E06000065', 'E07000169', 'E06000065',   # North Yorkshire
  'E07000150', 'E06000061', 'E07000152', 'E06000061', 'E07000153', 'E06000061', 'E07000156', 'E06000061', # North Northamptonshire
  'E07000151', 'E06000062', 'E07000154', 'E06000062', 'E07000155', 'E06000062',   # West Northamptonshire
  'E07000004', 'E06000060', 'E07000005', 'E06000060', 'E07000006', 'E06000060', 'E07000007', 'E06000060', # Buckinghamshire
  'E07000187', 'E06000066', 'E07000188', 'E06000066', 'E07000189', 'E06000066', 'E07000246', 'E06000066')  # Somerset
lad19 <- lad %>% filter(lad_vintage == 2019L) %>% left_join(lad19_to_23, by = c('lad' = 'lad19'), suffix = c('', '23')) %>%
  mutate(lad = coalesce(lad23, lad)) %>% select(-lad23) %>%
  group_by(lad, year, sic) %>% summarise(employment = sum(employment, na.rm = TRUE), .groups = 'drop')
itl3_2021_old <- build_itl3(lookup_itl2021(), combine = c('TLD11', 'TLD12'), d = lad19)
chk15 <- itl3_2021_old %>% filter(year == 2015) %>% group_by(itl3) %>% summarise(old = sum(employment)) %>%
  inner_join(itl3_2021 %>% filter(year == 2015) %>% group_by(itl3) %>% summarise(new = sum(employment)), by = 'itl3')
cat(sprintf('\nITL3 2021 from the 2009-2015 dataset: %d areas; 2015 against the 2015-2024 dataset, largest gap in an area %.1f%%\n',
            n_distinct(itl3_2021_old$itl3), 100 * max(abs(chk15$old / chk15$new - 1))))
write_parquet(itl3_2021_old %>% mutate(geography = 'ITL 2021') %>% to_keys(geography, itl3, itl3_name),
              file.path(gv_local, 'bres_itl3_2009_2015.parquet'))

# Great Britain. 2015 from the newer dataset
gb <- gb_rows %>% filter(!(dataset == 'NM_172_1' & year == 2015)) %>% select(year, sic, employment) %>% to_keys()
write_parquet(gb, file.path(gv_local, 'bres_gb.parquet'))

cat(sprintf('\nITL3 areas: %d (2021, with Cumbria combined), %d (2025). Great Britain jobs: %s (2009), %s (2015), %s (2024)\n',
            n_distinct(itl3$itl3[itl3$geography == 'ITL 2021']), n_distinct(itl3$itl3[itl3$geography == 'ITL 2025']),
            fmt(gb$employment[gb$industry == 'Total' & gb$year == 2009]), fmt(gb$employment[gb$industry == 'Total' & gb$year == 2015]),
            fmt(gb$employment[gb$industry == 'Total' & gb$year == 2024])))
