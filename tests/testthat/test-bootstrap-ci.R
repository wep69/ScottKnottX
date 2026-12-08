# Phase 3 Part A: parametric bootstrap CIs for EMMs (SK_bootstrap_ci) ---------
# Fast tests: small B, fixed seeds. Coverage is validated by simulation in
# working/logs/23-bootstrap-ci-coverage.R, not here.

test_that("SK_bootstrap_ci returns percentile/BCa/normal intervals for lm", {
  set.seed(1301)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt, data = d)
  ci <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 131)
  expect_s3_class(ci, "SK.bootstrap.ci")
  expect_equal(nrow(ci), 4L)
  expect_true(all(c("level", "estimate", "boot.SE",
                    "lower.percentile", "upper.percentile",
                    "lower.bca", "upper.bca",
                    "lower.normal", "upper.normal", "B.used") %in% names(ci)))
  expect_true(all(ci$B.used == 99))
  expect_true(all(is.finite(ci$boot.SE)) && all(ci$boot.SE > 0))
  # Point estimates match emmeans.
  e <- as.data.frame(summary(emmeans::emmeans(m, specs = "trt")))
  expect_equal(unname(ci$estimate), unname(e$emmean), tolerance = 1e-8)
  # Intervals bracket the estimate and are ordered.
  expect_true(all(ci$lower.percentile < ci$estimate & ci$estimate < ci$upper.percentile))
  expect_true(all(ci$lower.normal < ci$estimate & ci$estimate < ci$upper.normal))
  expect_true(all(is.finite(ci$lower.bca)) && all(is.finite(ci$upper.bca)))
  expect_true(all(ci$lower.bca < ci$estimate & ci$estimate < ci$upper.bca))
  expect_equal(attr(ci, "B"), 99L)
  expect_equal(attr(ci, "seed"), 131L)
  expect_true(is.character(attr(ci, "bca.note")) || is.null(attr(ci, "bca.note")))
  expect_equal(nrow(attr(ci, "boot.draws")), 4L)
  expect_equal(ncol(attr(ci, "boot.draws")), 99L)
  out <- capture.output(print(ci))
  expect_true(any(grepl("Parametric bootstrap", out)))
})

test_that("SK_bootstrap_ci is reproducible and preserves the user RNG state", {
  set.seed(1302)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:10)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt, data = d)
  set.seed(55)
  before <- .Random.seed
  a <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 132, bca = FALSE)
  expect_identical(.Random.seed, before)
  b <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 132, bca = FALSE)
  expect_identical(a$estimate, b$estimate)
  expect_identical(attr(a, "boot.draws"), attr(b, "boot.draws"))
})

test_that("SK_bootstrap_ci works on the response scale for glm", {
  set.seed(1303)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rpois(nrow(d), c(3, 3.2, 7, 11)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  ci <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 133, bca = FALSE)
  e <- as.data.frame(summary(emmeans::emmeans(m, specs = "trt"), type = "response"))
  ec <- .sk_estimate_column(e)
  expect_equal(unname(ci$estimate), unname(e[[ec]]), tolerance = 1e-8)
  expect_true(all(ci$lower.percentile > 0))
  expect_true(all(is.finite(ci$boot.SE)) && all(ci$boot.SE > 0))
  # Response-scale averaging (slow path) also works.
  ci2 <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 133, bca = FALSE,
                         averaging.scale = "response")
  expect_true(all(is.finite(ci2$estimate)))
  expect_true(all(ci2$lower.percentile > 0))
})

test_that("SK_bootstrap_ci works for lmerMod", {
  skip_if_not_installed("lme4")
  set.seed(1304)
  d <- expand.grid(trt = factor(LETTERS[1:4]), block = factor(1:8))
  b <- rnorm(8, 0, 0.5)
  d$y <- c(2, 2.1, 5, 8)[d$trt] + b[d$block] + rnorm(nrow(d), 0, 0.7)
  m <- lme4::lmer(y ~ trt + (1 | block), data = d)
  ci <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 134, bca = FALSE)
  expect_equal(nrow(ci), 4L)
  expect_true(all(is.finite(ci$boot.SE)) && all(ci$boot.SE > 0))
  expect_true(all(ci$lower.percentile < ci$estimate))
})

test_that("SK_bootstrap_ci errors clearly for unsupported classes", {
  expect_error(SK_bootstrap_ci(structure(list(), class = "foo"), which = "trt"),
               "supports")
  set.seed(1305)
  d <- data.frame(y = rnorm(20), trt = factor(rep(LETTERS[1:2], each = 10)))
  m <- lm(y ~ trt, data = d)
  expect_error(SK_bootstrap_ci(m, which = "trt", B = 0), "positive integer")
  expect_error(SK_bootstrap_ci(m, which = "trt", level = 1.5), "between 0 and 1")
})

test_that("BCa is skipped with a note when B is small or bca is FALSE", {
  set.seed(1306)
  d <- expand.grid(trt = factor(LETTERS[1:3]), rep = 1:10)
  d$y <- rnorm(nrow(d), c(2, 4, 6)[d$trt], 0.5)
  m <- lm(y ~ trt, data = d)
  ci <- SK_bootstrap_ci(m, which = "trt", B = 49, seed = 136)
  expect_true(all(is.na(ci$lower.bca)) && all(is.na(ci$upper.bca)))
  expect_true(grepl("99", attr(ci, "bca.note")))
  ci2 <- SK_bootstrap_ci(m, which = "trt", B = 99, seed = 136, bca = FALSE)
  expect_true(all(is.na(ci2$lower.bca)))
  expect_true(grepl("not requested", attr(ci2, "bca.note")))
})
