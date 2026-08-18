test_that("constraint-based bootstrap runs for GLM without collapsing levels", {
  set.seed(1101)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:20)
  d$y <- rpois(nrow(d), c(3, 3.2, 7, 11)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  z <- SK(m, which = "trt", engine = "bootstrap", B = 99,
          averaging.scale = "model", inference.scale = "model",
          preflight = "none", seed = 111)
  expect_s3_class(z, "SK.generalized")
  expect_true(all(z$stat$Engine == "bootstrap"))
  expect_true(all(z$stat$B.used == 99))
  # Original fitted model retains all treatment levels.
  expect_equal(nlevels(model.frame(m)$trt), 4)
})

test_that("preflight identifies unstable GLM conditions", {
  d <- data.frame(y = c(rep(0, 12), rep(1, 12)),
                  trt = factor(rep(c("A", "B"), each = 12)))
  m <- suppressWarnings(glm(y ~ trt, binomial(), data = d))
  pf <- SK_preflight(m)
  expect_s3_class(pf, "SK.preflight")
  expect_true(pf$status %in% c("review", "fail"))
  expect_true(any(pf$issues$code %in% c("extreme_glm_coef", "extreme_binomial_probability",
                                        "glm_boundary", "glm_not_converged")))
})

test_that("Poisson overdispersion is recorded in preflight details", {
  set.seed(1102)
  d <- data.frame(x = factor(rep(LETTERS[1:3], each = 50)))
  latent <- rgamma(nrow(d), shape = .5, scale = 4)
  d$y <- rpois(nrow(d), latent * c(1, 1.2, 1.5)[d$x])
  pf <- SK_preflight(glm(y ~ x, poisson(), data = d))
  expect_true("pearson.dispersion" %in% names(pf$details))
  expect_true(is.finite(pf$details$pearson.dispersion))
})
