test_that("wrapping preserves YAML front matter and R code chunks", {
  yaml <- paste(
    "---",
    'title: "An intentionally long title that must not be wrapped"',
    "output:",
    "  html_document: default",
    "...",
    sep = "\n"
  )
  chunk <- paste(
    "```{r test, echo=FALSE}",
    '  layout(yaxis2 = list(title = "Keep code lines intact"))',
    "",
    "  result <- 1",
    "```",
    sep = "\n"
  )
  prose <- "This line of prose may wrap around the untouched code and metadata."
  input <- paste(yaml, prose, chunk, prose, sep = "\n\n")
  wrapped <- str_rmd_wrap(prose, width = 30)

  expect_identical(
    str_rmd_wrap(input, width = 30),
    paste(yaml, wrapped, chunk, wrapped, sep = "\n\n")
  )
})

test_that("wrapping preserves block quote fences and their original line endings", {
  code <- paste(
    "> ~~~~ example",
    ">   one unusually long code line",
    "> ~~~",
    ">   another unusually long code line",
    "> ~~~~",
    "",
    sep = "\r\n"
  )
  prose <- "An ordinary paragraph should still get wrapped."

  expect_identical(
    str_rmd_wrap(paste0(code, "\n", prose), width = 20),
    paste0(code, "\n", str_rmd_wrap(prose, width = 20))
  )
})

test_that("wrapping preserves the nesting of a fenced block in a list", {
  list_item <- paste(
    "- An example with a fenced block",
    "",
    "  ~~~{r}",
    "  result <- 1",
    "  ~~~",
    "",
    "  This paragraph belongs to the list item.",
    sep = "\n"
  )
  prose <- "This paragraph outside the list should wrap normally."

  expect_identical(
    str_rmd_wrap(paste(list_item, prose, sep = "\n\n"), width = 20),
    paste(list_item, str_rmd_wrap(prose, width = 20), sep = "\n\n")
  )
})
