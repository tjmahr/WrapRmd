# Sample paragraph for trying str_rmd_wrap() interactively.
.string <- paste(
  "Following @Barr2008, we examined how children recognize familiar words",
  "in a longitudinal study [e.g., @Swingley2000; see also @TRACE_Mispro].",
  "Children completed a vocabulary assessment [MBCDI; @MBCDI] and an",
  "eye-tracking task described in [Chapter \\@ref(aim1-method)](#aim1-method).",
  'We fit the model with lme4 [vers. `r packageVersion("lme4")`; @lme4].',
  "The model compared $x^2$ with $x_1 + x_2$ and reported a confidence",
  "interval of [0, 1]. The analysis also cites an online reference",
  "[@{https://example.com/bib?name=foobar&date=2000}, p. 33]."
)
