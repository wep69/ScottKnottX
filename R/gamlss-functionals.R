# GAMLSS derived distribution functionals --------------------------------------

`[.SK.functional.grid` <- function(x, i, ...) {
  if (missing(i)) return(x)
  out <- x
  out$table <- x$table[i, , drop = FALSE]
  out$V <- x$V[i, i, drop = FALSE]
  out$labels <- x$labels[i]
  out
}

#' @export
summary.SK.functional.grid <- function(object, infer = c(TRUE, TRUE), level = .95,
                                       type = NULL, ...) {
  z <- object$table
  crit <- stats::qnorm(1 - (1 - level) / 2)
  z$lower.CL <- z$emmean - crit * z$SE
  z$upper.CL <- z$emmean + crit * z$SE
  z
}

#' @export
vcov.SK.functional.grid <- function(object, ...) object$V

.sk_gamlss_family_name <- function(model) {
  fam <- tryCatch(model$family, error = function(e) NULL)
  if (is.null(fam)) stop("Unable to identify the GAMLSS family.")
  fam <- as.character(fam)[1L]
  sub("\\(.*$", "", fam)
}

.sk_gamlss_fun <- function(prefix, family) {
  if (!requireNamespace("gamlss.dist", quietly = TRUE))
    stop("Package 'gamlss.dist' is required for derived GAMLSS functionals.")
  get0(paste0(prefix, family), envir = asNamespace("gamlss.dist"), mode = "function",
       inherits = FALSE)
}

.sk_call_dist <- function(fun, first.name, first.value, pars) {
  args <- c(setNames(list(first.value), first.name), as.list(pars))
  # Keep only arguments understood by the distribution function, unless it has ...
  fn <- names(formals(fun))
  if (!("..." %in% fn)) args <- args[names(args) %in% fn]
  do.call(fun, args)
}

.sk_gamlss_functional_value <- function(pars, family,
                                        target = c("mean", "median", "quantile", "variance", "exceedance"),
                                        prob = 0.5, threshold = NULL,
                                        quadrature.n = 2048L) {
  target <- match.arg(target)
  qfun <- .sk_gamlss_fun("q", family)
  if (target == "median")
    return(as.numeric(.sk_call_dist(qfun, "p", 0.5, pars))[1L])
  if (target == "quantile")
    return(as.numeric(.sk_call_dist(qfun, "p", prob, pars))[1L])
  if (target == "exceedance") {
    pfun <- .sk_gamlss_fun("p", family)
    if (is.null(threshold) || length(threshold) != 1L || !is.finite(threshold))
      stop("'threshold' must be one finite number for target='exceedance'.")
    return(1 - as.numeric(.sk_call_dist(pfun, "q", threshold, pars))[1L])
  }
  m <- max(256L, as.integer(quadrature.n))
  pp <- (seq_len(m) - 0.5) / m
  qq <- as.numeric(.sk_call_dist(qfun, "p", pp, pars))
  qq <- qq[is.finite(qq)]
  if (length(qq) < 0.95 * m)
    warning("More than 5% of GAMLSS quantile quadrature values were non-finite; inspect the family and fitted parameters.",
            call. = FALSE)
  if (!length(qq)) return(NA_real_)
  if (target == "mean") mean(qq) else stats::var(qq)
}

.sk_num_gradient <- function(fun, pars, rel.step = 1e-5) {
  p <- length(pars)
  g <- numeric(p)
  names(g) <- names(pars)
  f0 <- fun(pars)
  for (j in seq_len(p)) {
    h <- rel.step * max(abs(pars[j]), 1)
    p1 <- p2 <- pars
    p1[j] <- pars[j] + h
    p2[j] <- pars[j] - h
    f1 <- suppressWarnings(fun(p1))
    f2 <- suppressWarnings(fun(p2))
    if (is.finite(f1) && is.finite(f2)) g[j] <- (f1 - f2) / (2 * h)
    else if (is.finite(f1) && is.finite(f0)) g[j] <- (f1 - f0) / h
    else g[j] <- NA_real_
  }
  g
}

.sk_gamlss_functional_grid <- function(model, which, by = NULL,
                                       target = c("mean", "median", "quantile", "variance", "exceedance"),
                                       prob = 0.5, threshold = NULL,
                                       averaging.scale = c("model", "response"),
                                       at = NULL, weights = "equal", emm.args = list(),
                                       quadrature.n = 2048L) {
  target <- match.arg(target)
  averaging.scale <- match.arg(averaging.scale)
  family <- .sk_gamlss_family_name(model)
  pars <- c("mu", "sigma", "nu", "tau")
  grids <- list()

  for (p in pars) {
    e <- tryCatch(.sk_emmeans_base(model, which = which, by = by, what = p,
                                   at = at, weights = weights, emm.args = emm.args,
                                   averaging.scale = averaging.scale),
                  error = function(e) NULL)
    if (is.null(e)) next
    er <- tryCatch(emmeans::regrid(e, transform = "response"), error = function(e) e)
    s <- tryCatch(as.data.frame(summary(er)), error = function(e) NULL)
    V <- tryCatch(as.matrix(stats::vcov(er)), error = function(e) NULL)
    if (is.null(s) || is.null(V) || !nrow(s)) next
    grids[[p]] <- list(emm = er, table = s, V = V)
  }
  if (!length(grids))
    stop("No GAMLSS distribution-parameter EMMs could be constructed for the requested grid.")
  if (is.null(grids$mu))
    stop("A 'mu' parameter grid is required for derived GAMLSS functionals.")

  id.vars <- unique(c(.sk_label_vars(which), by))
  base <- grids$mu$table
  labels <- .sk_make_labels(base, id.vars)
  n <- nrow(base)
  P <- matrix(NA_real_, nrow = n, ncol = length(grids),
              dimnames = list(labels, names(grids)))
  Vp <- vector("list", length(grids)); names(Vp) <- names(grids)

  for (p in names(grids)) {
    tab <- grids[[p]]$table
    lab <- .sk_make_labels(tab, id.vars)
    ii <- match(labels, lab)
    if (anyNA(ii)) stop("GAMLSS parameter EMM grids could not be aligned across distribution parameters.")
    col <- .sk_estimate_column(tab)
    P[, p] <- tab[[col]][ii]
    Vp[[p]] <- grids[[p]]$V[ii, ii, drop = FALSE]
  }

  val <- numeric(n)
  G <- matrix(NA_real_, nrow = n, ncol = ncol(P), dimnames = dimnames(P))
  for (i in seq_len(n)) {
    pi <- P[i, ]
    pi <- pi[is.finite(pi)]
    fun <- function(z) .sk_gamlss_functional_value(
      z, family = family, target = target, prob = prob,
      threshold = threshold, quadrature.n = quadrature.n
    )
    val[i] <- fun(pi)
    gg <- .sk_num_gradient(fun, pi)
    G[i, names(gg)] <- gg
  }

  # emmeans currently exposes parameter-specific covariance grids. Until a
  # stable joint parameter covariance adapter is available for GAMLSS, combine
  # these blocks while explicitly recording the block-diagonal approximation.
  Vf <- matrix(0, n, n, dimnames = list(labels, labels))
  for (p in names(grids)) {
    gp <- G[, p]
    if (any(!is.finite(gp))) next
    Vf <- Vf + (gp %o% gp) * Vp[[p]]
  }
  Vf <- (Vf + t(Vf)) / 2
  se <- sqrt(pmax(diag(Vf), 0))
  tab <- base[, intersect(id.vars, names(base)), drop = FALSE]
  tab$emmean <- val
  tab$SE <- se
  tab$df <- Inf

  structure(list(table = tab, V = Vf, labels = labels, family = family,
                 target = target, prob = prob, threshold = threshold,
                 parameters = P, parameter.grids = grids,
                 covariance.approximation = "block-diagonal across GAMLSS parameters",
                 functional.definition = "functional of natural-scale parameter EMMs"),
            class = "SK.functional.grid")
}
