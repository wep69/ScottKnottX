## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")
has_gam <- requireNamespace("mgcv", quietly = TRUE)

## ----gam-fit, eval=has_gam----------------------------------------------------
set.seed(4401)
d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:55)
d$temp <- runif(nrow(d), 15, 35)
d$biomass <- c(4, 4.25, 5.8, 7.2)[d$trt] +
  1.2 * sin((d$temp - 15) / 20 * pi) + rnorm(nrow(d), 0, .6)

m_gam <- mgcv::gam(
  biomass ~ trt + s(temp, k = 8),
  data = d,
  method = "REML"
)

