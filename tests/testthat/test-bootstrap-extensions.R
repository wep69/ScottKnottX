# Phase 3, Part B: constrained-bootstrap extensions ---------------------------
# GAM and betareg(link) gain engine = "bootstrap"; glmmTMB, GAMLSS
# functionals, ordinal models and GEE keep documented errors instead.
# Evidence logs: working/logs/24*-*.R/.log.

test_that("GAM constrained bootstrap runs and agrees with mvnorm", {
  skip_if_not_installed("mgcv")
  set.seed(2413)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:25)
  d$x <- runif(nrow(d))
  d$y <- c(2, 2, 5, 8)[d$trt] + 3 * sin(2 * pi * d$x) + rnorm(nrow(d), 0, 1)
  m <- mgcv::gam(y ~ trt + s(x), data = d)
  zb <- SK(m, which = "trt", engine = "bootstrap", B = 99,
           preflight = "none", seed = 21)
  zm <- SK(m, which = "trt", engine = "mvnorm", B = 199,
           preflight = "none", seed = 22)
  expect_s3_class(zb, "SK.generalized")
  expect_equal(zb$engine, "bootstrap")
  # Strong separation: both engines must find the same partition.
  expect_equal(zb$table$Group, zm$table$Group)
  expect_true(all(is.finite(zb$stat$P.value)))
})

test_that("betareg constrained bootstrap runs for target='link' and agrees with mvnorm", {
  skip_if_not_installed("betareg")
  set.seed(2411)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:25)
  mu <- c(.25, .25, .52, .76)[d$trt]; phi <- c(12, 35, 18, 45)[d$trt]
  d$y <- rbeta(nrow(d), mu * phi, (1 - mu) * phi)
  m <- betareg::betareg(y ~ trt | trt, data = d)
  zb <- SK(m, which = "trt", target = "link", engine = "bootstrap", B = 99,
           preflight = "none", seed = 23)
  zm <- SK(m, which = "trt", target = "link", engine = "mvnorm", B = 199,
           preflight = "none", seed = 24)
  expect_s3_class(zb, "SK.generalized")
  expect_equal(zb$engine, "bootstrap")
  expect_equal(zb$table$Group, zm$table$Group)
  expect_true(all(is.finite(zb$stat$P.value)))
})

test_that("betareg bootstrap is refused for response-scale targets", {
  skip_if_not_installed("betareg")
  set.seed(2411)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:25)
  mu <- c(.25, .25, .52, .76)[d$trt]; phi <- c(12, 35, 18, 45)[d$trt]
  d$y <- rbeta(nrow(d), mu * phi, (1 - mu) * phi)
  m <- betareg::betareg(y ~ trt | trt, data = d)
  expect_error(
    SK(m, which = "trt", target = "mean", engine = "bootstrap",
       preflight = "none"),
    "only for target='link'")
})

test_that("glmmTMB bootstrap is refused with the component/mapping reason", {
  skip_if_not_installed("glmmTMB")
  set.seed(1301)
  d <- expand.grid(trt = factor(LETTERS[1:3]), block = factor(1:15))
  mu <- c(2, 5, 9)[d$trt]
  structural <- rbinom(nrow(d), 1, c(.35, .20, .05)[d$trt])
  d$y <- ifelse(structural == 1, 0, rpois(nrow(d), mu))
  m <- glmmTMB::glmmTMB(y ~ trt + (1 | block), ziformula = ~ trt,
                         family = poisson(), data = d)
  expect_error(
    SK(m, which = "trt", component = "cond", engine = "bootstrap",
       preflight = "none"),
    "component 'cond'")
  expect_error(
    SK(m, which = "trt", component = "response", engine = "bootstrap",
       preflight = "none"),
    "no stable map")
  # mvnorm still works for every component.
  z <- SK(m, which = "trt", component = "response", engine = "mvnorm",
          B = 99, preflight = "none", seed = 25)
  expect_s3_class(z, "SK.generalized")
})

test_that("GAMLSS derived functionals refuse bootstrap and print the block-diagonal approximation", {
  skip_if_not_installed("gamlss")
  skip_if_not_installed("gamlss.dist")
  set.seed(1302)
  d <- expand.grid(trt = factor(LETTERS[1:3]), rep = 1:35)
  d$y <- rgamma(nrow(d), shape = 6, scale = c(1, 1.4, 2)[d$trt])
  m <- gamlss::gamlss(y ~ trt, sigma.formula = ~ trt,
                       family = gamlss.dist::GA, data = d, trace = FALSE)
  expect_error(
    SK(m, which = "trt", target = "median", engine = "bootstrap",
       preflight = "none"),
    "not available for GAMLSS")
  med <- SK(m, which = "trt", target = "median", engine = "mvnorm",
            B = 99, preflight = "none", seed = 26)
  expect_match(med$estimand$covariance.approximation, "block-diagonal")
  expect_match(
    SK_diagnostics(med)$estimand$covariance.approximation, "block-diagonal")
  out <- capture.output(print(med))
  expect_true(any(grepl("Covariance approximation: block-diagonal", out)))
})

test_that("GEE bootstrap is refused with the cluster-bootstrap reason", {
  skip_if_not_installed("geepack")
  set.seed(31010)
  ncluster <- 12; lev <- LETTERS[1:4]
  id <- factor(seq_len(ncluster))
  trt.id <- factor(rep(lev, length.out = ncluster), levels = lev)
  d <- expand.grid(time = 1:5, id = id); d <- d[order(d$id, d$time), ]
  d$trt <- trt.id[as.integer(d$id)]
  d$y <- c(5, 5, 6.2, 7.8)[d$trt] + .18 * d$time + rnorm(nrow(d), 0, .8)
  m <- geepack::geeglm(y ~ trt + time, id = id, data = d, family = gaussian(),
                        corstr = "exchangeable")
  expect_error(
    SK(m, which = "trt", engine = "bootstrap", preflight = "none"),
    "does not impose the node null")
  # mvnorm with the robust estimator still works.
  z <- SK(m, which = "trt", vcov.method = "robust", engine = "mvnorm",
          B = 99, preflight = "none", seed = 27)
  expect_s3_class(z, "SK.generalized")
})

test_that("GEE jackknife estimators need the matching std.err in the fit", {
  skip_if_not_installed("geepack")
  set.seed(31010)
  ncluster <- 12; lev <- LETTERS[1:4]
  id <- factor(seq_len(ncluster))
  trt.id <- factor(rep(lev, length.out = ncluster), levels = lev)
  d <- expand.grid(time = 1:5, id = id); d <- d[order(d$id, d$time), ]
  d$trt <- trt.id[as.integer(d$id)]
  d$y <- c(5, 5, 6.2, 7.8)[d$trt] + .18 * d$time + rnorm(nrow(d), 0, .8)
  m0 <- geepack::geeglm(y ~ trt + time, id = id, data = d, family = gaussian(),
                         corstr = "exchangeable")
  # Default fit: the jackknife slots are identically zero, so the analysis
  # must fail loudly and name the matching std.err.
  expect_error(
    SK(m0, which = "trt", vcov.method = "vbeta.j1s", engine = "mvnorm",
       B = 99, preflight = "none", seed = 28),
    'std.err = "j1s"')
  expect_error(
    SK(m0, which = "trt", vcov.method = "vbeta.fij", engine = "mvnorm",
       B = 99, preflight = "none", seed = 28),
    "\"fij\" \\(for 'vbeta\\.fij'\\)")
  # Matching fit: the estimator is computed and the analysis runs.
  m1 <- geepack::geeglm(y ~ trt + time, id = id, data = d, family = gaussian(),
                         corstr = "exchangeable", std.err = "j1s")
  expect_true(max(abs(m1$geese$vbeta.j1s)) > 0)
  z <- SK(m1, which = "trt", vcov.method = "vbeta.j1s", engine = "mvnorm",
          B = 99, preflight = "none", seed = 29)
  expect_s3_class(z, "SK.generalized")
  expect_true(all(is.finite(z$table$emmean)))
})

test_that("ordinal bootstrap is refused: no simulate() method", {
  skip_if_not_installed("ordinal")
  set.seed(2412)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:30)
  eta <- c(-.7, -.7, .35, 1.15)[d$trt]
  cuts <- c(-1, -.25, .5, 1.25)
  p <- plogis(outer(eta, cuts, function(e, c) c - e))
  u <- runif(nrow(d))
  d$y <- ordered(vapply(seq_len(nrow(d)), function(i)
    findInterval(u[i], c(0, p[i, ], 1)), integer(1)), levels = 1:5)
  m <- ordinal::clm(y ~ trt, data = d)
  expect_error(
    SK(m, which = "trt", target = "latent", engine = "bootstrap",
       preflight = "none"),
    "no simulate")
  # mvnorm still works.
  z <- SK(m, which = "trt", target = "mean_class", engine = "mvnorm",
          B = 99, preflight = "none", seed = 30)
  expect_s3_class(z, "SK.generalized")
})
