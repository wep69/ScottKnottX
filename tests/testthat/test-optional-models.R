test_that("glmerMod is supported", {
  skip_if_not_installed("lme4")
  set.seed(6)
  d <- expand.grid(trt = factor(LETTERS[1:3]), block = factor(1:10))
  d$y <- rpois(nrow(d), c(3, 6, 10)[d$trt])
  m <- lme4::glmer(y ~ trt + (1 | block), poisson(), data = d)
  z <- SK(m, which = "trt", engine = "mvnorm", B = 199, seed = 13)
  expect_s3_class(z, "SK.generalized")
})

test_that("glmmTMB is supported", {
  skip_if_not_installed("glmmTMB")
  set.seed(7)
  d <- expand.grid(trt = factor(LETTERS[1:3]), block = factor(1:10))
  d$y <- rpois(nrow(d), c(3, 6, 10)[d$trt])
  m <- glmmTMB::glmmTMB(y ~ trt + (1 | block), poisson(), data = d)
  z <- SK(m, which = "trt", component = "cond", engine = "mvnorm", B = 199, seed = 14)
  expect_s3_class(z, "SK.generalized")
})

test_that("gamlss is supported", {
  skip_if_not_installed("gamlss")
  set.seed(8)
  d <- expand.grid(trt = factor(LETTERS[1:3]), rep = 1:25)
  d$y <- rgamma(nrow(d), shape = 5, scale = c(1, 1.4, 2)[d$trt])
  m <- gamlss::gamlss(y ~ trt, sigma.formula = ~ trt, family = gamlss.dist::GA, data = d, trace = FALSE)
  z <- SK(m, which = "trt", what = "mu", engine = "mvnorm", B = 199, seed = 15)
  expect_s3_class(z, "SK.generalized")
})
