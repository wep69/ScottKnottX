## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")
has_gee <- requireNamespace("geepack", quietly = TRUE)

## ----gee-fit, eval=has_gee----------------------------------------------------
set.seed(4101)
id <- factor(1:40)
trt_id <- factor(rep(LETTERS[1:4], length.out = 40))
d <- expand.grid(time = 1:5, id = id)
d <- d[order(d$id, d$time), ]
d$trt <- trt_id[as.integer(d$id)]
u <- rnorm(40, 0, 0.6)
d$yield <- 8 + c(0, 0.2, 1.5, 3.0)[d$trt] +
  0.35 * d$time + u[d$id] + rnorm(nrow(d), 0, 0.8)

m_gee <- geepack::geeglm(
  yield ~ trt * time,
  id = id,
  data = d,
  family = gaussian(),
  corstr = "ar1"
)

