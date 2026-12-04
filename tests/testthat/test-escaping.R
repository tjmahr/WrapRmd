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


