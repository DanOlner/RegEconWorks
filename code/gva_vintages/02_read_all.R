# STEP 2: read every table of every file into one long table
#
# Each file's table sheets (ITL1/NUTS1 to ITL3/NUTS3; current prices, chained volume index and pounds, implied
# deflators) are read as published, one Parquet file per version. A file is re-read only if it, this script or
# functions.R changes. Each version is then given its edition (by the last year of data it holds) and its role:
# the first file of an edition, or a replacement of it.
# Writes:
#   local/gva_vintages/ons_long/<version>.parquet   version, sheet, level, measure, area, industry, year, value, flag
#   local/gva_vintages/industry_sic.csv             the SIC divisions each industry key covers
#   docs/chunks/gva_vintages/outputs/ons_files.csv  every file: edition, role, tables, areas, industries, years, flags
#   docs/chunks/gva_vintages/outputs/ons_notes.csv  every line of every file's Information, Notes, Notice and Correction sheets
# Run from the project root:  Rscript code/gva_vintages/02_read_all.R
source('code/gva_vintages/functions.R')
dir.create(ons_long, recursive = TRUE, showWarnings = FALSE)

versions <- read_csv(file.path(output_dir, 'ons_versions.csv'), show_col_types = FALSE) %>%
  mutate(local = file.path(ons_dir, paste0(version, '.xlsx')))
deps <- c('code/gva_vintages/functions.R', 'code/gva_vintages/02_read_all.R')
code_stamp <- paste(tools::md5sum(deps), collapse = '')

pairs_all <- list()
t0 <- Sys.time()
for (i in seq_len(nrow(versions))) {
  v <- versions$version[i]; f <- versions$local[i]
  out <- file.path(ons_long, paste0(v, '.parquet')); stamp_file <- paste0(out, '.stamp')
  stamp <- paste(code_stamp, tools::md5sum(f))
  pairs_file <- file.path(ons_long, paste0(v, '_sic_pairs.csv'))
  if (file.exists(out) && file.exists(stamp_file) && identical(readLines(stamp_file), stamp)) {
    pairs_all[[v]] <- read_csv(pairs_file, show_col_types = FALSE, col_types = cols(.default = 'c'))
    next
  }
  d <- read_ons_file(f, v)
  pairs_all[[v]] <- attr(d, 'sic_pairs')
  write_csv(pairs_all[[v]], pairs_file)
  write_parquet(d, out)
  writeLines(stamp, stamp_file)
  cat(sprintf('%-8s %9s rows (%.1f min)\n', v, format(nrow(d), big.mark = ','), as.numeric(Sys.time() - t0, units = 'mins')))
}

ons <- open_ons()

# Industry keys to SIC divisions, from every code seen in every file
codes <- ons %>% distinct(ind_code) %>% collect() %>% pull(ind_code)
isic <- industry_sic(codes, bind_rows(pairs_all) %>% distinct())
write_csv(isic, file.path(gv_local, 'industry_sic.csv'))

# What each file holds
inv <- ons %>% group_by(version, level, measure) %>%
  summarise(areas = n_distinct(area_code), industries = n_distinct(industry), first_year = min(year), last_year = max(year),
            cells = n(), flagged = sum(!is.na(flag)), .groups = 'drop') %>% collect()
last_year <- inv %>% group_by(version) %>% summarise(data_to = max(last_year))
files <- versions %>% select(version, published, replaced, correction_notice) %>% left_join(last_year, by = 'version') %>%
  arrange(published) %>% group_by(data_to) %>%
  mutate(edition = format(min(published), '%b %Y'),
         role = if_else(published == min(published), 'first', 'replacement'),
         final = published == max(published)) %>% ungroup()
inv_wide <- inv %>% mutate(tab = paste0('itl', level, '_', measure)) %>%
  group_by(version) %>%
  summarise(tables = n(), itl3_areas = max(areas[level == 3], 0L), itl3_industries = max(industries[level == 3], 0L),
            cells = sum(cells), flagged = sum(flagged), .groups = 'drop')
files <- files %>% left_join(inv_wide, by = 'version')
write_output(files, 'ons_files.csv')
write_csv(inv, file.path(gv_local, 'ons_tables.csv'))

cat('\nFiles, editions and what they hold:\n')
print(files %>% transmute(version, published, edition, role, final, data_to, tables, itl3_areas, itl3_industries,
                          cells = format(cells, big.mark = ','), flagged), n = Inf, width = 200)
cat('\nMeasures by level (cells):\n')
print(inv %>% group_by(level, measure) %>% summarise(files = n(), cells = sum(cells), .groups = 'drop'))
cat('\nFlags (non-numeric cells) by text:\n')
print(ons %>% filter(!is.na(flag)) %>% count(version, flag) %>% collect() %>% arrange(version), n = 50)
cat(sprintf('\nIndustry keys with SIC divisions: %d\n', n_distinct(isic$industry)))

# THE NOTES SHEETS----
# Every sheet that isn't a table or a map layout (Information, Notes, Notice, Correction), line by line, so the report
# can quote what ONS printed inside the files themselves: caveats, revisions policy, and the notices that came with
# a correction. Each line's cells are joined with " | ".
TEXT_SHEETS <- c('information', 'notes', 'notice', 'correction')
read_text_sheet <- function(path, sheet) {
  x <- suppressMessages(read_excel(path, sheet = sheet, col_names = FALSE, col_types = 'text', .name_repair = 'minimal'))
  if (!nrow(x)) return(tibble(line = integer(), text = character()))
  tibble(text = apply(as.matrix(x), 1, \(r) { r <- str_squish(r[!is.na(r)]); paste(r[nzchar(r)], collapse = ' | ') })) %>%
    mutate(line = row_number()) %>% filter(nzchar(text)) %>% select(line, text)
}
notes <- versions %>% select(version, local) %>%
  mutate(sheet = map(local, \(f) excel_sheets(f) %>% keep(\(s) tolower(s) %in% TEXT_SHEETS))) %>% unnest(sheet) %>%
  mutate(lines = map2(local, sheet, read_text_sheet)) %>% unnest(lines) %>%
  left_join(files %>% select(version, published, edition, role), by = 'version') %>%
  select(version, published, edition, role, sheet, line, text) %>% arrange(published, sheet, line)
write_output(notes, 'ons_notes.csv')
cat(sprintf('\nNotes sheets: %d lines from %d sheets in %d files\n', nrow(notes), n_distinct(paste(notes$version, notes$sheet)), n_distinct(notes$version)))
print(notes %>% count(edition, role, sheet) %>% pivot_wider(names_from = sheet, values_from = n), n = Inf)
