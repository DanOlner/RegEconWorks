# Shared functions for the regional GVA editions work (gva_vintages)
# Plan: docs/chunks/gva_vintages/gva_vintages_plan.md. Every script in this folder runs from the project root.
suppressPackageStartupMessages({
  library(tidyverse)
  library(readxl)
  library(arrow)
  library(httr2)
  library(jsonlite)
})

# PATHS----

gv_local   <- 'local/gva_vintages'               # downloads and caches (local/ is gitignored)
ons_dir    <- file.path(gv_local, 'ons')         # every published file of the ONS dataset
ons_long   <- file.path(gv_local, 'ons_long')    # each file read into a long table, one Parquet file per version
geo_dir    <- file.path(gv_local, 'geography')   # ONS lookups from local authorities to ITL areas
bres_dir   <- file.path(gv_local, 'bres')        # BRES downloads from Nomis
cache_dir  <- file.path(gv_local, 'cache')
output_dir <- 'docs/chunks/gva_vintages/outputs' # tables meant for other people (committed)

# A generic user agent: no personal details go to outside services
user_agent_string <- 'RegEconWorks research script (R httr2)'


# CACHING----

# Run expr once and save the result; reuse it until any file it depends on changes. functions.R is always a
# dependency, and callers pass their own script path. options(gv.refresh = TRUE) reruns everything.
cached <- function(name, expr, depends = character(), key = NULL) {
  dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
  depends <- unique(c('code/gva_vintages/functions.R', depends))
  stamp <- paste(name, paste(tools::md5sum(depends), collapse = ''), paste(key, collapse = ' '))
  path <- file.path(cache_dir, paste0(name, '.rds'))
  if (!isTRUE(getOption('gv.refresh')) && file.exists(path)) {
    saved <- readRDS(path)
    if (identical(saved$stamp, stamp)) return(saved$value)
  }
  message('Running ', name, ' (not cached, or its code changed)')
  value <- eval(substitute(expr), envir = new.env(parent = parent.frame()))
  saveRDS(list(stamp = stamp, value = value), path)
  value
}


# ONS: THE DATASET'S PUBLISHED FILES----

ons_site <- 'https://www.ons.gov.uk'
ons_dataset <- '/economy/grossvalueaddedgva/datasets/nominalandrealregionalgrossvalueaddedbalancedbyindustry'

# ONS rate-limits quick runs of requests, so every request waits a second first and retries with a long backoff
ons_request <- function(url) {
  Sys.sleep(1)
  request(url) |>
    req_user_agent(user_agent_string) |>
    req_timeout(180) |>
    req_retry(max_tries = 6, is_transient = \(r) resp_status(r) %in% c(429, 500, 502, 503, 504),
              backoff = \(i) 20 * i)
}
ons_json <- function(path) ons_request(paste0(ons_site, path, '/data')) |> req_perform() |> resp_body_json()

# Every version of the dataset, from its own version list. Each entry's updateDate is the date that version was
# replaced, so a version was published on the date the one before it was replaced (version 1 on the dataset's
# release date). A correction notice on an entry describes the correction made in the version that replaced it.
ons_versions <- function() {
  cur <- ons_json(paste0(ons_dataset, '/current'))
  prev <- map_dfr(cur$versions, \(v) tibble(
    version = basename(v$uri), uri = v$uri,
    replaced = as.Date(substr(v$updateDate, 1, 10)),
    notice_for_next = str_squish(v$correctionNotice %||% '')))
  prev <- prev %>% arrange(as.integer(str_remove(version, 'v')))
  prev$file <- map_chr(prev$uri, \(u) ons_json(u)$downloads[[1]]$file)
  all <- bind_rows(prev, tibble(version = 'current', uri = paste0(ons_dataset, '/current'), replaced = as.Date(NA),
                                notice_for_next = '', file = cur$downloads[[1]]$file))
  all %>% mutate(
    published = c(as.Date(substr(cur$description$releaseDate, 1, 10)), head(replaced, -1)),
    correction_notice = c('', head(notice_for_next, -1)),
    url = paste0(ons_site, '/file?uri=', uri, '/', file),
    local = file.path(ons_dir, paste0(version, '.xlsx'))) %>%
    select(version, published, replaced, file, correction_notice, url, local)
}

# Download each file once. An xlsx file is a zip, so a real download starts with 'PK'
ons_download <- function(versions) {
  dir.create(ons_dir, recursive = TRUE, showWarnings = FALSE)
  for (i in seq_len(nrow(versions))) {
    f <- versions$local[i]
    if (file.exists(f) && identical(readBin(f, 'raw', 2), charToRaw('PK'))) next
    message('Downloading ', versions$version[i], ' (', versions$file[i], ')')
    ons_request(versions$url[i]) |> req_perform(path = f)
    if (!identical(readBin(f, 'raw', 2), charToRaw('PK'))) { unlink(f); stop('Not an xlsx file: ', versions$url[i]) }
  }
  invisible(versions)
}


# ONS: READING THE FILES----

# The table sheets are 'Table1' to 'Table6' in the first file and 'Table1a' to 'Table 3d' after that. Which level
# and measure a sheet holds is read from its title, not its name, because the names changed
sheet_level <- function(title) as.integer(str_match(title, '(?:NUTS|ITL) ?([123])')[, 2])
sheet_measure <- function(title) {
  t <- str_to_lower(title)
  case_when(str_detect(t, 'current price') ~ 'cp',
            str_detect(t, 'implied deflator') ~ 'deflator',
            str_detect(t, 'chained volume') & str_detect(t, 'pounds|money value') ~ 'cvm_pounds',
            str_detect(t, 'chained volume') ~ 'cvm_index',
            TRUE ~ NA_character_)
}

# Industry keys. Newer files write 'CA (10-12)'; older ones have 'CA' and a duplicate row '10-12' with the same
# description. The key is the letter code where there is one, otherwise the numeric code
ind_key <- function(code) {
  code <- str_squish(code)
  if_else(str_detect(code, '^[A-Z][A-Z-]* \\('), str_extract(code, '^[A-Z][A-Z-]*'), code)
}
is_numeric_code <- function(code) str_detect(code, '^[0-9]+(-[0-9]+)?$')

# Read one table sheet into a long table. Values stay as published; a cell that isn't a number keeps its text in
# 'flag' (for example '[u]', suppressed for low reliability)
read_ons_sheet <- function(path, sheet, version) {
  d <- suppressMessages(read_excel(path, sheet = sheet, col_names = FALSE, col_types = 'text', .name_repair = 'minimal'))
  title <- na.omit(c(d[[1]][1:3]))[1]
  hdr <- which(str_detect(d[[5]], '^(19|20)[0-9]{2}'))[1]
  if (is.na(hdr)) stop('No year header in ', path, ' ', sheet)
  # Older files put footnote markers on year headers ('20173' is 2017 with note 3): keep the first four digits
  yrs <- str_sub(str_remove_all(as.character(unlist(d[hdr, 5:ncol(d)])), '[^0-9]'), 1, 4)
  keep <- c(1:4, 4 + which(nchar(yrs) == 4))
  d <- d[(hdr + 1):nrow(d), keep]
  names(d) <- c('area_code', 'area_name', 'ind_code', 'ind_desc', yrs[nchar(yrs) == 4])
  d <- d %>% filter(!is.na(area_code), !is.na(ind_code)) %>%
    mutate(across(c(area_code, area_name, ind_code, ind_desc), str_squish))
  # Drop the old duplicate numeric rows ('10-12' beside 'CA' with the same description), keeping a record of the
  # pair: it gives the letter code's SIC range
  pairs <- d %>% distinct(ind_code, ind_desc) %>% group_by(ind_desc) %>%
    filter(n() > 1, any(is_numeric_code(ind_code)), any(!is_numeric_code(ind_code))) %>% ungroup()
  dup_codes <- pairs %>% filter(is_numeric_code(ind_code)) %>% pull(ind_code)
  d <- d %>% filter(!ind_code %in% dup_codes)
  long <- d %>% pivot_longer(-(1:4), names_to = 'year', values_to = 'raw') %>%
    mutate(value = suppressWarnings(as.numeric(raw)),
           flag = if_else(is.na(value) & !is.na(raw), raw, NA_character_),
           year = as.integer(year), industry = ind_key(ind_code),
           version = version, sheet = sheet, level = sheet_level(title), measure = sheet_measure(title),
           title = title) %>%
    select(version, sheet, title, level, measure, area_code, area_name, industry, ind_code, ind_desc, year, value, flag)
  attr(long, 'sic_pairs') <- pairs
  long
}

read_ons_file <- function(path, version) {
  sheets <- excel_sheets(path)
  sheets <- sheets[str_detect(sheets, regex('^Table ?[0-9]', ignore_case = TRUE))]
  parts <- map(sheets, \(s) read_ons_sheet(path, s, version))
  pairs <- map_dfr(parts, \(p) attr(p, 'sic_pairs')) %>% distinct()
  out <- bind_rows(parts)
  attr(out, 'sic_pairs') <- pairs
  out
}

# Every file's long table, as one Arrow dataset (the folder also holds stamp and CSV files, so list the Parquet)
open_ons <- function() open_dataset(list.files(ons_long, '\\.parquet$', full.names = TRUE))

# The SIC 2007 divisions (two-digit codes) each industry key covers. From the codes in brackets ('CA (10-12)'), the
# numeric codes themselves ('46', '49-51') and the old duplicate pairs. 68IMP (owner-occupiers' imputed rent) has
# no jobs, so no divisions
sic_range <- function(r) {
  parts <- str_split(r, ',')[[1]]
  unlist(map(parts, \(p) { ab <- as.integer(str_split(str_squish(p), '-')[[1]]); if (length(ab) == 2) ab[1]:ab[2] else ab }))
}
industry_sic <- function(codes, pairs) {
  bracketed <- tibble(code = codes) %>% filter(str_detect(code, '\\(')) %>%
    transmute(industry = ind_key(code), range = str_match(code, '\\(([0-9, -]+)\\)')[, 2])
  numeric <- tibble(industry = codes[is_numeric_code(codes)], range = codes[is_numeric_code(codes)])
  old <- pairs %>% group_by(ind_desc) %>%
    summarise(industry = ind_code[!is_numeric_code(ind_code)][1], range = ind_code[is_numeric_code(ind_code)][1]) %>%
    select(industry, range)
  special <- tribble(~industry, ~range, 'Total', '1-99', 'A-E', '1-39', 'G-T', '45-98')
  bind_rows(bracketed, numeric, old, special) %>% filter(!is.na(range)) %>% distinct() %>%
    group_by(industry) %>% slice(1) %>% ungroup() %>%
    mutate(sic = map(range, sic_range)) %>% unnest(sic) %>% select(industry, range, sic)
}


# The most detailed industries among a table's keys: those with no other key in the table covering a strict subset
# of their SIC divisions. Keys with the same divisions as another (a section that is also a single division) keep
# only the first in sort order, so each part of the economy appears once. Keys with no divisions (68IMP) drop out
leaf_keys <- function(keys, isic) {
  s <- isic %>% filter(industry %in% keys) %>% arrange(industry) %>% { split(.$sic, .$industry) }
  leaf <- map_lgl(names(s), \(i) !any(map_lgl(s[names(s) != i], \(o) all(o %in% s[[i]]) && length(o) < length(s[[i]]))))
  s <- s[leaf]
  names(s)[!duplicated(map_chr(s, \(x) paste(sort(x), collapse = ',')))]
}


# GEOGRAPHY LOOKUPS (ONS Open Geography Portal)----

arcgis_base <- 'https://services1.arcgis.com/ESMARspQHYMw9BZ9/arcgis/rest/services'
get_lookup <- function(service) {
  dir.create(geo_dir, recursive = TRUE, showWarnings = FALSE)
  dest <- file.path(geo_dir, paste0(service, '.csv'))
  if (!file.exists(dest)) {
    j <- request(paste0(arcgis_base, '/', service, '/FeatureServer/0/query')) |>
      req_url_query(where = '1=1', outFields = '*', returnGeometry = 'false', resultRecordCount = 5000, f = 'json') |>
      req_user_agent(user_agent_string) |> req_retry(max_tries = 4) |> req_perform() |> resp_body_json()
    if (isTRUE(j$exceededTransferLimit)) stop('Lookup ', service, ' has more rows than one request returns')
    write_csv(map_dfr(j$features, \(f) as_tibble(f$attributes)), dest)
  }
  read_csv(dest, show_col_types = FALSE)
}
# Local authorities (2023) to ITL 2021, and local authorities (2024, the same codes as 2023) to ITL 2025. Outside
# Scotland and Cumbria each local authority lies in one ITL3 of each. The exceptions:
#   2021 areas: Cumberland and Westmorland and Furness (formed 2023) straddle West and East Cumbria; Highland,
#               Argyll and Bute and North Ayrshire straddle Scottish ITL3s
#   2025 areas: North Ayrshire (Arran and Cumbrae are in Highlands and Islands)
# Boundaries as sf, in British National Grid, from an ONS ArcGIS service; downloaded once as GeoJSON. Ultra-generalised
# (BUC) versions are small enough for maps. ArcGIS pages at 2,000 features, more than any ITL level has
get_boundaries <- function(service, fields, layer = 0) {
  dir.create(geo_dir, recursive = TRUE, showWarnings = FALSE)
  dest <- file.path(geo_dir, paste0(service, '.geojson'))
  if (!file.exists(dest)) {
    request(paste0(arcgis_base, '/', service, '/FeatureServer/', layer, '/query')) |>
      req_url_query(where = '1=1', outFields = paste(fields, collapse = ','), outSR = 27700, f = 'geojson') |>
      req_user_agent(user_agent_string) |> req_retry(max_tries = 4) |> req_perform(path = dest)
  }
  sf::st_read(dest, quiet = TRUE) %>% sf::st_set_crs(27700)
}
itl3_2021_boundaries <- function() get_boundaries('International_Territorial_Level_3_January_2021_UK_BUC_V3_2022', c('ITL321CD', 'ITL321NM'))

lookup_itl2021 <- function() get_lookup('LAD23_LAU121_ITL321_ITL221_ITL121_UK_LU') %>%
  distinct(lad = LAD23CD, lad_name = LAD23NM, itl3 = ITL321CD, itl3_name = ITL321NM, itl2 = ITL221CD, itl2_name = ITL221NM,
           itl1 = ITL121CD)
lookup_itl2025 <- function() get_lookup('ITL125_ITL225_ITL325_LAU125_LAD24_UK_LU') %>%
  distinct(lad = LAD24CD, lad_name = LAD24NM, itl3 = ITL325CD, itl3_name = ITL325NM, itl2 = ITL225CD, itl2_name = ITL225NM,
           itl1 = ITL125CD)


# BRES FROM NOMIS----

nomis_api <- 'https://www.nomisweb.co.uk/api/v01/dataset'

# The Nomis codes for the 88 SIC 2007 divisions, from the dataset's own code list
nomis_divisions <- function(dataset = 'NM_189_1') {
  j <- request(paste0(nomis_api, '/', dataset, '/industry.def.sdmx.json')) |> req_user_agent(user_agent_string) |>
    req_retry(max_tries = 4) |> req_perform() |> resp_body_json()
  codes <- j$structure$codelists$codelist[[1]]$code
  type <- map_chr(codes, \(c) { a <- c$annotations$annotation; t <- keep(a, \(x) x$annotationtitle == 'TypeName'); if (length(t)) t[[1]]$annotationtext else '' })
  tibble(nomis_code = map_dbl(codes, 'value'), name = map_chr(codes, \(c) c$description$value), type = type) %>%
    filter(type == 'SIC 2007 division (2 digit)') %>%
    mutate(sic = as.integer(str_extract(name, '^[0-9]{2}')))
}

# BRES open access (rounded): employment (employment_status 4: employees plus working owners) by SIC division, for
# one dataset, geography type and year. Nomis returns at most 25,000 rows a request without a key, so it pages.
# Cached as a CSV per query
get_bres <- function(dataset, geography_type, year, divisions, status = 4) {
  dir.create(bres_dir, recursive = TRUE, showWarnings = FALSE)
  dest <- file.path(bres_dir, sprintf('%s_%s_%d_status%d.csv', dataset, geography_type, year, status))
  if (!file.exists(dest)) {
    pages <- list(); offset <- 0
    repeat {
      Sys.sleep(1)
      resp <- request(paste0(nomis_api, '/', dataset, '.data.csv')) |>
        req_url_query(geography = geography_type, date = year, industry = paste(format(divisions, scientific = FALSE), collapse = ','),
                      employment_status = status, measure = 1, measures = 20100,
                      select = 'date,geography_code,geography_name,industry_code,obs_value,obs_status',
                      recordoffset = offset, recordlimit = 25000) |>
        req_user_agent(user_agent_string) |> req_retry(max_tries = 5, backoff = \(i) 10 * i) |> req_timeout(300) |> req_perform()
      page <- read_csv(I(resp_body_string(resp)), show_col_types = FALSE, col_types = cols(.default = 'c'))
      pages[[length(pages) + 1]] <- page
      if (nrow(page) < 25000) break
      offset <- offset + 25000
    }
    write_csv(bind_rows(pages), dest)
  }
  read_csv(dest, show_col_types = FALSE, col_types = cols(.default = 'c')) %>%
    transmute(dataset = dataset, geography_type = geography_type, year = as.integer(DATE), code = GEOGRAPHY_CODE,
              name = GEOGRAPHY_NAME, sic = as.integer(INDUSTRY_CODE), employment = as.numeric(OBS_VALUE), status = OBS_STATUS)
}


# SMALL HELPERS----

fmt <- function(x, d = 0) ifelse(is.na(x), '', formatC(x, format = 'f', digits = d, big.mark = ','))
write_output <- function(df, name) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  write_csv(df, file.path(output_dir, name), na = '')
  invisible(df)
}
