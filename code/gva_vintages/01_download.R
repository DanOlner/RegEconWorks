# STEP 1: download every published file of ONS's regional GVA (balanced) by industry, and the geography lookups
#
# The file list comes from the dataset's own version list on the ONS site, so a new edition is picked up
# automatically (it becomes 'current' and the old current file becomes the next numbered version).
# Writes:
#   local/gva_vintages/ons/<version>.xlsx        every file, about 12 MB each (gitignored)
#   local/gva_vintages/geography/*.csv           ONS lookups, local authorities to ITL 2021 and ITL 2025
#   docs/chunks/gva_vintages/outputs/ons_versions.csv   the files: version, published, replaced, correction notice
# Run from the project root:  Rscript code/gva_vintages/01_download.R
source('code/gva_vintages/functions.R')

versions <- ons_versions()
ons_download(versions)
write_output(versions %>% select(-local), 'ons_versions.csv')
cat(sprintf('%d files of the dataset, %s to %s:\n', nrow(versions), min(versions$published), max(versions$published)))
print(versions %>% transmute(version, published, replaced, file, size_mb = round(file.size(local) / 1e6, 1),
                             correction = str_trunc(correction_notice, 60)), n = Inf, width = 200)

l21 <- lookup_itl2021(); l25 <- lookup_itl2025()
cat(sprintf('\nLookups: %d local authorities to %d ITL3 (2021); %d to %d ITL3 (2025)\n',
            n_distinct(l21$lad), n_distinct(l21$itl3), n_distinct(l25$lad), n_distinct(l25$itl3)))
