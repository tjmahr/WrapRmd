test_that("sentence wrapping keeps inline R and decimals together", {
  old_options <- options(WrapRmd.by_sentence = TRUE)
  on.exit(options(old_options))

  input <- 'The value is 2.5.
The result is `r paste("One. Two.")`.
This is the third sentence!'
  expect_equal(str_rmd_wrap(input, width = 10), input)
  expect_equal(
    str_rmd_wrap("First sentence. Second sentence! Is this the third?", width = 15),
    "First sentence.\nSecond sentence!\nIs this the third?"
  )
})

test_that("sentence wrapping preserves structural Markdown and hard breaks", {
  old_options <- options(WrapRmd.by_sentence = TRUE)
  on.exit(options(old_options))

  expect_equal(str_rmd_wrap("# One. Two."), "# One. Two.")
  expect_equal(str_rmd_wrap("> One. Two."), "> One. Two.")
  expect_equal(str_rmd_wrap("One.  \nTwo."), "One.  \nTwo.")
  expect_equal(
    commonmark::markdown_html(str_rmd_wrap("First sentence. # This is prose.")),
    "<p>First sentence.\n# This is prose.</p>\n"
  )
  block <- '---
title: "One. Two."

subtitle: "Three. Four."
---

```{r}
x <- 1

message("Keep this. And this.")
```

'
  expect_equal(
    str_rmd_wrap(paste0(block, "First sentence. Second sentence.")),
    paste0(block, "First sentence.\nSecond sentence.")
  )
  expect_equal(str_rmd_wrap("First. Second.\r\n"), "First.\r\nSecond.\r\n")
})
