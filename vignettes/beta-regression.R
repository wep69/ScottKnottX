## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")
has_beta <- requireNamespace("betareg", quietly = TRUE)

## ----beta-fit, eval=has_beta--------------------------------------------------
set.seed(4201)
d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:45)
mu <- c(.22, .27, .54, .78)[d$trt]
phi <- c(18, 35, 14, 45)[d$trt]
d$prop <- rbeta(nrow(d), mu * phi, (1 - mu) * phi)

m_beta <- betareg::betareg(prop ~ trt | trt, data = d)

