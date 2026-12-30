#' WrapRmd
#'
#' Provides an RStudio addin for wrapping paragraphs in an RMarkdown document
#' without inserting linebreaks into spans of inline R code.
#'
#' @name WrapRmd
#' @import stringr
"_PACKAGE"


#' Wrap text but don't insert lines breaks into inline R code
#'
#' Call this addin to wrap paragraphs in an R Markdown document.
#'
#' The maximum line width can be set via `options(WrapRmd.width)`.
#' Further fine tuning can be done via options `WrapRmd.smart` and
#' `WrapRmd.extensions`, which are passed down to
#' [commonmark::markdown_commonmark()].
#' @md
#' @export
wrap_rmd_addin <- function() {
  context <- rstudioapi::getActiveDocumentContext()
  selection <- context$selection
  text <- unlist(selection)["text"]
  rstudioapi::insertText(str_rmd_wrap(text))
}


#' Wrap text but don't insert lines breaks into inline R code
#'
#' @param string a string to wrap
#' @param width desired line width. Defaults to \code{options("WrapRmd.width")}.
#' @return a wrapped copy of the string
#'
#' @details This function finds all inline R code spans in a string, replaces
#'   all non-word characters in the R spans with `"Q"`s, re-wraps the
#'   string, and restores the original inline R spans.
#'
#'   This function preserves blank lines between paragraphs, YAML front matter,
#'   and code blocks. It also preserves lists and block quotes that contain
#'   code blocks so their nesting stays intact.
#' @export
str_rmd_wrap <- function(string, width = getOption("WrapRmd.width", 80)) {
  lines <- str_split(string, "(?<=\\n)")[[1]]
  yaml_end <- yaml_front_matter_end(lines)

  # Map CommonMark source positions back to the original lines.
  markdown <- paste0(lines[seq_along(lines) > yaml_end], collapse = "")
  xml <- commonmark::markdown_xml(
    markdown,
    sourcepos = TRUE,
    extensions = getOption("WrapRmd.extensions", TRUE)
  )
  # The XML renderer indents top-level blocks with two spaces.
  nodes <- str_split(xml, "\\n(?=  <[[:alpha:]])")[[1]]
  nodes_with_code <- nodes[str_detect(nodes, "(^|\\n) +<code_block sourcepos=")]
  code_blocks <- str_match(
    nodes_with_code,
    '^  <[^ >]+ sourcepos="([0-9]+):[0-9]+-([0-9]+):[0-9]+"'
  )
  starts <- as.integer(code_blocks[, 2]) + yaml_end
  ends <- as.integer(code_blocks[, 3]) + yaml_end
  if (yaml_end > 0L) {
    starts <- c(1L, starts)
    ends <- c(yaml_end, ends)
  }

  prose <- Map(
    function(first, last) {
      if (first > last) return("")
      str_rmd_wrap_paragraphs(paste0(lines[seq.int(first, last)], collapse = ""), width)
    },
    c(1L, ends + 1L),
    c(starts - 1L, length(lines))
  )
  blocks <- Map(
    function(first, last) paste0(lines[seq.int(first, last)], collapse = ""),
    starts,
    ends
  )
  str_interleave(unlist(prose), unlist(blocks))
}


yaml_front_matter_end <- function(lines) {
  first <- match(TRUE, nzchar(trimws(lines)), nomatch = 0L)
  if (first == 0L || !str_detect(lines[first], "^---[ \\t]*\\r?\\n?$")) {
    return(0L)
  }

  delimiters <- str_detect(lines, "^(---|\\.\\.\\.)[ \\t]*\\r?\\n?$")
  end <- which(delimiters & seq_along(lines) > first)
  if (length(end) == 0L) return(0L)
  end[1]
}


str_rmd_wrap_paragraphs <- function(string, width) {
  # Assume paragraphs are separated by [newline][optional spaces][newline].
  re_paragraph_sep <- "(\\n\\s*\\n)"

  # Need to preserve blank lines at start and end
  re_blanks_at_start <- "(^\\s*\\n)"
  re_blanks_at_close <- "(\\s*\\n$)"

  re_start_or_sep_or_close <- paste(
    re_blanks_at_start,
    re_paragraph_sep,
    re_blanks_at_close,
    sep = "|"
  )

  # Find paragraph separations
  paragraph_seps <- string %>%
    str_extract_all(re_start_or_sep_or_close) %>%
    unlist()

  # Split at those points to get paragraphs.
  paragraphs <- string %>%
    str_split(re_start_or_sep_or_close) %>%
    unlist() %>%
    unname()

  # Wrap each paragraph.
  paragraphs <- Map(function(...) str_rmd_wrap_one(..., width), paragraphs) %>%
    unlist() %>%
    unname()

  str_interleave(paragraphs, paragraph_seps)
}


# Interleave two vectors of strings
str_interleave <- function(strings, interleaves) {
  if (length(strings) == 1) return(strings)
  stopifnot(length(strings) - length(interleaves) == 1)

  # Pop the first string off. Concatenate pairs of interleaves and strings.
  start <- utils::head(strings, 1)
  left <- utils::tail(strings, -1)
  body <- paste0(interleaves, left, collapse = "")

  # Reattach head
  paste0(start, body)
}


str_rmd_wrap_one <- function(string, width) {
  output <- string

  # Patterns to protect from line breaks
  re_inline_code <- "(`r)( )([^`]+`)"
  re_inline_math <- "((?!=[$])[$][^$]+[$])"
  re_cross_references <- "(\\w+\\\\ \\\\@ref\\(.*?\\))"
  # Pandoc citation keys. User's guide says:
  #    Unless a citation key starts with a letter, digit, or _, and contains
  #    only alphanumerics and single internal punctuation characters
  #    (:.#$%&-+?<>~/), it must be surrounded by curly braces, which are not
  #    considered part of the key.

  # The extra `ref(` bit avoids `@ref(` cross references
  citation_start <- "(?<![\\w\\\\])@(?!ref\\()"
  braced_key <- "\\{[^{}\\r\\n]+\\}"
  bare_key <- "[[:alnum:]_]+(?:[:.#$%&+?<>~/-][[:alnum:]_]+)*"

  re_citations <- paste0(
    citation_start,
    "(?:", braced_key, "|", bare_key, ")"
  )

  # Locate non-overlapping protected spans.
  protected <- c(
    re_inline_code, re_inline_math, re_cross_references, re_citations
  )
  wrap_ignore <- str_extract_all(string, paste(protected, collapse = "|"))[[1]]

  # Don't protect citations that don't have an escapable character.
  bare_citation <- str_detect(wrap_ignore, "^@(?!\\{)")
  safe_bare <- bare_citation & !str_detect(wrap_ignore, "[_#&<>~]")
  safe_braced <- str_detect(wrap_ignore, "^@\\{[[:alnum:].-]+\\}$")

  # Don't protect math that doesn't uses spaces.
  safe_math <- str_detect(wrap_ignore, "^\\$[[:alnum:]+^=]+\\$$")
  wrap_ignore <- wrap_ignore[!(safe_bare | safe_braced | safe_math)]

  # Just wrap if no substrings need to be protected
  if (length(wrap_ignore) == 0) {
    return(md_wrap(string, width))
  }

  # Turn protected spans into words of the same length.
  re_nonword <- "\\W|_"
  spaceless_wrap_ignore <- str_replace_all(wrap_ignore, re_nonword, "Q")

  # If a placeholder with Q's dropped in is in the text, try other letters
  if (any(str_detect(string, fixed(spaceless_wrap_ignore)))) {
    markers <- setdiff(c(LETTERS, letters), "Q")
    for (marker in markers) {
      spaceless_wrap_ignore <- str_replace_all(wrap_ignore, re_nonword, marker)
      if (!any(str_detect(string, fixed(spaceless_wrap_ignore)))) {
        break
      }
    }
    if (any(str_detect(string, fixed(spaceless_wrap_ignore)))) {
      warning(
        "Could not find a single-letter placeholder. Leaving this paragraph unchanged.",
        call. = FALSE
      )
      return(string)
    }
  }

  for (i in seq_along(wrap_ignore)) {
    output <- str_replace(
      string = output,
      pattern = coll(wrap_ignore[i]),
      replacement = spaceless_wrap_ignore[i]
    )
  }

  # Wrap the text now that the strings are protected
  output <- md_wrap(output, width)

  # Put original versions of protected strings back in
  for (i in seq_along(wrap_ignore)) {
    output <- stringi::stri_replace_first_coll(
      str = output,
      pattern = md_wrap(spaceless_wrap_ignore[i], width),
      replacement = wrap_ignore[i]
    )
  }

  output
}


md_wrap <- function(
  string,
  width,
  hardbreaks = FALSE,
  smart = getOption("WrapRmd.smart", FALSE),
  normalize = FALSE,
  extensions = getOption("WrapRmd.extensions", TRUE)
) {
  raw_string <- string

  wrapped <- string %>%
    commonmark::markdown_commonmark(
      hardbreaks = hardbreaks,
      extensions = extensions,
      normalize = normalize,
      smart = smart,
      width = width
    ) %>%
    str_replace("\\n$", "")

  wrapped %>%
    unescape(raw_string, stringr::fixed("[")) %>%
    unescape(raw_string, stringr::fixed("]")) %>%
    unescape(raw_string, stringr::fixed("!")) %>%
    unescape_latex_words(raw_string) %>%
    restore_escape(raw_string, "\\@ref")
}

restore_escape <- function(string, raw_string, target) {
  # Find any instances of the unescaped form in the text
  location_in_raw <- str_locate_all(raw_string, unesc(target))[[1]] %>%
    as.data.frame()

  # Check each use of see if it was escaped in the raw string
  for (i in seq_along(location_in_raw$start)) {
    char_loc <- location_in_raw$start[[i]]
    char_end <- location_in_raw$end[[i]]
    escaped <- substr(raw_string, char_loc - 1, char_end) == target
    location_in_raw$escaped[[i]] <- escaped
  }

  # Find the target in the wrapped string
  location_in_wrapped <- str_locate_all(string, unesc(target))[[1]] %>%
    as.data.frame()

  # Check for corruptions in the wrapped text
  for (i in seq_along(location_in_wrapped[, 1])) {
    char_loc <- location_in_wrapped$start[[i]]
    char_end <- location_in_wrapped$end[[i]]
    escaped_in_wrapped <- substr(string, char_loc - 1, char_end) == target
    escaped_in_raw <- location_in_raw$escaped[[i]]

    # If escape removed, add it and update target locations
    if (!escaped_in_wrapped & escaped_in_raw) {
      str_sub(string, char_loc, char_end) <- target
      location_in_wrapped <- str_locate_all(string, unesc(target))[[1]] %>%
        as.data.frame()
    }
  }

  string
}

unescape_latex_words <- function(string, raw_string) {
  latex_words <- raw_string %>%
    stringr::str_extract_all("\\\\[A-Za-z]+\\{") %>%
    unlist() %>%
    unique()

  for (word in latex_words) {
    string <- unescape(string, raw_string, fixed(word))
  }
  string

}

unescape <- function(string, raw_string, target) {
  esc_target <- if (inherits(target, "stringr_fixed")) {
    target
  } else {
    esc(target)
  }

  # Find the target in the original string
  location_in_raw <- raw_string %>%
    str_locate_all(esc_target) %>%
    getElement(1) %>%
    as.data.frame()

  # Check each use of target to see if it was escaped in the raw string
  for (i in seq_along(location_in_raw$start)) {
    char_loc <- location_in_raw$start[[i]]
    char_loc_end <- location_in_raw$end[[i]]
    escaped <- substr(raw_string, char_loc - 1, char_loc_end) == esc(esc_target)
    location_in_raw$escaped[[i]] <- escaped
  }

  # Find the target in the wrapped string
  location_in_wrapped <- str_locate_all(string, esc_target)[[1]]

  # Check for escapes in the wrapped text
  for (i in seq_along(location_in_wrapped[, 1])) {
    char_loc <- location_in_wrapped[i, 1]
    char_loc_end <- location_in_wrapped[i, 2]

    escaped_in_wrapped <- substr(string, char_loc - 1, char_loc_end) == esc(esc_target)
    escaped_in_raw <- location_in_raw$escaped[[i]]

    # If an escape was added, remove it and update target locations
    if (escaped_in_wrapped & !escaped_in_raw) {
      str_sub(string, char_loc - 1, char_loc_end) <- target
      location_in_wrapped <- str_locate_all(string, esc_target)[[1]]
    }
  }

  string
}


esc <- function(x) {
  paste0("\\", x)
}

unesc <- function(x) {
  str_replace(x, "^\\\\", "")
}
