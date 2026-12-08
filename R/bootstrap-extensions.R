# Constraint-based bootstrap extensions (Phase 3, Part B) ---------------------
# Class-specific adapters for the constraint-based parametric bootstrap
# motor in generalized-engine.R (.sk_constrained_beta() /
# .sk_bootstrap_selected_W()). The motor itself is unchanged; these helpers
# only supply, per class, the (beta, V) pair that the EMM linear-function
# matrix constrains, and the restricted simulation that the motor needs.
# A class is added here only after its full round trip was validated
# empirically (see working/logs/24d-gam-betareg-roundtrip.R): constrained
# beta -> restricted simulation -> refit -> EMMs that come back (nearly)
# equal under the node null.
#
# GAM needs no adapter: mgcv::gam objects have class c("gam", "glm", "lm"),
# so the generic lm/glm branches already cover them (full coefficient
# vector, including smooth coefficients; simulate() dispatches to
# stats::simulate.lm, which uses fitted.values). The smoothing parameters
# are re-estimated on every refit, which is part of the procedure; the
# round trip still preserves the null (refit EMM spread 0.33-0.51 against
# an original spread of 5.90, mean SE ~0.3; see the log above).
#
# glmmTMB is NOT adapted here: its linfct has no stable map to the model
# coefficients (cond/zi/disp share bare coefficient names; response/cmean
# linfcts are identity regrids with empty column names), and
# simulate.glmmTMB() always simulates from the fitted parameters (its
# signature has no newparams argument; extra arguments are silently
# absorbed by ...). See working/logs/24-glmmTMB-map.R and
# 24b/24c-glmmTMB-*.R/.log.

# betareg: only the MEAN submodel enters the link-scale EMM linfct -----------
# emmeans(mode = "link") returns a linfct over the mean coefficients only
# (4 of 8 columns for a y ~ trt | trt fit); the precision coefficients are
# nuisance parameters held at their fitted values. The bootstrap is
# therefore available only for target = "link": the mean/precision/
# variance/quantile targets force response-scale averaging, which the
# linear-constraint motor cannot express (see the scale gate in
# .sk_bootstrap_selected_W() and the guard in SK.betareg()).
.sk_betareg_mean_beta_vcov <- function(model) {
  b <- model$coefficients$mean
  if (is.null(b) || !length(b))
    stop("Could not recover the betareg mean coefficients.", call. = FALSE)
  V <- tryCatch(as.matrix(stats::vcov(model)), error = function(e) NULL)
  if (is.null(V) || !all(names(b) %in% rownames(V)) ||
      !all(is.finite(V[names(b), names(b), drop = FALSE])))
    stop("Could not recover the betareg mean-coefficient covariance block.",
         call. = FALSE)
  list(beta = as.numeric(b), names = names(b),
       V = V[names(b), names(b), drop = FALSE])
}

# Restricted simulation for betareg -------------------------------------------
# simulate.betareg() calls predict(object, type = "parameter"), which for
# the beta family reads the mean from object$fitted.values and the
# precision from coefficients$precision. Restricting only the coefficients
# is therefore silently ignored (verified empirically: the simulated data
# kept the original treatment differences); the restriction must be
# imposed on fitted.values through the mean link inverse, while the
# precision coefficients stay at their fitted values.
.sk_betareg_simulate_constrained <- function(model, beta0, nsim) {
  if (!is.null(model$dist) && !identical(model$dist, "beta"))
    stop("Constraint-based bootstrap for betareg currently supports only the beta family (dist = \"beta\").",
         call. = FALSE)
  bnames <- names(model$coefficients$mean)
  if (is.null(bnames) || length(beta0) != length(bnames))
    stop("Restricted betareg mean coefficients do not match the fitted model.",
         call. = FALSE)
  names(beta0) <- bnames
  m0 <- model
  m0$coefficients$mean <- beta0
  X <- tryCatch(stats::model.matrix(model, model = "mean"),
                error = function(e) NULL)
  if (is.null(X))
    stop("Could not recover the betareg mean model matrix.", call. = FALSE)
  off <- model$offset$mu
  if (is.null(off)) off <- rep(0, nrow(X))
  eta <- drop(X %*% beta0 + off)
  linkinv <- model$link$mean$linkinv
  if (!is.function(linkinv))
    stop("Could not recover the betareg mean link inverse.", call. = FALSE)
  m0$fitted.values <- as.numeric(linkinv(eta))
  as.data.frame(stats::simulate(m0, nsim = nsim))
}
