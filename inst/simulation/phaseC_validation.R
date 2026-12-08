# ScottKnottX Phase C Monte Carlo validation -----------------------------------
# New adapters: geeglm, betareg, clm/clmm, and factor effects in mgcv::gam.
#
# Recommended confirmatory run (local workstation):
#   Sys.setenv(SKX_NREP = 1000, SKX_B = 1999, SKX_CORES = 6)
#   source(system.file("simulation", "phaseC_validation.R", package="ScottKnottX"))
#
# A development run can use NREP=100 and B=499. Seeds and scenario definitions
# are fixed below to make reruns comparable across package revisions.

nrep <- as.integer(Sys.getenv("SKX_NREP", "250"))
B <- as.integer(Sys.getenv("SKX_B", "999"))
cores <- as.integer(Sys.getenv("SKX_CORES", "1"))
outdir <- Sys.getenv("SKX_OUTDIR", file.path(getwd(), "skx-phaseC-results"))
dir.create(outdir, recursive = TRUE, showWarnings = FALSE)

required <- c("ScottKnottX", "geepack", "betareg", "ordinal", "mgcv")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Install required package(s): ", paste(missing, collapse = ", "))
for (pkg in required) library(pkg, character.only = TRUE)

ari <- function(a, b) {
  tab <- table(a, b)
  n <- sum(tab)
  if (n < 2) return(1)
  choose2 <- function(x) x * (x - 1) / 2
  A <- sum(choose2(rowSums(tab))); B0 <- sum(choose2(colSums(tab)))
  index <- sum(choose2(tab)); total <- choose2(n)
  expected <- A * B0 / total
  maxidx <- (A + B0) / 2
  if (abs(maxidx - expected) < .Machine$double.eps) return(1)
  (index - expected) / (maxidx - expected)
}

align_groups <- function(z, trt_levels) {
  tab <- SK_table(z)
  nm <- if ("trt" %in% names(tab)) as.character(tab$trt) else rownames(tab)
  g <- tab$SK.numeric.group
  out <- setNames(rep(NA_integer_, length(trt_levels)), trt_levels)
  out[nm] <- g
  unname(out)
}

partition_metrics <- function(pred, truth) {
  ok <- all(is.finite(pred))
  if (!ok) return(data.frame(K = NA, exact = NA, ARI = NA, over = NA, under = NA,
                             any_split = NA, any_true_split = NA, any_false_split = NA,
                             pair_sensitivity = NA, pair_specificity = NA))
  Kp <- length(unique(pred)); Kt <- length(unique(truth))
  same.p <- outer(pred, pred, `==`); same.t <- outer(truth, truth, `==`)
  ii <- upper.tri(same.p)
  true_same <- same.t[ii]
  true_diff <- !true_same
  pred_same <- same.p[ii]
  false_split <- true_same & !pred_same
  true_split <- true_diff & !pred_same
  pair.sens <- if (any(true_diff)) mean(!pred_same[true_diff]) else NA_real_
  pair.spec <- if (any(true_same)) mean(pred_same[true_same]) else NA_real_
  exact <- identical(same.p, same.t)
  data.frame(K = Kp, exact = exact, ARI = ari(pred, truth),
             over = Kp > Kt, under = Kp < Kt, any_split = Kp > 1,
             any_true_split = if (any(true_diff)) any(true_split) else NA,
             any_false_split = if (any(true_same)) any(false_split) else FALSE,
             pair_sensitivity = pair.sens, pair_specificity = pair.spec)
}

run_one <- function(scenario, r) {
  data_seed <- scenario$seed + r
  analysis_seed <- scenario$seed + 100000L + r
  set.seed(data_seed)
  t0 <- proc.time()[[3L]]
  fit <- tryCatch(scenario$simulate_fit(), error = function(e) e)
  if (inherits(fit, "error")) {
    return(data.frame(scenario = scenario$name, replicate = r, data_seed = data_seed,
                      analysis_seed = analysis_seed, elapsed_sec = proc.time()[[3L]] - t0,
                      status = "fit_error", message = conditionMessage(fit), K = NA,
                      exact = NA, ARI = NA, over = NA, under = NA, any_split = NA,
                      any_true_split = NA, any_false_split = NA,
                      pair_sensitivity = NA, pair_specificity = NA))
  }
  z <- tryCatch(scenario$analyse(fit, analysis_seed), error = function(e) e)
  if (inherits(z, "error")) {
    return(data.frame(scenario = scenario$name, replicate = r, data_seed = data_seed,
                      analysis_seed = analysis_seed, elapsed_sec = proc.time()[[3L]] - t0,
                      status = "analysis_error", message = conditionMessage(z), K = NA,
                      exact = NA, ARI = NA, over = NA, under = NA, any_split = NA,
                      any_true_split = NA, any_false_split = NA,
                      pair_sensitivity = NA, pair_specificity = NA))
  }
  pred <- align_groups(z, scenario$levels)
  met <- partition_metrics(pred, scenario$truth)
  cbind(data.frame(scenario = scenario$name, replicate = r, data_seed = data_seed,
                   analysis_seed = analysis_seed, elapsed_sec = proc.time()[[3L]] - t0,
                   status = "ok", message = ""), met)
}

ar1_errors <- function(ncluster, ntime, rho = .5, sd = .7) {
  out <- matrix(0, ncluster, ntime)
  out[, 1] <- rnorm(ncluster, 0, sd / sqrt(1 - rho^2))
  if (ntime > 1) for (j in 2:ntime) out[, j] <- rho * out[, j - 1] + rnorm(ncluster, 0, sd)
  out
}

make_gee <- function(name, ncluster, corstr, null = FALSE, seed, vcov.method = "robust",
                     std.err = "san.se") {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  mu <- if (null) rep(5, 4) else c(5, 5, 6.2, 7.8)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         id <- factor(seq_len(ncluster)); trt.id <- factor(rep(lev, length.out = ncluster), levels = lev)
         d <- expand.grid(time = 1:5, id = id); d <- d[order(d$id, d$time), ]
         d$trt <- trt.id[as.integer(d$id)]
         e <- ar1_errors(ncluster, 5, rho = .55, sd = .6)
         d$y <- mu[d$trt] + .18 * d$time + as.vector(t(e))
         # Jackknife covariance slots are only populated by the matching
         # std.err: vbeta.j1s needs std.err = "j1s", vbeta.fij needs
         # std.err = "fij". std.err = "jack" makes summary()/vcov() use
         # jackknife standard errors but leaves the named slots zero, so
         # emmeans(vcov.method = "vbeta.j1s"/"vbeta.fij") would return SE = 0
         # (see working/logs/24-gee-jackknife-std-err.R,
         # 24b-gee-jackknife-geepack.R, 24c-gee-jackknife-confirm.R/.log).
         geepack::geeglm(y ~ trt + time, id = id, data = d, family = gaussian(),
                         corstr = corstr, std.err = std.err)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", vcov.method = vcov.method, engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_beta <- function(name, nper, null = FALSE, heterophi = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  mu0 <- if (null) rep(.45, 4) else c(.25, .25, .52, .76)
  phi0 <- if (heterophi) c(12, 35, 18, 45) else rep(25, 4)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(trt = factor(lev, levels = lev), rep = seq_len(nper))
         mu <- mu0[d$trt]; phi <- phi0[d$trt]
         d$y <- rbeta(nrow(d), mu * phi, (1 - mu) * phi)
         betareg::betareg(y ~ trt | trt, data = d)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", target = "mean", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_beta_precision <- function(name, nper, null = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  phi0 <- if (null) rep(22, 4) else c(14, 14, 30, 58)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(trt = factor(lev, levels = lev), rep = seq_len(nper))
         mu <- rep(.5, nrow(d)); phi <- phi0[d$trt]
         d$y <- rbeta(nrow(d), mu * phi, (1 - mu) * phi)
         betareg::betareg(y ~ 1 | trt, data = d)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", target = "precision", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_ordinal <- function(name, nper, null = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  eta0 <- if (null) rep(0, 4) else c(-.7, -.7, .35, 1.15)
  cuts <- c(-1, -.25, .5, 1.25)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(trt = factor(lev, levels = lev), rep = seq_len(nper))
         latent <- eta0[d$trt] + rlogis(nrow(d))
         d$score <- ordered(cut(latent, c(-Inf, cuts, Inf), labels = 1:5))
         ordinal::clm(score ~ trt, data = d, link = "logit", Hess = TRUE)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", target = "mean_class", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_gam <- function(name, nper, null = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  mu0 <- if (null) rep(4, 4) else c(4, 4, 5.35, 6.8)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(trt = factor(lev, levels = lev), rep = seq_len(nper))
         d$x <- runif(nrow(d), 0, 2*pi)
         d$y <- mu0[d$trt] + sin(d$x) + .25 * cos(2*d$x) + rnorm(nrow(d), 0, .65)
         mgcv::gam(y ~ trt + s(x, k = 8), data = d, method = "REML")
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", engine = "mvnorm", B = B,
                                preflight = "none", seed = analysis_seed))
}


r_xbeta_fixed <- function(n, mu, phi, nu = .12) {
  # XBeta(mu, phi, nu) uses mu on the extended interval [-nu, 1 + nu].
  # Transform the requested extended-scale mean to the unit-beta mean before
  # stretching and censoring.
  mu01 <- (mu + nu) / (1 + 2 * nu)
  u <- rbeta(n, mu01 * phi, (1 - mu01) * phi)
  pmin(1, pmax(0, (1 + 2 * nu) * u - nu))
}

make_beta_boundary <- function(name, nper, null = FALSE, seed, nu = .12) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  mu0 <- if (null) rep(.48, 4) else c(.24, .24, .52, .78)
  phi0 <- rep(16, 4)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(trt = factor(lev, levels = lev), rep = seq_len(nper))
         mu <- mu0[d$trt]; phi <- phi0[d$trt]
         d$y <- r_xbeta_fixed(nrow(d), mu, phi, nu = nu)
         betareg::betareg(y ~ trt, data = d, dist = "xbeta", nu = nu)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", target = "mean", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_ordinal_k <- function(name, nper, ncat = 5L, null = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  eta0 <- if (null) rep(0, 4) else c(-.75, -.75, .35, 1.20)
  cuts <- seq(-1.25, 1.25, length.out = ncat - 1L)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(trt = factor(lev, levels = lev), rep = seq_len(nper))
         latent <- eta0[d$trt] + rlogis(nrow(d))
         d$score <- ordered(cut(latent, c(-Inf, cuts, Inf), labels = seq_len(ncat)))
         ordinal::clm(score ~ trt, data = d, link = "logit", Hess = TRUE)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", target = "mean_class", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_clmm <- function(name, ncluster, null = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  eta0 <- if (null) rep(0, 4) else c(-.70, -.70, .35, 1.15)
  cuts <- c(-.9, -.2, .5, 1.2)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         d <- expand.grid(block = factor(seq_len(ncluster)), trt = factor(lev, levels = lev), rep = 1:2)
         b <- rnorm(ncluster, 0, .65)
         latent <- eta0[d$trt] + b[d$block] + rlogis(nrow(d))
         d$score <- ordered(cut(latent, c(-Inf, cuts, Inf), labels = 1:5))
         ordinal::clmm(score ~ trt + (1 | block), data = d, link = "logit", Hess = TRUE, nAGQ = 1)
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", target = "mean_class", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

make_gee_binary <- function(name, ncluster, null = FALSE, seed) {
  lev <- LETTERS[1:4]; truth <- if (null) rep(1L, 4) else c(1L, 1L, 2L, 3L)
  eta0 <- if (null) rep(-.2, 4) else c(-1.0, -1.0, .15, 1.1)
  list(name = name, seed = seed, levels = lev, truth = truth,
       simulate_fit = function() {
         id <- factor(seq_len(ncluster)); trt.id <- factor(rep(lev, length.out = ncluster), levels = lev)
         d <- expand.grid(time = 1:6, id = id); d <- d[order(d$id, d$time), ]
         d$trt <- trt.id[as.integer(d$id)]
         u <- rnorm(ncluster, 0, .65)
         pr <- plogis(eta0[d$trt] + .08 * d$time + u[d$id])
         d$y <- rbinom(nrow(d), 1, pr)
         geepack::geeglm(y ~ trt + time, id = id, data = d, family = binomial(), corstr = "exchangeable")
       },
       analyse = function(m, analysis_seed) SK(m, which = "trt", vcov.method = "robust", engine = "mvnorm",
                                B = B, preflight = "none", seed = analysis_seed))
}

scenarios <- list(
  make_gee("GEE_null_12clusters_exchangeable", 12, "exchangeable", TRUE, 31001),
  make_gee("GEE_alt_12clusters_exchangeable", 12, "exchangeable", FALSE, 31002),
  make_gee("GEE_null_12clusters_exchangeable_naive", 12, "exchangeable", TRUE, 31007, "naive"),
  make_gee("GEE_alt_12clusters_exchangeable_naive", 12, "exchangeable", FALSE, 31008, "naive"),
  make_gee("GEE_null_12clusters_exchangeable_j1s", 12, "exchangeable", TRUE, 31009, "vbeta.j1s", "j1s"),
  make_gee("GEE_alt_12clusters_exchangeable_j1s", 12, "exchangeable", FALSE, 31010, "vbeta.j1s", "j1s"),
  make_gee("GEE_null_12clusters_exchangeable_fij", 12, "exchangeable", TRUE, 31011, "vbeta.fij", "fij"),
  make_gee("GEE_alt_12clusters_exchangeable_fij", 12, "exchangeable", FALSE, 31012, "vbeta.fij", "fij"),
  make_gee("GEE_null_24clusters_ar1", 24, "ar1", TRUE, 31003),
  make_gee("GEE_alt_24clusters_ar1", 24, "ar1", FALSE, 31004),
  make_gee("GEE_null_48clusters_independence", 48, "independence", TRUE, 31005),
  make_gee("GEE_alt_48clusters_independence", 48, "independence", FALSE, 31006),
  make_beta("Beta_null_n25", 25, TRUE, FALSE, 32001),
  make_beta("Beta_alt_n25", 25, FALSE, FALSE, 32002),
  make_beta("Beta_null_heterophi_n50", 50, TRUE, TRUE, 32003),
  make_beta("Beta_alt_heterophi_n50", 50, FALSE, TRUE, 32004),
  make_beta_precision("Beta_precision_null_n50", 50, TRUE, 32007),
  make_beta_precision("Beta_precision_alt_n50", 50, FALSE, 32008),
  make_beta_boundary("Beta_boundary_null_n60", 60, TRUE, 32005),
  make_beta_boundary("Beta_boundary_alt_n60", 60, FALSE, 32006),
  make_ordinal("Ordinal_null_n40", 40, TRUE, 33001),
  make_ordinal("Ordinal_alt_n40", 40, FALSE, 33002),
  make_ordinal("Ordinal_null_n100", 100, TRUE, 33003),
  make_ordinal("Ordinal_alt_n100", 100, FALSE, 33004),
  make_ordinal_k("Ordinal3_null_n70", 70, 3, TRUE, 33005),
  make_ordinal_k("Ordinal3_alt_n70", 70, 3, FALSE, 33006),
  make_ordinal_k("Ordinal7_null_n70", 70, 7, TRUE, 33007),
  make_ordinal_k("Ordinal7_alt_n70", 70, 7, FALSE, 33008),
  make_clmm("CLMM_null_12clusters", 12, TRUE, 33101),
  make_clmm("CLMM_alt_12clusters", 12, FALSE, 33102),
  make_clmm("CLMM_null_36clusters", 36, TRUE, 33103),
  make_clmm("CLMM_alt_36clusters", 36, FALSE, 33104),
  make_gee_binary("GEE_binomial_null_40clusters", 40, TRUE, 31101),
  make_gee_binary("GEE_binomial_alt_40clusters", 40, FALSE, 31102),
  make_gam("GAM_null_n35", 35, TRUE, 34001),
  make_gam("GAM_alt_n35", 35, FALSE, 34002),
  make_gam("GAM_null_n80", 80, TRUE, 34003),
  make_gam("GAM_alt_n80", 80, FALSE, 34004)
)

jobs <- expand.grid(s = seq_along(scenarios), r = seq_len(nrep))
worker <- function(i) run_one(scenarios[[jobs$s[i]]], jobs$r[i])
if (.Platform$OS.type != "windows" && cores > 1L) {
  ans <- parallel::mclapply(seq_len(nrow(jobs)), worker, mc.cores = cores)
} else {
  ans <- lapply(seq_len(nrow(jobs)), worker)
}
raw <- do.call(rbind, ans)

rate_mcse <- function(x) {
  x <- x[is.finite(x)]
  if (!length(x)) return(NA_real_)
  p <- mean(x)
  sqrt(p * (1 - p) / length(x))
}

summarize_one <- function(d) {
  ok <- d[d$status == "ok", , drop = FALSE]
  isnull <- grepl("_null_", d$scenario[1])
  data.frame(
    scenario = d$scenario[1], requested = nrow(d), successful = nrow(ok),
    failure_rate = 1 - nrow(ok)/nrow(d), mean_elapsed_sec = if (nrow(ok)) mean(ok$elapsed_sec) else NA_real_,
    complete_null_FWER = if (isnull && nrow(ok)) mean(ok$any_false_split) else NA_real_,
    complete_null_FWER_MCSE = if (isnull && nrow(ok)) rate_mcse(ok$any_false_split) else NA_real_,
    partial_null_false_split = if (!isnull && nrow(ok)) mean(ok$any_false_split) else NA_real_,
    partial_null_false_split_MCSE = if (!isnull && nrow(ok)) rate_mcse(ok$any_false_split) else NA_real_,
    power_any_true_split = if (!isnull && nrow(ok)) mean(ok$any_true_split) else NA_real_,
    power_MCSE = if (!isnull && nrow(ok)) rate_mcse(ok$any_true_split) else NA_real_,
    exact_partition = if (nrow(ok)) mean(ok$exact) else NA_real_,
    exact_partition_MCSE = if (nrow(ok)) rate_mcse(ok$exact) else NA_real_,
    K_recovery = if (nrow(ok)) mean(ok$over == FALSE & ok$under == FALSE) else NA_real_,
    K_recovery_MCSE = if (nrow(ok)) rate_mcse(ok$over == FALSE & ok$under == FALSE) else NA_real_,
    mean_K = if (nrow(ok)) mean(ok$K) else NA_real_,
    mean_ARI = if (nrow(ok)) mean(ok$ARI) else NA_real_,
    oversegmentation = if (nrow(ok)) mean(ok$over) else NA_real_,
    undersegmentation = if (nrow(ok)) mean(ok$under) else NA_real_,
    pair_sensitivity = if (nrow(ok) && any(is.finite(ok$pair_sensitivity))) mean(ok$pair_sensitivity, na.rm = TRUE) else NA_real_,
    pair_specificity = if (nrow(ok) && any(is.finite(ok$pair_specificity))) mean(ok$pair_specificity, na.rm = TRUE) else NA_real_
  )
}
summary <- do.call(rbind, lapply(split(raw, raw$scenario), summarize_one))

utils::write.csv(raw, file.path(outdir, "phaseC_raw.csv"), row.names = FALSE)
utils::write.csv(summary, file.path(outdir, "phaseC_summary.csv"), row.names = FALSE)
saveRDS(list(raw = raw, summary = summary, scenarios = lapply(scenarios, function(z) z[c("name","seed","levels","truth")]),
             sessionInfo = utils::sessionInfo(), nrep = nrep, B = B),
        file.path(outdir, "phaseC_results.rds"))
writeLines(capture.output(utils::sessionInfo()), file.path(outdir, "sessionInfo.txt"))
print(summary)
