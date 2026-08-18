test_that("glmmTMB response component carries explicit component metadata", {
  skip_if_not_installed("glmmTMB")
  set.seed(1301)
  d <- expand.grid(trt = factor(LETTERS[1:3]), block = factor(1:15))
  mu <- c(2, 5, 9)[d$trt]
  structural <- rbinom(nrow(d), 1, c(.35, .20, .05)[d$trt])
  d$y <- ifelse(structural == 1, 0, rpois(nrow(d), mu))
  m <- glmmTMB::glmmTMB(y ~ trt + (1 | block), ziformula = ~ trt,
                         family = poisson(), data = d)
  z <- SK(m, which = "trt", component = "response", engine = "mvnorm",
          B = 199, preflight = "none", seed = 131)
  expect_equal(z$component, "response")
  expect_equal(z$estimand$component.metadata$component, "response")
  expect_match(z$estimand$component.metadata$description, "overall response mean")
  expect_true(z$estimand$component.metadata$raw.response.directly.comparable)
})

test_that("GAMLSS derived functionals are available with approximation metadata", {
  skip_if_not_installed("gamlss")
  skip_if_not_installed("gamlss.dist")
  set.seed(1302)
  d <- expand.grid(trt = factor(LETTERS[1:3]), rep = 1:35)
  d$y <- rgamma(nrow(d), shape = 6, scale = c(1, 1.4, 2)[d$trt])
  m <- gamlss::gamlss(y ~ trt, sigma.formula = ~ trt,
                       family = gamlss.dist::GA, data = d, trace = FALSE)
  med <- SK(m, which = "trt", target = "median", engine = "mvnorm",
            B = 199, preflight = "none", seed = 132)
  exc <- SK(m, which = "trt", target = "exceedance", threshold = 7,
            engine = "mvnorm", B = 199, preflight = "none", seed = 133)
  expect_equal(med$target, "median")
  expect_equal(exc$target, "exceedance")
  expect_match(med$estimand$covariance.approximation, "block-diagonal")
  expect_true(all(is.finite(SK_table(med)$emmean)))
  expect_true(all(SK_table(exc)$emmean >= 0 & SK_table(exc)$emmean <= 1))
})
