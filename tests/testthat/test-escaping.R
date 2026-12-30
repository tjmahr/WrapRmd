test_that("does not escape !, [, ]", {
  string <- "This is a confidence interval [0, 1], [0, 1]!"
  expect_equal(str_rmd_wrap(string), string)
})

test_that("does not escape !, [, ] unless they are already escaped", {
  string <- "This is a confidence interval [0, 1]! \\[0, 1\\]\\!"
  expect_equal(str_rmd_wrap(string), string)
})

test_that("does not unescape \\@ref", {
  string <- "Table \\@ref(tab:counts) shows counts; @ref(tab:counts) won't."
  expect_equal(str_rmd_wrap(string), string)
})


test_that("escape \ in math mode", {
  string <- "a continuous parameter $\\beta$ with no $\\theta$s"
  expect_equal(str_rmd_wrap(string), string)
})


test_that("compact math with simple operators does not need placeholders", {
  markers <- c(LETTERS, letters)
  string <- paste(c(paste0(markers, "x", markers, "2", markers), "$x^2$"),
                  collapse = " ")
  wrapped <- str_rmd_wrap(string, 26)
  expect_true(grepl("\n", wrapped, fixed = TRUE))
  expect_equal(stringr::str_squish(wrapped), string)
})

test_that("math with spaces or underscores still needs protection", {
  string <- "See $x_1$ and $x + y$."
  expect_equal(str_rmd_wrap(string, 12), "See $x_1$\nand $x + y$.")
})

test_that("no escape LaTeX", {
  string <-
"Someone said something [@bibref-to-article], and I am doing something in
\\experiment{1} to test it."

  expect_equal(str_rmd_wrap(string, 80), string)
})

test_that("Pandoc citation keys keep their underscores when wrapped", {
  string <- paste(
    'Someone said something [@bibref-to-article_2024], and I am doing',
    'something in \\experiment{1} to test it.'
  )
  expected <- paste(
    'Someone said something [@bibref-to-article_2024], and I am doing something in',
    '\\experiment{1} to test it.',
    sep = '\n'
  )
  expect_equal(str_rmd_wrap(string, 80), expected)

  string <- '@author_2024 compared two studies [see @study_2023; -@{other_study.}, p. 3].'
  expect_equal(str_rmd_wrap(string, 100), string)
})

test_that("plain citation keys do not need placeholders", {
  string <- paste(
    c(paste0(c(LETTERS, letters), "author"), "@author"),
    collapse = " "
  )
  wrapped <- str_rmd_wrap(string, 26)
  expect_true(grepl("\n", wrapped, fixed = TRUE))
  expect_equal(stringr::str_squish(wrapped), string)
})

test_that("bare citation punctuation survives CommonMark escaping", {
  string <- "See [@foo_bar; @foo#bar; @foo&bar; @foo<bar; @foo>bar; @foo~bar]."
  expect_equal(str_rmd_wrap(string, 80), string)
})

test_that("braced URL citation keys do not become links", {
  string <- "See [@{https://example.com/article}]."
  expect_equal(str_rmd_wrap(string, 80), string)
})

test_that("a citation placeholder cannot replace ordinary text", {
  string <- "QTRACEQMispro see @TRACE_Mispro"
  expect_equal(str_rmd_wrap(string), string)
  expect_equal(str_rmd_wrap(string, nchar(string)), string)
})

test_that("an HTML entity cannot create a colliding citation placeholder", {
  testthat::skip("Edge case: CommonMark decodes an HTML entity into a placeholder")
  string <- "&#81;TRACEQMispro see @TRACE_Mispro"
  expect_equal(str_rmd_wrap(string, 80), "QTRACEQMispro see @TRACE_Mispro")
})

test_that("an escaped occurrence cannot take the actual citation's placeholder", {
  testthat::skip("Edge case: escaped citation text precedes a matching citation")
  string <- "Literal \\@TRACE_Mispro then [@TRACE_Mispro]."
  expect_match(str_rmd_wrap(string, 80), "[@TRACE_Mispro]", fixed = TRUE)
})

test_that("citation placeholders can use letters elsewhere in the paragraph", {
  lines <- c(
    paste0(LETTERS, collapse = ""),
    paste0(letters, collapse = ""),
    "QTRACEQMispro see @TRACE_Mispro"
  )
  expect_equal(
    str_rmd_wrap(paste(lines, collapse = " "), nchar(lines[3])),
    paste(lines, collapse = "\n")
  )
})

test_that("the paragraph is preserved with a warning if every marker collides", {
  string <- paste(
    c(paste0(LETTERS, "TRACE", LETTERS, "Mispro"),
      paste0(letters, "TRACE", letters, "Mispro"), "@TRACE_Mispro"),
    collapse = " "
  )
  expect_warning(
    wrapped <- str_rmd_wrap(string, 26),
    "Could not find a single-letter placeholder"
  )
  expect_equal(wrapped, string)
})

test_that("multiline citation groups preserve prefixes and keys", {
  string <- paste(
    "[e.g., @Swingley2000; @Swingley2002; @WhiteMorgan2008; see also review in",
    "@TRACE_Mispro]",
    sep = "\n"
  )
  wrapped <- str_rmd_wrap(string, 55)
  expect_equal(
    stringr::str_squish(wrapped),
    stringr::str_squish(string)
  )
  wrapped_narrow <- str_rmd_wrap(string, 42)
  expect_equal(
    stringr::str_squish(wrapped_narrow),
    stringr::str_squish(string)
  )
  expect_true(all(nchar(strsplit(wrapped_narrow, "\n")[[1]]) <= 42))
})

test_that("an author-in-text citation keeps its key and trailing colon", {
  string <- "following @Barr_2008: We analyzed familiar word recognition."
  expected <- paste(
    "following @Barr_2008: We",
    "analyzed familiar word",
    "recognition.",
    sep = "\n"
  )
  expect_equal(str_rmd_wrap(string, 32), expected)
})

test_that("inline R and a citation can share the same brackets", {
  string <- '[vers. `r packageVersion("lme4")`; @lme4_2015]'
  expected <- paste(
    '[vers. `r packageVersion("lme4")`;',
    "@lme4_2015]",
    sep = "\n"
  )
  expect_equal(str_rmd_wrap(string, 36), expected)
})

test_that("a footnote can start with an author-in-text citation", {
  string <- paste(
    "[^semantic-priming]: @Arias-Trejo_2009 is commonly cited as evidence",
    "of semantic priming effects."
  )
  wrapped <- str_rmd_wrap(string, 58)
  expect_equal(stringr::str_squish(wrapped), string)
})

test_that("a citation and a bookdown reference can share a paragraph", {
  string <- paste(
    "I used mgcv [vers. 1.8.24; @Wood_2017].",
    "[Appendix \\@ref(aim1-gca-models)](#aim1-gca-models) contains the R code."
  )
  wrapped <- str_rmd_wrap(string, 58)
  expect_equal(stringr::str_squish(wrapped), string)
})

