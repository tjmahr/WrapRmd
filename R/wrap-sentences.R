wrap_sentence_paragraphs <- function(string) {
  front_matter <- str_extract(
    string,
    "(?ms)\\A---[ \\t]*\\r?\\n.*?^(?:---|\\.\\.\\.)[ \\t]*(?:\\r?\\n|\\z)"
  )
  if (is.na(front_matter)) front_matter <- ""
  markdown <- substring(string, nchar(front_matter) + 1L)

  xml <- commonmark::markdown_xml(
    markdown,
    sourcepos = TRUE,
    extensions = getOption("WrapRmd.extensions", TRUE)
  )
  # Two-space indentation identifies top-level paragraphs in CommonMark's XML.
  paragraph_position <- '(?m)^  <paragraph sourcepos="([0-9]+):[0-9]+-([0-9]+):'
  positions <- str_match_all(xml, paragraph_position)[[1]]
  if (nrow(positions) == 0L) {
    return(string)
  }

  lines <- str_split(markdown, "(?<=\n)")[[1]]
  document_eol <- if (str_detect(string, fixed("\r\n"))) "\r\n" else "\n"
  starts <- as.integer(positions[, 2])
  ends <- as.integer(positions[, 3])
  gather_lines <- function(first, last) {
    if (first > last) {
      return("")
    }
    paste0(lines[seq.int(first, last)], collapse = "")
  }

  paragraphs <- Map(function(first, last) {
    text <- gather_lines(first, last)
    eol <- str_extract(text, "\\r?\\n$")
    text <- str_remove(text, "\\r?\\n$")
    wrapped <- str_rmd_wrap_one(text, .Machine$integer.max, split_sentences)
    wrapped <- str_replace_all(wrapped, fixed("\n"), document_eol)
    if (is.na(eol)) wrapped else paste0(wrapped, eol)
  }, starts, ends)
  other_blocks <- Map(gather_lines, c(1L, ends + 1L), c(starts - 1L, length(lines)))

  paste0(front_matter, str_interleave(unlist(other_blocks), unlist(paragraphs)))
}

split_sentences <- function(string, width) {
  # Let CommonMark join soft breaks before identifying sentence boundaries.
  paragraph <- md_wrap(string, width)
  if (grepl("\n", paragraph, fixed = TRUE)) {
    return(paragraph)
  }

  sentences <- stringi::stri_split_boundaries(paragraph, type = "sentence")[[1]]
  wrapped <- paste(trimws(sentences, which = "right"), collapse = "\n")

  # A sentence beginning with Markdown syntax can change the parsed document.
  if (identical(md_wrap(wrapped, width), paragraph)) wrapped else paragraph
}
