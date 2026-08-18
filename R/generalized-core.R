# Generalized Scott-Knott engine -------------------------------------------------
#
# This file implements covariance-aware Scott-Knott partitioning for estimated
# marginal means. It is intentionally independent from MaxValue(), which remains
# available for the historical ANOVA/MSE implementation.

.sk_group_letters <- function(k) {
  k <- as.integer(k)
  one <- function(n) {
    out <- character()
    while (n > 0L) {
      n <- n - 1L
      out <- c(letters[(n %% 26L) + 1L], out)
      n <- n %/% 26L
    }
    paste0(out, collapse = "")
  }
  vapply(k, one, character(1))
}

.sk_mvn_draw <- function(B, V) {
  V <- as.matrix(V)
  V <- (V + t(V)) / 2
  ee <- eigen(V, symmetric = TRUE)
  tol <- max(abs(ee$values), 1) * .Machine$double.eps * 100
  if (min(ee$values) < -sqrt(.Machine$double.eps) * max(abs(ee$values), 1)) {
    warning("The EMM covariance matrix is not positive semidefinite within numerical tolerance; negative eigenvalues were truncated for MVN calibration. Inspect SK_diagnostics().",
            call. = FALSE)
  }
  vals <- ifelse(ee$values < tol, 0, ee$values)
  A <- ee$vectors %*% diag(sqrt(pmax(vals, 0)), nrow = length(vals))
  Z <- matrix(stats::rnorm(B * nrow(V)), nrow = B, ncol = nrow(V))
  Z %*% t(A)
}

.sk_candidate_matrix <- function(n) {
  if (n < 2L) return(matrix(numeric(), 0L, n))
  C <- matrix(0, nrow = n - 1L, ncol = n)
  for (j in seq_len(n - 1L)) {
    C[j, seq_len(j)] <- 1 / j
    C[j, (j + 1L):n] <- -1 / (n - j)
  }
  C
}

.sk_candidate_stats <- function(theta, V, split.criterion = c("wald", "between")) {
  split.criterion <- match.arg(split.criterion)
  theta <- as.numeric(theta)
  V <- as.matrix(V)
  V <- (V + t(V)) / 2
  n <- length(theta)
  if (n < 2L) return(data.frame())
  if (!all(dim(V) == c(n, n))) stop("Dimension of V does not match theta.")

  j <- seq_len(n - 1L)
  cs <- cumsum(theta)
  total.theta <- cs[n]
  left.sum <- cs[j]
  right.sum <- total.theta - left.sum
  delta <- left.sum / j - right.sum / (n - j)

  # Efficient c'Vc for every contiguous two-group contrast.  After ordering,
  # prefix[j] is the sum of the j x j upper-left covariance block.
  prefix <- numeric(n)
  prefix[1L] <- V[1L, 1L]
  if (n > 1L) {
    for (k in 2L:n) {
      prefix[k] <- prefix[k - 1L] + 2 * sum(V[k, seq_len(k - 1L)]) + V[k, k]
    }
  }
  rows.prefix <- cumsum(rowSums(V))
  total.V <- sum(V)
  left.V <- prefix[j]
  cross.V <- rows.prefix[j] - left.V
  right.V <- total.V - left.V - 2 * cross.V
  vars <- left.V / j^2 + right.V / (n - j)^2 -
    2 * cross.V / (j * (n - j))
  vars <- pmax(vars, .Machine$double.eps)
  W <- delta^2 / vars
  se <- sqrt(vars)

  between <- left.sum^2 / j + right.sum^2 / (n - j) - total.theta^2 / n
  objective <- if (split.criterion == "wald") W else between

  data.frame(split = j, delta = delta, SE = se, W = W,
             objective = objective, stringsAsFactors = FALSE)
}

.sk_effect_value <- function(delta, theta, effect.scale = c("absolute", "relative")) {
  effect.scale <- match.arg(effect.scale)
  if (effect.scale == "absolute") return(abs(delta))
  denom <- max(abs(mean(theta)), sqrt(.Machine$double.eps))
  abs(delta) / denom
}

.sk_with_seed <- function(seed, code) {
  if (is.null(seed)) return(force(code))
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  on.exit({
    if (had) assign(".Random.seed", old, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  set.seed(seed)
  force(code)
}

.sk_estimate_column <- function(x) {
  preferred <- c("emmean", "response", "prob", "rate", "mean", "mu",
                 "sigma", "nu", "tau")
  hit <- preferred[preferred %in% names(x)]
  if (length(hit)) return(hit[1L])
  excluded <- c("SE", "df", "lower.CL", "upper.CL", "asymp.LCL", "asymp.UCL",
                "t.ratio", "z.ratio", "p.value")
  num <- names(x)[vapply(x, is.numeric, logical(1))]
  num <- setdiff(num, excluded)
  if (!length(num)) stop("Unable to identify the estimated marginal mean column.")
  num[1L]
}

.sk_ci_columns <- function(x) {
  lo <- c("lower.CL", "asymp.LCL", "lower.HPD")
  hi <- c("upper.CL", "asymp.UCL", "upper.HPD")
  lo <- lo[lo %in% names(x)]
  hi <- hi[hi %in% names(x)]
  list(lower = if (length(lo)) lo[1L] else NULL,
       upper = if (length(hi)) hi[1L] else NULL)
}

.sk_label_vars <- function(which) {
  unique(all.vars(stats::as.formula(paste("~", which))))
}

.sk_make_labels <- function(df, vars) {
  vars <- vars[vars %in% names(df)]
  if (!length(vars)) return(rownames(df))
  apply(df[, vars, drop = FALSE], 1L, function(z) paste(z, collapse = ":"))
}

.sk_regrid_response <- function(emm) {
  tryCatch(emmeans::regrid(emm, transform = "response"), error = function(e) emm)
}

.sk_replicates <- function(model, vars, target.df) {
  if (!length(vars)) return(rep(NA_integer_, nrow(target.df)))
  mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  if (is.null(mf) || !all(vars %in% names(mf))) return(rep(NA_integer_, nrow(target.df)))
  key <- interaction(mf[, vars, drop = FALSE], drop = TRUE, lex.order = TRUE)
  counts <- table(key)
  tkey <- interaction(target.df[, vars, drop = FALSE], drop = TRUE, lex.order = TRUE)
  as.integer(counts[as.character(tkey)])
}

#' Extract a tidy Scott-Knott result table
#' @param x An `SK`, `SK.generalized`, `SK.by`, or `SK.list` object.
#' @param ... Additional arguments (currently unused).
#' @export
SK_table <- function(x, ...) {
  if (inherits(x, "SK.list"))
    return(lapply(x$analyses, SK_table, ...))
  if (inherits(x, "SK.by")) return(x$table)
  if (inherits(x, "SK.generalized")) return(x$table)
  if (inherits(x, "SK")) return(x$out$Result)
  stop("Use only with 'SK' objects.")
}

