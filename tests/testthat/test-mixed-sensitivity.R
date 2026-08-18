test_that("lmer generalized inference records finite-sample method", {
  skip_if_not_installed("lme4")
  set.seed(1201)
  d <- expand.grid(trt = factor(LETTERS[1:4]), block = factor(1:12))
  b <- rnorm(12, 0, .5)
  d$y <- c(4, 4.2, 6.5, 9)[d$trt] + b[d$block] + rnorm(nrow(d), 0, .6)
  m <- lme4::lmer(y ~ trt + (1 | block), data = d)
  z <- SK(m, which = "trt", engine = "mvnorm", B = 199,
          df.method = "asymptotic", preflight = "none", seed = 121)
  expect_equal(z$estimand$df.method, "asymptotic")
})

test_that("mixed-model sensitivity utility returns partition agreement", {
  skip_if_not_installed("lme4")
  set.seed(1202)
  d <- expand.grid(trt = factor(LETTERS[1:4]), block = factor(1:12))
  b <- rnorm(12, 0, .4)
  d$y <- c(3, 3.2, 5.8, 8)[d$trt] + b[d$block] + rnorm(nrow(d), 0, .5)
  m <- lme4::lmer(y ~ trt + (1 | block), data = d)
  s <- SK_sensitivity(m, which = "trt", methods = "asymptotic", B = 99,
                      preflight = "none", seed = 122)
  expect_s3_class(s, "SK.sensitivity")
  expect_equal(dim(s$pairwise.agreement), c(1, 1))
  expect_equal(s$pairwise.agreement[1, 1], 1)
  expect_true(s$exact.partition[1, 1])
})

test_that("few clusters are explicitly flagged", {
  skip_if_not_installed("lme4")
  set.seed(1203)
  d <- expand.grid(trt = factor(LETTERS[1:3]), block = factor(1:5))
  d$y <- rnorm(nrow(d), c(2, 4, 6)[d$trt], .5)
  m <- lme4::lmer(y ~ trt + (1 | block), data = d)
  pf <- SK_preflight(m, min.clusters = 10)
  expect_true(any(pf$issues$code == "few_clusters"))
  expect_true(pf$details$minimum.clusters < 10)
})
