test_that("geeglm adapter supports robust covariance and sensitivity", {
  skip_if_not_installed("geepack")
  set.seed(2001)
  d <- expand.grid(id = factor(1:30), time = 1:4, trt = factor(LETTERS[1:3]))
  d <- d[order(d$id, d$time, d$trt), ]
  u <- rnorm(nlevels(d$id), 0, .5)
  d$y <- 5 + c(0, .3, 1.2)[d$trt] + .15 * d$time + u[d$id] + rnorm(nrow(d), 0, .7)
  m <- geepack::geeglm(y ~ trt + time, id = id, data = d,
                       family = gaussian(), corstr = "exchangeable")
  z <- SK(m, which = "trt", vcov.method = "robust", engine = "mvnorm",
          B = 199, preflight = "none", seed = 201)
  expect_s3_class(z, "SK.generalized")
  expect_equal(z$estimand$target, "mean")
  expect_equal(z$estimand$reference.grid$emm.args$vcov.method, "robust")
  s <- SK_sensitivity(m, which = "trt", methods = c("robust", "naive"),
                      B = 99, preflight = "none", seed = 202)
  expect_s3_class(s, "SK.sensitivity")
  expect_equal(dim(s$pairwise.agreement), c(2, 2))
})

test_that("GEE interaction decomposition works within time", {
  skip_if_not_installed("geepack")
  set.seed(2002)
  d <- expand.grid(id = factor(1:24), time = factor(1:3), trt = factor(LETTERS[1:3]))
  d <- d[order(d$id, d$time, d$trt), ]
  u <- rnorm(nlevels(d$id), 0, .45)
  d$y <- 4 + c(0, .5, 1.4)[d$trt] + .4 * as.numeric(d$time) + u[d$id] + rnorm(nrow(d), 0, .7)
  m <- geepack::geeglm(y ~ trt * time, id = id, data = d,
                       family = gaussian(), corstr = "exchangeable")
  z <- SK_interaction(m, ~ trt * time, simple = "trt", vcov.method = "robust",
                      engine = "mvnorm", B = 99, preflight = "none", seed = 203)
  expect_s3_class(z, "SK.list")
  expect_s3_class(z$analyses[[1]], "SK.by")
})

test_that("betareg adapter supports mean, precision, and variance targets and refuses quantile", {
  skip_if_not_installed("betareg")
  set.seed(2003)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:35)
  mu <- c(.20, .25, .55, .78)[d$trt]
  phi <- c(18, 25, 15, 30)[d$trt]
  d$y <- stats::rbeta(nrow(d), mu * phi, (1 - mu) * phi)
  m <- betareg::betareg(y ~ trt | trt, data = d)
  a <- SK(m, which = "trt", target = "mean", B = 99, preflight = "none", seed = 204)
  p <- SK(m, which = "trt", target = "precision", B = 99, preflight = "none", seed = 205)
  v <- SK(m, which = "trt", target = "variance", B = 99, preflight = "none", seed = 206)
  # emmeans returns SE = NA for betareg quantile EMMs, so there is no
  # covariance matrix to calibrate the partition; the target is refused
  # explicitly instead of partitioning noise (see working/logs/
  # 24i-betareg-quantile-vcov.R/.log).
  expect_error(
    SK(m, which = "trt", target = "quantile", target.prob = .90,
       B = 99, preflight = "none", seed = 207),
    "no standard errors")
  expect_true(all(vapply(list(a, p, v), inherits, logical(1), "SK.generalized")))
})

test_that("clm adapter can partition class probabilities and mean class", {
  skip_if_not_installed("ordinal")
  set.seed(2004)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:60)
  eta <- c(-1.1, -.4, .5, 1.2)[d$trt] + rlogis(nrow(d), 0, 1)
  d$score <- ordered(cut(eta, breaks = c(-Inf, -.8, -.1, .6, 1.3, Inf), labels = 1:5))
  m <- ordinal::clm(score ~ trt, data = d, link = "logit")
  mc <- SK(m, which = "trt", target = "mean_class", B = 99,
           preflight = "none", seed = 208)
  pr <- SK(m, which = "trt", target = "probability", category = "5", B = 99,
           preflight = "none", seed = 209)
  allpr <- SK(m, which = "trt", target = "probability", B = 99,
              preflight = "none", seed = 210)
  expect_s3_class(mc, "SK.generalized")
  expect_s3_class(pr, "SK.generalized")
  expect_s3_class(allpr, "SK.by")
  expect_true(nrow(SK_table(pr)) == 4)
})

test_that("clm probability for one category matches the per-category analysis", {
  skip_if_not_installed("ordinal")
  set.seed(2004)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:60)
  eta <- c(-1.1, -.4, .5, 1.2)[d$trt] + rlogis(nrow(d), 0, 1)
  d$score <- ordered(cut(eta, breaks = c(-Inf, -.8, -.1, .6, 1.3, Inf), labels = 1:5))
  m <- ordinal::clm(score ~ trt, data = d, link = "logit")
  # Regression test: `category` used to be passed via `at`, which emmeans
  # silently ignores for the response pseudo-factor, so every treatment
  # returned the marginal probability 1/5 with near-zero/NaN standard
  # errors and the partition split noise. The single-category analysis
  # must now agree with the corresponding stratum of the all-categories
  # analysis, with finite standard errors and no warnings.
  pr <- expect_no_warning(
    SK(m, which = "trt", target = "probability", category = "5", B = 99,
       preflight = "none", seed = 209))
  allpr <- SK(m, which = "trt", target = "probability", B = 99,
              preflight = "none", seed = 210)
  expect_s3_class(pr, "SK.generalized")
  tab <- SK_table(pr)
  expect_true(all(is.finite(tab$SE)))
  expect_true(all(tab$prob > 0 & tab$prob < 1))
  stratum5 <- allpr$strata[["5"]]
  expect_equal(tab$prob, stratum5$table$prob[match(tab$trt, stratum5$table$trt)])
  expect_equal(tab$SE, stratum5$table$SE[match(tab$trt, stratum5$table$trt)])
})

test_that("clmm adapter supports ordinal mixed models", {
  skip_if_not_installed("ordinal")
  set.seed(2005)
  d <- expand.grid(block = factor(1:18), trt = factor(LETTERS[1:3]), rep = 1:4)
  b <- rnorm(nlevels(d$block), 0, .6)
  eta <- c(-.7, .1, .9)[d$trt] + b[d$block] + rlogis(nrow(d))
  d$score <- ordered(cut(eta, breaks = c(-Inf, -.7, 0, .7, Inf), labels = 1:4))
  m <- ordinal::clmm(score ~ trt + (1 | block), data = d, link = "logit", Hess = TRUE)
  z <- SK(m, which = "trt", target = "mean_class", B = 99,
          preflight = "none", seed = 211)
  expect_s3_class(z, "SK.generalized")
})

test_that("gam adapter partitions factors but refuses smooth covariates", {
  skip_if_not_installed("mgcv")
  set.seed(2006)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:45)
  d$x <- runif(nrow(d), 0, 6)
  d$y <- c(2, 2.3, 4.5, 6.5)[d$trt] + sin(d$x) + rnorm(nrow(d), 0, .55)
  m <- mgcv::gam(y ~ trt + s(x, k = 6), data = d, method = "REML")
  z <- SK(m, which = "trt", B = 99, preflight = "none", seed = 212)
  expect_s3_class(z, "SK.generalized")
  expect_equal(z$target, "factor_emm")
  expect_error(SK(m, which = "x", B = 99, preflight = "none"), "factor levels only")
})

test_that("core partition is invariant when estimand and covariance are identical", {
  set.seed(2007)
  theta <- c(8, 7.8, 5, 2.1, 2)
  V <- diag(c(.12, .12, .15, .10, .10)^2)
  a <- .sk_partition_generalized(theta, V, LETTERS[1:5], sig.level = .05,
                                  engine = "mvnorm", B = 199, split.criterion = "wald",
                                  criterion = "significance", min.effect = 0,
                                  effect.scale = "absolute", alpha.method = "inherit",
                                  seed = 213, family.scope = "node", multiplicity = "none",
                                  family.size = 1, nominal.alpha = .05)
  b <- .sk_partition_generalized(theta, V, LETTERS[1:5], sig.level = .05,
                                  engine = "mvnorm", B = 199, split.criterion = "wald",
                                  criterion = "significance", min.effect = 0,
                                  effect.scale = "absolute", alpha.method = "inherit",
                                  seed = 213, family.scope = "node", multiplicity = "none",
                                  family.size = 1, nominal.alpha = .05)
  expect_identical(a$group, b$group)
  expect_equal(a$stat, b$stat)
})

test_that("new adapters reproduce their requested emmeans targets", {
  get_est <- function(obj, idvar) {
    d <- as.data.frame(summary(obj))
    ec <- .sk_estimate_column(d)
    d <- d[order(as.character(d[[idvar]])), , drop = FALSE]
    unname(d[[ec]])
  }
  get_sk <- function(obj, idvar) {
    d <- SK_table(obj)
    ec <- .sk_estimate_column(d)
    d <- d[order(as.character(d[[idvar]])), , drop = FALSE]
    unname(d[[ec]])
  }
  get_vcov_sorted <- function(obj) {
    d <- as.data.frame(summary(obj))
    ec <- .sk_estimate_column(d)
    o <- order(d[[ec]], decreasing = TRUE, na.last = NA)
    unname(as.matrix(stats::vcov(obj))[o, o, drop = FALSE])
  }

  if (requireNamespace("geepack", quietly = TRUE)) {
    set.seed(2201)
    d <- expand.grid(id = factor(1:28), time = 1:4)
    d <- d[order(d$id, d$time), ]
    d$trt <- factor(rep(rep(LETTERS[1:4], each = 7), each = 4), levels = LETTERS[1:4])
    d$y <- 4 + c(0, 0, 1, 2)[d$trt] + .1*d$time + rnorm(nrow(d))
    m <- geepack::geeglm(y ~ trt + time, id = id, data = d, corstr = "exchangeable")
    z <- SK(m, which = "trt", vcov.method = "robust", B = 99, preflight = "none", seed = 301)
    e <- emmeans::emmeans(m, ~ trt, vcov.method = "robust")
    expect_equal(get_sk(z, "trt"), get_est(e, "trt"), tolerance = 1e-7)
    expect_equal(unname(z$vcov), get_vcov_sorted(e), tolerance = 1e-7)
  }

  if (requireNamespace("betareg", quietly = TRUE)) {
    set.seed(2202)
    d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:30)
    mu <- c(.2, .2, .5, .75)[d$trt]; phi <- 20
    d$y <- rbeta(nrow(d), mu*phi, (1-mu)*phi)
    m <- betareg::betareg(y ~ trt, data = d)
    z <- SK(m, which = "trt", target = "mean", B = 99, preflight = "none", seed = 302)
    e <- emmeans::emmeans(m, ~ trt, mode = "response")
    expect_equal(get_sk(z, "trt"), get_est(e, "trt"), tolerance = 1e-7)
    expect_equal(unname(z$vcov), get_vcov_sorted(e), tolerance = 1e-7)
  }

  if (requireNamespace("ordinal", quietly = TRUE)) {
    set.seed(2203)
    d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:45)
    latent <- c(-.8, -.8, .3, 1.1)[d$trt] + rlogis(nrow(d))
    d$score <- ordered(cut(latent, c(-Inf, -.8, 0, .8, Inf), labels = 1:4))
    m <- ordinal::clm(score ~ trt, data = d, Hess = TRUE)
    z <- SK(m, which = "trt", target = "mean_class", B = 99, preflight = "none", seed = 303)
    e <- emmeans::emmeans(m, ~ trt, mode = "mean.class")
    expect_equal(get_sk(z, "trt"), get_est(e, "trt"), tolerance = 1e-7)
    expect_equal(unname(z$vcov), get_vcov_sorted(e), tolerance = 1e-7)
  }

  if (requireNamespace("mgcv", quietly = TRUE)) {
    set.seed(2204)
    d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:35)
    d$x <- runif(nrow(d)); d$y <- c(2, 2, 4, 6)[d$trt] + sin(2*pi*d$x) + rnorm(nrow(d), sd=.5)
    m <- mgcv::gam(y ~ trt + s(x, k = 6), data = d, method = "REML")
    z <- SK(m, which = "trt", B = 99, preflight = "none", seed = 304)
    e <- emmeans::emmeans(m, ~ trt, freq = FALSE, unconditional = FALSE)
    expect_equal(get_sk(z, "trt"), get_est(e, "trt"), tolerance = 1e-7)
    expect_equal(unname(z$vcov), get_vcov_sorted(e), tolerance = 1e-7)
  }
})

test_that("preflight records extension-specific diagnostics", {
  skip_if_not_installed("geepack")
  set.seed(2301)
  d <- expand.grid(id = factor(1:16), time = 1:4)
  d <- d[order(d$id, d$time), ]
  d$trt <- factor(rep(rep(LETTERS[1:4], each = 4), each = 4))
  d$y <- rnorm(nrow(d))
  m <- geepack::geeglm(y ~ trt + time, id = id, data = d, corstr = "exchangeable")
  pf <- SK_preflight(m, min.clusters = 10)
  expect_s3_class(pf, "SK.preflight")
  expect_equal(pf$details$n.clusters, 16)
  expect_true(isTRUE(pf$details$clusters.contiguous))
  expect_true(is.logical(pf$details$robust.vcov.finite))
})

test_that("extended-support beta responses at boundaries can enter the adapter", {
  skip_if_not_installed("betareg")
  set.seed(2302)
  d <- expand.grid(trt = factor(LETTERS[1:3]), rep = 1:50)
  mu <- c(.2, .5, .8)[d$trt]; phi <- 14; nu <- .12
  mu01 <- (mu + nu) / (1 + 2*nu)
  u <- rbeta(nrow(d), mu01*phi, (1-mu01)*phi)
  d$y <- pmin(1, pmax(0, (1 + 2*nu)*u - nu))
  m <- betareg::betareg(y ~ trt, data = d, dist = "xbeta", nu = nu)
  z <- SK(m, which = "trt", target = "mean", B = 99, preflight = "none", seed = 305)
  expect_s3_class(z, "SK.generalized")
  expect_true(all(is.finite(SK_table(z)$SE)))
})
