# Phase 3 Part A: audit of the constrained bootstrap engine -------------------
# Covers: (a) B.used/MCSE recorded in every tested node and visible in
# SK_diagnostics(); (b) end-to-end seed reproducibility; (c) .sk_with_seed()
# preserves the user's RNG state; (d) bootstrap error paths name the reason
# and the engine to use instead; plus the degenerate-covariance guard
# (zero V, e.g. GEE jackknife estimators never computed by the fit).

test_that("bootstrap records B.used/MCSE in every tested node (lm)", {
  set.seed(1101)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt, data = d)
  z <- SK(m, which = "trt", engine = "bootstrap", B = 99,
          averaging.scale = "model", inference.scale = "model",
          preflight = "none", seed = 111)
  expect_true(nrow(z$stat) >= 1L)
  expect_true(all(z$stat$Engine == "bootstrap"))
  expect_true(all(z$stat$B.used == 99))
  expect_true(all(is.finite(z$stat$MCSE)))
  expect_true(all(c("B.used", "MCSE", "MC.stopped.early") %in% names(z$stat)))
  dg <- SK_diagnostics(z)
  expect_true(all(c("B.used", "MCSE") %in% names(dg$monte.carlo)))
  expect_equal(dg$monte.carlo$B.used, z$stat$B.used)
  expect_equal(dg$monte.carlo$MCSE, z$stat$MCSE)
})

test_that("bootstrap records MC fields in every stratum (SK.by)", {
  set.seed(1102)
  d <- expand.grid(trt = factor(LETTERS[1:4]), site = factor(c("S1", "S2")), rep = 1:8)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt * site, data = d)
  z <- SK(m, which = "trt", by = "site", engine = "bootstrap", B = 99,
          averaging.scale = "model", inference.scale = "model",
          preflight = "none", seed = 112)
  expect_s3_class(z, "SK.by")
  for (s in z$strata) {
    expect_true(all(s$stat$B.used == 99))
    expect_true(all(is.finite(s$stat$MCSE)))
  }
  dg <- SK_diagnostics(z)
  expect_equal(length(dg), 2L)
  expect_true(all(vapply(dg, function(g) all(g$monte.carlo$B.used == 99), logical(1))))
})

test_that("bootstrap is reproducible end to end with the same seed (glm)", {
  set.seed(1103)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:15)
  d$y <- rpois(nrow(d), c(3, 3.2, 7, 11)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  run <- function() SK(m, which = "trt", engine = "bootstrap", B = 99,
                       averaging.scale = "model", inference.scale = "model",
                       preflight = "none", seed = 113)
  a1 <- run(); a2 <- run()
  expect_identical(a1$table$SK.numeric.group, a2$table$SK.numeric.group)
  expect_identical(a1$stat$P.value, a2$stat$P.value)
  expect_identical(a1$stat$B.used, a2$stat$B.used)
  expect_identical(a1$table$SK.analysis.estimate, a2$table$SK.analysis.estimate)
})

test_that(".sk_with_seed preserves the user RNG state", {
  set.seed(42)
  before <- .Random.seed
  expect_identical(.sk_with_seed(7, runif(3)), .sk_with_seed(7, runif(3)))
  expect_identical(.Random.seed, before)

  set.seed(99)
  before0 <- .Random.seed
  .sk_with_seed(NULL, 1L)
  expect_identical(.Random.seed, before0)

  set.seed(123)
  beforeE <- .Random.seed
  expect_error(.sk_with_seed(5, { runif(2); stop("boom") }), "boom")
  expect_identical(.Random.seed, beforeE)

  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  saved <- if (had) get(".Random.seed", envir = .GlobalEnv, inherits = FALSE) else NULL
  if (had) rm(".Random.seed", envir = .GlobalEnv)
  on.exit({
    if (had) assign(".Random.seed", saved, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  .sk_with_seed(5, runif(2))
  expect_false(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
})

test_that("bootstrap errors name the reason and the engine to use", {
  set.seed(1104)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rpois(nrow(d), c(3, 3.2, 7, 11)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  # Response scale: fails fast, before partitioning, and names mvnorm.
  expect_error(
    SK(m, which = "trt", engine = "bootstrap", B = 99,
       averaging.scale = "response", inference.scale = "response",
       preflight = "none", seed = 114),
    "mvnorm")
  expect_error(
    SK(m, which = "trt", engine = "bootstrap", B = 99,
       averaging.scale = "model", inference.scale = "response",
       preflight = "none", seed = 114),
    "mvnorm")
  # Unsupported class at the engine internals.
  expect_error(.sk_fixed_beta_vcov(structure(list(), class = "foo")),
               "mvnorm")
  # Unavailable linear-function matrix.
  expect_error(.sk_constrained_beta(m, list()), "mvnorm")
  # glmmTMB/GAMLSS bootstrap path names the alternative engine.
  expect_error(
    .sk_bootstrap_selected_W(structure(list(), class = c("glmmTMB", "glm")),
                             node.emm = NULL, node.labels = "A", which = "trt",
                             inference.scale = "model", averaging.scale = "model",
                             component = NULL, what = NULL, at = NULL,
                             weights = "equal", emm.args = list(),
                             split.criterion = "wald", B = 10),
    "mvnorm")
})

test_that("chisq and effect_size record that no Monte Carlo ran", {
  set.seed(1105)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt, data = d)
  zc <- suppressWarnings(SK(m, which = "trt", engine = "chisq",
                            preflight = "none", seed = 115))
  expect_true(all(zc$stat$B.used == 0))
  expect_true(all(is.na(zc$stat$MCSE)))
  ze <- SK(m, which = "trt", engine = "bootstrap", B = 99,
           criterion = "effect_size", min.effect = 0,
           preflight = "none", seed = 116)
  expect_true(all(ze$stat$B.used == 0))
  expect_true(all(is.na(ze$stat$P.value)))
})

test_that("degenerate EMM covariance stops instead of partitioning", {
  # Unit level: zero and non-finite matrices are refused; valid ones pass.
  expect_error(.sk_check_emm_vcov(matrix(0, 3, 3)), "zero")
  expect_error(.sk_check_emm_vcov(matrix(c(1, NA, 0, 1), 2, 2)), "non-finite")
  expect_silent(.sk_check_emm_vcov(diag(c(0.1, 0.2, 0.3))))
  expect_error(.sk_check_emm_vcov(diag(0, 3)), "zero")
  # Partition entry guard: a zero V never reaches calibration.
  expect_error(
    .sk_partition_generalized(theta = c(1, 2, 3), V = matrix(0, 3, 3),
                              labels = c("a", "b", "c")),
    "zero")
})

test_that("GEE jackknife covariance that was never computed errors clearly", {
  skip_if_not_installed("geepack")
  set.seed(1106)
  d <- expand.grid(trt = factor(LETTERS[1:4]), id = factor(1:10))
  d$y <- rnorm(nrow(d), c(5, 5.2, 6, 5.1)[d$trt], 1)
  # No std.err = "jack": m$geese$vbeta.j1s is identically zero.
  m <- geepack::geeglm(y ~ trt, id = id, data = d, corstr = "exchangeable")
  expect_true(all(diag(m$geese$vbeta.j1s) == 0))
  expect_error(
    SK(m, which = "trt", vcov.method = "vbeta.j1s", engine = "mvnorm",
       B = 99, preflight = "none", seed = 117),
    "jack")
  expect_error(
    SK(m, which = "trt", vcov.method = "vbeta.fij", engine = "mvnorm",
       B = 99, preflight = "none", seed = 117),
    "zero")
  # A computed estimator still works on the same fit.
  z <- SK(m, which = "trt", vcov.method = "robust", engine = "mvnorm",
          B = 99, preflight = "none", seed = 117)
  expect_s3_class(z, "SK.generalized")
})

# SK_sensitivity(): mvnorm vs bootstrap for lm/glm ------------------------------

test_that("SK_sensitivity compares mvnorm vs bootstrap for lm", {
  set.seed(1201)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt, data = d)
  s <- SK_sensitivity(m, which = "trt", methods = c("mvnorm", "bootstrap"),
                     B = 99, preflight = "none", seed = 121)
  expect_s3_class(s, "SK.sensitivity")
  expect_equal(dim(s$pairwise.agreement), c(2, 2))
  expect_true(is.data.frame(s$divergent.nodes))
  out <- capture.output(print(s))
  expect_true(any(grepl("Divergent nodes|No tested node changed", out)))
})

test_that("SK_sensitivity compares mvnorm vs bootstrap for glm", {
  set.seed(1202)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:15)
  d$y <- rpois(nrow(d), c(3, 3.2, 7, 11)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  s <- SK_sensitivity(m, which = "trt", B = 99,
                     averaging.scale = "model", inference.scale = "model",
                     preflight = "none", seed = 122)
  expect_s3_class(s, "SK.sensitivity")
  expect_equal(s$methods, c("mvnorm", "bootstrap"))
  expect_true(is.data.frame(s$divergent.nodes))
})

test_that("SK_sensitivity accepts the calibration comparison for lmerMod", {
  skip_if_not_installed("lme4")
  set.seed(1203)
  d <- expand.grid(trt = factor(LETTERS[1:4]), block = factor(1:6))
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lme4::lmer(y ~ trt + (1 | block), data = d)
  s <- SK_sensitivity(m, which = "trt", methods = c("mvnorm", "bootstrap"),
                     B = 99, preflight = "none", seed = 123)
  expect_s3_class(s, "SK.sensitivity")
  expect_equal(s$methods, c("mvnorm", "bootstrap"))
  # Mixing df methods with calibration methods is an error.
  expect_error(
    SK_sensitivity(m, which = "trt", methods = c("asymptotic", "bootstrap"),
                   B = 99, preflight = "none", seed = 123),
    "mix")
  # The default lmerMod comparison (df methods) is unchanged.
  s2 <- SK_sensitivity(m, which = "trt", methods = "asymptotic",
                      B = 99, preflight = "none", seed = 123)
  expect_s3_class(s2, "SK.sensitivity")
})

test_that("divergent-node reporting lists nodes where decisions differ", {
  set.seed(1204)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
  m <- lm(y ~ trt, data = d)
  z <- SK(m, which = "trt", engine = "mvnorm", B = 99,
          preflight = "none", seed = 124)
  z2 <- z
  flip <- which(z2$stat$Accepted)[1L]
  z2$stat$Accepted[flip] <- !z2$stat$Accepted[flip]
  div <- .sk_sensitivity_divergent_nodes(list(mvnorm = z, bootstrap = z2))
  expect_equal(nrow(div), 1L)
  expect_equal(div$node, z$stat$Node[flip])
  expect_true(all(c("p.a", "p.b", "B.used.a", "B.used.b",
                    "engine.a", "engine.b") %in% names(div)))
  # Identical runs: no divergent nodes.
  expect_equal(nrow(.sk_sensitivity_divergent_nodes(list(a = z, b = z))), 0L)
})
