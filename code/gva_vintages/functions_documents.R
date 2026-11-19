# Functions for the documents step (09_documents.R): ONS bulletins, methods pages and their past versions from the
# Wayback Machine, turned into paragraphs, compared version by version, searched, and used to check quotations.
# Sourced after functions.R.
suppressPackageStartupMessages({
  library(rvest)
  library(xml2)
})

docs_dir <- file.path(gv_local, 'docs')          # every page as fetched (HTML), one file per document version
docs_html <- file.path(docs_dir, 'html')

wayback <- 'https://web.archive.org'

# FETCHING----

# Every distinct capture of a page in the Wayback Machine. The index is asked for both http and https forms (the
# url is given without its scheme), successful captures only, with captures whose content didn't change since the
# one before collapsed together. Distinct content can still be distinct only in page furniture: the text comparison
# later drops those
wayback_captures <- function(url) {
  bare <- str_remove(url, '^https?://')
  Sys.sleep(2)
  j <- request(paste0(wayback, '/cdx/search/cdx')) |>
    req_url_query(url = bare, output = 'json', fl = 'timestamp,original,statuscode,digest', `filter` = 'statuscode:200',
                  collapse = 'digest') |>
    req_user_agent(user_agent_string) |> req_timeout(120) |>
    req_retry(max_tries = 5, backoff = \(i) 15 * i) |> req_perform() |> resp_body_json()
  if (length(j) < 2) return(tibble(timestamp = character(), original = character(), digest = character()))
  map_dfr(j[-1], \(r) tibble(timestamp = r[[1]], original = r[[2]], digest = r[[4]])) %>%
    distinct(digest, .keep_all = TRUE) %>% arrange(timestamp)
}

# The raw capture, without the Wayback Machine's toolbar ('id_' after the timestamp)
wayback_url <- function(timestamp, original) paste0(wayback, '/web/', timestamp, 'id_/', original)

# Download a page once. ONS pages go through ons_request (paced, retried on rate limits); others are paced too.
# A Cloudflare rate-limit page is short and says 'error code: 1015', so it's treated as a failure, not stored
fetch_page <- function(url, dest) {
  if (file.exists(dest) && file.size(dest) > 2000) return(invisible(dest))
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  req <- if (str_detect(url, '^https://www\\.ons\\.gov\\.uk')) ons_request(url) else {
    Sys.sleep(2)
    request(url) |> req_user_agent(user_agent_string) |> req_timeout(180) |>
      req_retry(max_tries = 6, is_transient = \(r) resp_status(r) %in% c(429, 500, 502, 503, 504), backoff = \(i) 20 * i)
  }
  resp <- req |> req_error(is_error = \(r) FALSE) |> req_perform()
  body <- resp_body_raw(resp)
  if (resp_status(resp) != 200 || length(body) < 2000) {
    warning('Not fetched (status ', resp_status(resp), ', ', length(body), ' bytes): ', url, call. = FALSE)
    return(invisible(NA_character_))
  }
  if (str_detect(dest, '\\.pdf$') && !identical(body[1:4], charToRaw('%PDF'))) {
    warning('Not a PDF: ', url, call. = FALSE)
    return(invisible(NA_character_))
  }
  writeBin(body, dest)
  invisible(dest)
}

# TEXT----

# A page's text as paragraphs, in order, each with the section (h2) and subsection (h3) it sits under. Takes the
# page's <main> element (ONS pages since 2016 have one), else the body. Tables, scripts and navigation are left out.
# Lines that are only page furniture ('Back to table of contents', the contents list) are dropped
page_paragraphs <- function(path) {
  h <- read_html(path)
  root <- html_element(h, 'main')
  if (is.na(root)) root <- html_element(h, 'body')
  xml_remove(xml_find_all(root, './/script | .//style | .//nav | .//table | .//footer | .//*[contains(@class, "wm-ipp")]'))
  # Contact details (a name linked to an email address, beside 'Contact:') aren't content
  xml_remove(xml_find_all(root, paste('.//address | .//*[contains(@class, "contact")]',
                                      '| .//*[self::dd or self::div or self::span][.//a[starts-with(@href, "mailto:")]][not(.//p)][string-length(normalize-space()) < 100]')))
  # Text blocks: headings, paragraphs, list items and definition lists, plus any div holding only text (dataset pages
  # put their description in one)
  nodes <- xml_find_all(root, paste('.//h1 | .//h2 | .//h3 | .//h4 | .//p | .//li[not(.//p)] | .//dt | .//dd',
                                    '| .//div[not(.//div | .//p | .//li | .//h1 | .//h2 | .//h3 | .//h4 | .//ul | .//ol | .//dl)][normalize-space()]'))
  if (!length(nodes)) return(tibble(para = integer(), section = character(), subsection = character(), tag = character(), text = character()))
  d <- tibble(tag = xml_name(nodes), text = str_squish(html_text2(nodes))) %>%
    filter(text != '') %>%
    mutate(section = if_else(tag %in% c('h1', 'h2'), text, NA_character_),
           subsection = if_else(tag == 'h3', text, NA_character_)) %>%
    fill(section) %>%
    group_by(section) %>% fill(subsection) %>% ungroup() %>%
    filter(!section %in% c('Table of contents', 'Contents'),
           !str_detect(text, regex('^(back to table of contents|print this|download as pdf|view all data used|embed code|embed this interactive|this is the latest release|view previous releases|contact:?$|release date:?$|next release:?$|cookies)', ignore_case = TRUE)),
           # Contact lines (names, email addresses, phone numbers) are page furniture too
           !(nchar(text) < 150 & str_detect(text, regex('^contact:|@ons\\.gov\\.uk|telephone|\\+44', ignore_case = TRUE)))) %>%
    distinct(section, subsection, text, .keep_all = TRUE) %>%
    mutate(para = row_number()) %>%
    select(para, section, subsection, tag, text)
  d
}

# A PDF's text as paragraphs (blocks separated by blank lines, from pdftotext), with page numbers standing in for
# sections. Needs poppler's pdftotext on the path
pdf_paragraphs <- function(path) {
  pages <- system2('pdftotext', c('-enc', 'UTF-8', shQuote(path), '-'), stdout = TRUE) %>% paste(collapse = '\n') %>%
    str_split('\f') %>% unlist()
  map_dfr(seq_along(pages), \(i) tibble(section = paste('Page', i), text = str_squish(unlist(str_split(pages[i], '\n\\s*\n'))))) %>%
    filter(nchar(text) > 1, !str_detect(text, '^[0-9]+$')) %>%
    mutate(para = row_number(), subsection = NA_character_, tag = 'p') %>%
    select(para, section, subsection, tag, text)
}
doc_paragraphs <- function(path) if (str_detect(path, '\\.pdf$')) pdf_paragraphs(path) else page_paragraphs(path)

# Text for matching: whitespace squeezed, typographic quotes and dashes made plain, lower case
norm_text <- function(x) x %>% str_replace_all('[‘’‚′]', "'") %>% str_replace_all('[“”„″]', '"') %>%
  str_replace_all('[‐‑–—−]', '-') %>% str_replace_all(' ', ' ') %>% str_squish() %>% str_to_lower()

# COMPARING VERSIONS----

# For the versions of one page, in the order given by v_order: the paragraphs each version added and removed
# against the one before. Paragraphs are compared whole, after norm_text, so a reworded paragraph shows as one
# removed and one added. The first version is the baseline and isn't listed
version_changes <- function(paras) {
  vs <- paras %>% distinct(doc_id, v_order) %>% arrange(v_order)
  out <- list()
  for (i in seq_len(nrow(vs))[-1]) {
    prev_p <- paras %>% filter(doc_id == vs$doc_id[i - 1]); p <- paras %>% filter(doc_id == vs$doc_id[i])
    prev <- unique(norm_text(prev_p$text)); cur <- unique(norm_text(p$text))
    out[[i]] <- bind_rows(
      p %>% filter(norm_text(text) %in% setdiff(cur, prev)) %>% mutate(change = 'added'),
      prev_p %>% filter(norm_text(text) %in% setdiff(prev, cur)) %>% mutate(change = 'removed') %>%
        mutate(doc_id = vs$doc_id[i], v_order = vs$v_order[i])) %>%
      mutate(compared_with = vs$doc_id[i - 1])
  }
  bind_rows(out)
}

# SEARCHING----

# Every paragraph matching any of a set of named patterns (case ignored), one row per paragraph and topic
search_paragraphs <- function(paras, topics) {
  imap_dfr(topics, \(pattern, topic) paras %>% filter(str_detect(text, regex(pattern, ignore_case = TRUE))) %>% mutate(topic = topic))
}

# CHECKING QUOTATIONS----

# Each quotation must appear word for word in the stored text of the document it cites (after norm_text, so only
# spacing, quote marks, dashes and case may differ). Returns the quotations with 'found' and the section it was found in
check_quotes <- function(quotes, paras) {
  quotes %>% mutate(qn = norm_text(quote)) %>%
    left_join(paras %>% mutate(tn = norm_text(text)) %>% select(doc_id, section, tn), by = 'doc_id', relationship = 'many-to-many') %>%
    group_by(across(c(names(quotes)))) %>%
    summarise(found = any(!is.na(tn) & str_detect(tn, fixed(first(qn)))),
              found_in = paste(unique(section[!is.na(tn) & str_detect(tn, fixed(first(qn)))]), collapse = '; '),
              .groups = 'drop')
}
