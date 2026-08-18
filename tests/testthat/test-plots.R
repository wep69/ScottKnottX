test_that("SK_plot returns editable ggplot", {
  skip_if_not_installed("ggplot2")
  set.seed(5)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rpois(nrow(d), c(3, 4, 8, 9)[d$trt])
  z <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 12)
  p <- SK_plot(z)
  expect_s3_class(p, "ggplot")
})
