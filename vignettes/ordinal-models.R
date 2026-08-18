## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")
has_ord <- requireNamespace("ordinal", quietly = TRUE)

## ----ordinal-fit, eval=has_ord------------------------------------------------
set.seed(4301)
d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:70)
eta <- c(-1.0, -.4, .45, 1.2)[d$trt] + rlogis(nrow(d))
d$score <- ordered(cut(
  eta,
  breaks = c(-Inf, -.9, -.2, .5, 1.2, Inf),
  labels = 1:5
))

m_ord <- ordinal::clm(score ~ trt, data = d, link = "logit", Hess = TRUE)

