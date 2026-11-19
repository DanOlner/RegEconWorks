# STEP 9: what ONS said about its method and about how far the figures can be relied on
#
# Fetches every edition of the bulletin (and any superseded version of one), the methods pages, the Blue Book
# articles behind the national revisions the case checks found, and every distinct past version of the methods
# pages from the Wayback Machine. Turns each into paragraphs, lists what changed between versions of the same page,
# and pulls out paragraphs on a set of topics for reading. Then checks every quotation in
# code/gva_vintages/inputs/doc_quotes.csv word for word against the stored text: a quotation that isn't found
# stops the script.
#
# Writes local/gva_vintages/docs/: html/ (every page as fetched), paragraphs.parquet, topic_paragraphs.csv,
# links.csv (every ONS link on the fetched pages, to find more documents). Writes outputs/:
#   doc_register.csv     every document version: kind, edition, date, address, paragraphs
#   doc_changes.csv      paragraphs added or removed between versions of the methods pages
#   doc_quotes.csv       the quotations used in the write-up, each checked against the stored text
# Run from the project root:  Rscript code/gva_vintages/09_documents.R
source('code/gva_vintages/functions.R')
source('code/gva_vintages/functions_documents.R')

# THE DOCUMENTS----

bul_gvab <- '/economy/grossvalueaddedgva/bulletins/regionalgrossvalueaddedbalanceduk/'
bul_gdp  <- '/economy/grossdomesticproductgdp/bulletins/regionaleconomicactivitybygrossdomesticproductuk/'

# Each bulletin edition, with the edition of the dataset it went with
bulletins <- tribble(
  ~doc, ~edition, ~path,
  'bulletin', 'Dec 2017', paste0(bul_gvab, '1998to2016'),
  'bulletin', 'Dec 2018', paste0(bul_gvab, '1998to2017'),
  'bulletin', 'Dec 2019', paste0(bul_gdp, '1998to2018'),
  'bulletin', 'May 2021', paste0(bul_gdp, '1998to2019'),
  'bulletin', 'May 2022', paste0(bul_gdp, '1998to2020'),
  'bulletin', 'Apr 2023', paste0(bul_gdp, '1998to2021'),
  'bulletin', 'Apr 2024', paste0(bul_gdp, '1998to2022'),
  'bulletin', 'Apr 2025', paste0(bul_gdp, '1998to2023'),
  'bulletin', 'Sep 2026', paste0(bul_gdp, '1998to2024'))

# Methods pages and articles. 'wayback' marks pages ONS overwrites, whose past versions come from the Wayback Machine.
# A path starting 'http' is a full address outside the ONS site (two PDFs)
methods <- tribble(
  ~doc, ~path, ~wayback,
  'qmi_balanced_gva', '/economy/grossvalueaddedgva/methodologies/regionalgrossvalueaddedbalancedqmi', TRUE,
  'qmi_regional_gdp', '/economy/grossvalueaddedgva/methodologies/regionaleconomicactivitybygrossdomesticproductqmi', TRUE,
  'plan_of_actions', '/economy/grossvalueaddedgva/methodologies/planofproposedactionstoincreasethequalityandpublicvalueofregionalgrossvalueaddedstatistics', TRUE,
  'user_guide', '/economy/grossdomesticproductgdp/methodologies/subnationaleconomicactivitystatisticsuserguide', TRUE,
  'methodology_guide_2019', '/economy/regionalaccounts/grossdisposablehouseholdincome/methodologies/regionalaccountsmethodologyguidejune2019', FALSE,
  'regional_accounts_methods', '/economy/regionalaccounts/grossdisposablehouseholdincome/methodologies/regionalaccounts', FALSE,
  'modelling_and_estimation_2018', '/economy/grossvalueaddedgva/articles/analysisoftheextentofmodellingandestimationinregionalgrossvalueadded/2018-03-28', FALSE,
  'qaad_admin_data_2017', '/economy/regionalaccounts/grossdisposablehouseholdincome/methodologies/qualityassuranceofadministrativedataqaadreportforregionalgrossvalueaddedgvaoctober2017', FALSE,
  'revisions_analysis_nuts1', '/economy/regionalaccounts/grossdisposablehouseholdincome/methodologies/revisionsanalysisonregionalgrossvalueaddedfornuts1levelregions', FALSE,
  'finance_industries_2018', '/economy/grossvalueaddedgva/articles/measurementofthefinanceandinsuranceindustriesinestimatesofregionalgrossvalueadded/2018-04-09', FALSE,
  # Both PDFs have gone from their original addresses (checked 18 November 2026), so they come from the Wayback Machine
  'balanced_measure_development', wayback_url('20190430234827', 'https://consultations.ons.gov.uk/national-accounts/consultation-on-balanced-estimates-of-regional-gva/supporting_documents/Development%20of%20a%20balanced%20measure%20of%20regional%20gross%20value%20added.pdf'), FALSE,
  'osr_assessment_2017', wayback_url('20191027164541', 'https://www.statisticsauthority.gov.uk/wp-content/uploads/2017/08/Assessment-Report-335-Statistics-on-Regional-Gross-Value-Added.pdf'), FALSE,
  # The dataset's own landing page, and the small-area GVA built from the local authority figures
  'dataset_page', ons_dataset, TRUE,
  'quality_metrics_dataset_page', '/economy/grossvalueaddedgva/datasets/regionalgrossvalueaddedbalancedqualitymetrics', FALSE,
  'small_area_gva_dataset_page', '/economy/grossvalueaddedgva/datasets/uksmallareagvaestimates', FALSE,
  'small_area_gva_article_2021', '/economy/grossvalueaddedgva/articles/disaggregatingannualsubnationalgrossvalueaddedgvatolowerlevelsofgeography/1998to2020', FALSE,
  'small_area_gva_bulletin_2025', '/economy/grossvalueaddedgva/bulletins/smallareagrossvalueaddedestimatesuk/1998to2023', FALSE,
  # The national changes behind the case checks' three national revisions
  'bb2025_globalisation', '/economy/grossdomesticproductgdp/articles/bluebook2025globalisation/2025-08-19', FALSE,
  'bb2025_proposed_changes', '/economy/nationalaccounts/uksectoraccounts/articles/proposedchangestobeimplementedinbluebookandpinkbook2022/2025', FALSE,
  'bb2025_introduction', '/economy/grossdomesticproductgdp/compendium/unitedkingdomnationalaccountsthebluebook/2025/anintroductiontotheuknationalaccounts', FALSE,
  'bb2025_industrial_analysis', '/economy/grossdomesticproductgdp/compendium/unitedkingdomnationalaccountsthebluebook/2025/theindustrialanalysis', FALSE,
  'bb2023_impact', '/economy/grossdomesticproductgdp/articles/impactofbluebook2023changesongrossdomesticproduct/2023-09-01', FALSE,
  'bb2023_industrial_analysis', '/economy/grossdomesticproductgdp/compendium/unitedkingdomnationalaccountsthebluebook/2023/theindustrialanalyses', FALSE,
  'bb2024_advanced_aggregates', '/economy/grossdomesticproductgdp/articles/bluebook2024advancedaggregateestimates/2024-08-07', FALSE)

local_name <- function(doc, label, url = '') file.path(docs_html, paste0(doc, '__', label, if_else(str_detect(url, '\\.pdf$'), '.pdf', '.html')))

# FETCH: live pages----

live <- bind_rows(
  bulletins %>% mutate(label = str_replace(edition, ' ', '_'), source = 'ONS (live)', wayback = FALSE),
  methods %>% mutate(edition = NA_character_, label = 'live', source = if_else(str_starts(path, 'http'), 'PDF', 'ONS (live)'))) %>%
  mutate(url = if_else(str_starts(path, 'http'), path, paste0(ons_site, path)), local = local_name(doc, label, url))
walk2(live$url, live$local, fetch_page)

# Superseded versions of a bulletin edition are linked from it as .../previous/vN
prev_links <- map_dfr(seq_len(nrow(live)), \(i) {
  if (live$doc[i] != 'bulletin' || !file.exists(live$local[i])) return(NULL)
  l <- read_html(live$local[i]) %>% html_elements('a') %>% html_attr('href')
  l <- unique(str_remove(l[str_detect(l, fixed(paste0(live$path[i], '/previous/v')))], '^https://www\\.ons\\.gov\\.uk'))
  if (!length(l)) return(NULL)
  tibble(doc = 'bulletin', edition = live$edition[i], path = l, label = paste0(live$label[i], '_', basename(l)), source = 'ONS (previous version)',
         wayback = FALSE)
}) %>% mutate(url = paste0(ons_site, path), local = local_name(doc, label))
walk2(prev_links$url, prev_links$local, fetch_page)

# FETCH: past versions from the Wayback Machine----

captures <- cached('doc_wayback_index', {
  map_dfr(methods$path[methods$wayback], \(p) wayback_captures(paste0('www.ons.gov.uk', p)) %>% mutate(path = p))
}, depends = 'code/gva_vintages/functions_documents.R', key = paste(methods$path[methods$wayback], collapse = ' '))
wb <- captures %>% inner_join(methods %>% select(doc, path), by = 'path') %>%
  mutate(label = paste0('wb', timestamp), url = wayback_url(timestamp, original), source = 'Wayback Machine',
         local = local_name(doc, label), wayback = TRUE)
cat(sprintf('Wayback captures with distinct content: %s\n', paste(sprintf('%s %d', names(table(wb$doc)), table(wb$doc)), collapse = ', ')))
walk2(wb$url, wb$local, fetch_page)

# TEXT----

register <- bind_rows(live, prev_links, wb %>% select(doc, path, label, source, wayback, url, local, timestamp)) %>%
  filter(file.exists(local)) %>%
  mutate(doc_id = paste0(doc, '__', label))

# The date a page gives itself ('Release date', or 'Last revised' on methods pages). None for PDFs
page_date <- function(path) {
  if (str_detect(path, '\\.pdf$')) return(as.Date(NA))
  t <- html_text2(read_html(path))
  m <- str_match(t, '(?:Release date|Last revised):?\\s*\\n?\\s*([0-9]{1,2} [A-Z][a-z]+ [0-9]{4})')[, 2]
  as.Date(m, format = '%d %B %Y')
}
# A version's date: the capture date for Wayback copies; for a live methods page, the day it was fetched (it's the
# newest version, whatever its 'last revised' date says); otherwise the page's own date
register <- register %>% mutate(
  page_date = as.Date(map_dbl(local, \(f) as.numeric(page_date(f)))),
  captured = as.Date(substr(timestamp, 1, 8), '%Y%m%d'),
  version_date = case_when(!is.na(captured) ~ captured,
                           doc %in% methods$doc[methods$wayback] ~ as.Date(file.mtime(local)),
                           TRUE ~ page_date))

paras <- cached('doc_paragraphs', {
  map2_dfr(register$local, register$doc_id, \(f, id) doc_paragraphs(f) %>% mutate(doc_id = id))
}, depends = 'code/gva_vintages/functions_documents.R', key = paste(sort(register$doc_id), collapse = ' '))
paras <- paras %>% left_join(register %>% select(doc_id, doc, edition, version_date), by = 'doc_id')
write_parquet(paras, file.path(docs_dir, 'paragraphs.parquet'))

# Wayback captures that differ from the one before only in page furniture have the same text: keep the first of each
wb_text <- paras %>% filter(doc_id %in% register$doc_id[register$wayback]) %>% group_by(doc, doc_id, version_date) %>%
  summarise(text_key = rlang::hash(norm_text(text)), .groups = 'drop') %>% arrange(doc, version_date) %>%
  group_by(doc) %>% mutate(same_as_before = text_key == lag(text_key, default = '')) %>% ungroup()
register <- register %>% left_join(wb_text %>% select(doc_id, same_as_before), by = 'doc_id') %>%
  mutate(same_as_before = coalesce(same_as_before, FALSE))
reg_out <- register %>% left_join(paras %>% count(doc_id, name = 'paragraphs'), by = 'doc_id') %>%
  transmute(doc_id, doc, edition, source, version_date, page_date, text_changed = !same_as_before,
            paragraphs = coalesce(paragraphs, 0L), url) %>% arrange(doc, version_date)
write_output(reg_out, 'doc_register.csv')
cat(sprintf('\nDocuments: %d versions of %d pages fetched; %d paragraphs\n', nrow(register), n_distinct(register$doc), nrow(paras)))
print(reg_out %>% group_by(doc) %>% summarise(versions = n(), distinct_text = sum(text_changed), first = min(version_date), last = max(version_date)), n = 40)
empty <- reg_out %>% filter(paragraphs < 10)
if (nrow(empty)) { cat('\nPages with fewer than 10 paragraphs (check the reader):\n'); print(empty %>% select(doc_id, paragraphs)) }

# Every ONS link on the fetched live pages, to find more documents
links <- map_dfr(seq_len(nrow(live)), \(i) {
  if (!file.exists(live$local[i])) return(NULL)
  a <- read_html(live$local[i]) %>% html_elements('main a')
  tibble(from = live$doc[i], edition = live$edition[i], text = str_squish(html_text2(a)), href = html_attr(a, 'href'))
}) %>% filter(str_detect(href, '^/|ons\\.gov\\.uk'), str_detect(href, 'methodolog|articles|qmi|bulletins')) %>% distinct(from, edition, text, href)
write_csv(links, file.path(docs_dir, 'links.csv'))

# WHAT CHANGED BETWEEN VERSIONS----

# Methods pages: each past version (distinct text only) against the one before, ending with the live page.
# Corrected bulletins: each superseded version against the next, ending with the current one
v_orders <- register %>% mutate(v_order = case_when(
  wayback ~ as.numeric(version_date),
  doc == 'bulletin' & str_detect(label, '_v[0-9]+$') ~ as.numeric(str_extract(label, '[0-9]+$')),
  TRUE ~ Inf)) %>% select(doc_id, v_order)
to_compare <- register %>% filter((doc %in% methods$doc[methods$wayback] & !same_as_before) |
                                  (doc == 'bulletin' & edition %in% prev_links$edition))
changes <- paras %>% filter(doc_id %in% to_compare$doc_id) %>% left_join(v_orders, by = 'doc_id') %>%
  mutate(page = if_else(doc == 'bulletin', paste('bulletin', edition), doc)) %>%
  group_by(page) %>% group_modify(\(d, k) version_changes(d)) %>% ungroup() %>%
  left_join(register %>% select(doc_id, version_date), by = 'doc_id', suffix = c('.p', '')) %>%
  select(page, version = doc_id, version_date, compared_with, change, section, subsection, text)
write_output(changes, 'doc_changes.csv')
cat(sprintf('\nParagraphs added or removed between versions: %s\n', fmt(nrow(changes))))
print(changes %>% count(page, version_date, change) %>% pivot_wider(names_from = change, values_from = n, values_fill = 0), n = 80)

# TOPICS, FOR READING----

topics <- c(
  caution      = 'caution|careful|should not be|not (be )?suitable|not recommended|misleading|volatil|interpret|robust|reliab|small (area|geograph|region)|lower level|uncertain|experimental|in development',
  latest_year  = 'provisional|latest year|applying growth|supply and use balanc|projected|nowcast',
  allocation   = 'apportion|regional indicator|allocat|local unit|reporting unit|IDBR|Business Register|BRES|head office|headquarter|workplace|enterprise',
  lag          = 'lag|previous year|prior year|not available for the|carried forward|rolled forward',
  revisions    = 'revis',
  method       = 'improve|new method|methodolog|change[sd]? to|introduc|implement|refine|review of',
  pharma       = 'pharmac|medicin|globalisation|multinational|MNE|factoryless|merchanting|intellectual property',
  air          = 'air transport|airline|aviation|airport|transport',
  manufacturing= 'manufactur|aircraft|aerospace|transport equipment',
  research     = 'research and development|R&D|BERD|scientific research')
hits <- search_paragraphs(paras, topics)
write_csv(hits %>% select(topic, doc, edition, version_date, doc_id, section, subsection, text) %>% arrange(topic, doc, version_date),
          file.path(docs_dir, 'topic_paragraphs.csv'))
cat('\nParagraphs by topic (all versions):\n')
print(hits %>% count(topic) %>% arrange(desc(n)))

# QUOTATIONS----

quotes_file <- 'code/gva_vintages/inputs/doc_quotes.csv'
if (file.exists(quotes_file)) {
  quotes <- read_csv(quotes_file, show_col_types = FALSE)
  checked <- check_quotes(quotes, paras) %>%
    left_join(register %>% select(doc_id, version_date, url), by = 'doc_id')
  write_output(checked, 'doc_quotes.csv')
  cat(sprintf('\nQuotations: %d checked, %d found word for word\n', nrow(checked), sum(checked$found)))
  if (!all(checked$found)) {
    print(checked %>% filter(!found) %>% select(id, doc_id, quote))
    stop('Some quotations are not in the stored text')
  }
} else cat('\nNo quotations file yet (', quotes_file, ')\n')
