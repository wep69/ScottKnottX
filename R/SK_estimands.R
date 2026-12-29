# Public estimands-plus-covariance entry point --------------------------------
# Thin wrapper over the internal generalized partition engine, for callers
# that already hold estimand estimates and their joint covariance matrix
# (for example bootstrap estimands from another package) and have no model
# object to dispatch SK() on. theta must already be on the inference scale
# named by `scale`; no transformation is applied here.

#' Scott-Knott grouping letters for estimands with a covariance matrix
#'
#' Partitions a vector of estimand estimates into Scott-Knott groups using
#' their joint covariance matrix, with the same covariance-aware engine used
#' for estimated marginal means. This is the entry point for estimands that
#' do not come from a fitted model object (for example bootstrap estimands
#' such as germinability fractions or median times from another package).
#'
#' @param theta Numeric vector of estimand estimates, already on the
#'   inference scale named by \code{scale} (for example logit for a
#'   fraction, log for a positive time). No transformation is applied.
#' @param vcov Joint covariance matrix of \code{theta} on the same scale,
#'   square with dimension \code{length(theta)}. It is symmetrised; if it
#'   is not positive semidefinite beyond numerical tolerance (as can happen
#'   with pairwise-complete bootstrap covariances), negative eigenvalues are
#'   clipped to zero, a warning is issued, and the correction is recorded
#'   in the result.
#' @param labels Labels for the estimands; defaults to \code{names(theta)}
#'   or \code{E1, E2, ...}.
#' @param scale Name of the inference scale \code{theta} and \code{vcov}
#'   are on (for example \code{"identity"}, \code{"logit"}, \code{"log"}).
#'   Recorded in the result; never used to transform the inputs.
#' @param sig.level Significance level for accepting a split.
#' @param engine Calibration engine: \code{"mvnorm"} (default, adaptive
#'   Monte Carlo under the multivariate-normal null) or \code{"chisq"}
#'   (uncalibrated, not recommended for confirmatory work). The constrained
#'   bootstrap engine of \code{\link{SK}} needs a model object and is not
#'   available here.
#' @param seed Optional seed for the Monte Carlo calibration; the caller's
#'   RNG state is restored.
#' @param direction Which end receives letter \code{"a"}:
#'   \code{"decreasing"} (default, largest theta is \code{"a"}) or
#'   \code{"increasing"} (smallest theta is \code{"a"}, for estimands where
#'   smaller is better, such as median germination time).
#' @param B Optional fixed Monte Carlo size; \code{NULL} uses the adaptive
#'   defaults of the generalized engine.
#'
#' @return An object of class \code{SK.estimands}: a list with \code{table}
#'   (label, theta, SE, group, letter, in input order), named \code{letters}
#'   and \code{group} vectors, the node-test table \code{stat}, clusters
#'   \code{clus}, and the recorded \code{scale}, \code{direction},
#'   \code{sig.level}, \code{engine}, \code{seed}, the covariance matrix
#'   actually used (\code{vcov}, after any PSD correction) and \code{psd}
#'   diagnostics.
#'
#' @details Letters are a summary of the partition on the inference scale;
#'   intervals for the estimands themselves remain authoritative. The
#'   mvnorm calibration assumes approximate multivariate normality of
#'   \code{theta} on that scale, which can be optimistic with few
#'   experimental units. Multiplicity across different estimands is the
#'   caller's responsibility: each call is one family.
#'
#' @examples
#' theta <- c(A = 0.2, B = 0.25, C = 1.4, D = 1.5)
#' V <- diag(0.01, 4); V[1, 2] <- V[2, 1] <- 0.003
#' SK_estimands(theta, V, scale = "logit", seed = 1)
#' SK_estimands(theta, V, scale = "log", direction = "increasing", seed = 1)
#'
#' @export
SK_estimands <- function(theta, vcov, labels = NULL, scale = "identity",
                         sig.level = 0.05,
                         engine = c("mvnorm", "chisq"),
                         seed = NULL,
                         direction = c("decreasing", "increasing"),
                         B = NULL) {
  engine <- match.arg(engine)
  direction <- match.arg(direction)
  theta.names <- names(theta)
  theta <- as.numeric(theta)
  n <- length(theta)
  if (n < 1L) stop("'theta' must contain at least one estimand.", call. = FALSE)
  if (!all(is.finite(theta)))
    stop("'theta' contains non-finite values; no partition was produced.",
         call. = FALSE)
  if (is.null(labels)) labels <- theta.names
  if (is.null(labels)) labels <- paste0("E", seq_len(n))
  labels <- as.character(labels)
  if (length(labels) != n || anyNA(labels) || anyDuplicated(labels))
    stop("'labels' must be ", n, " unique non-missing labels.", call. = FALSE)
  scale <- as.character(scale)[1L]
  if (is.na(scale) || !nzchar(scale))
    stop("'scale' must name the inference scale of 'theta'.", call. = FALSE)
  if (!is.numeric(sig.level) || length(sig.level) != 1L ||
      !is.finite(sig.level) || sig.level <= 0 || sig.level >= 1)
    stop("'sig.level' must be a single number in (0, 1).", call. = FALSE)

  V <- as.matrix(vcov)
  if (!is.numeric(V) || !all(dim(V) == c(n, n)))
    stop("'vcov' must be a numeric ", n, " x ", n, " matrix.", call. = FALSE)
  if (!all(is.finite(V)))
    stop("'vcov' contains non-finite values; no partition was produced.",
         call. = FALSE)
  asym <- max(abs(V - t(V)))
  V <- (V + t(V)) / 2
  if (any(diag(V) <= 0))
    stop("'vcov' has non-positive diagonal entries, so no standard error ",
         "is available; no partition was produced.", call. = FALSE)

  ## PSD validation: clip negative eigenvalues beyond numerical tolerance,
  ## with a warning and a record (pairwise-complete bootstrap covariances
  ## can be non-PSD).
  ee <- eigen(V, symmetric = TRUE)
  tol <- max(abs(ee$values), .Machine$double.eps) * 1e-10
  clipped <- ee$values < -tol
  psd <- list(min.eigenvalue = min(ee$values), clipped = any(clipped),
              asymmetry = asym)
  if (any(clipped)) {
    warning("'vcov' is not positive semidefinite (minimum eigenvalue ",
            format(min(ee$values), digits = 3),
            "); negative eigenvalues were clipped to zero before ",
            "partitioning. This can happen with pairwise-complete ",
            "bootstrap covariances; inspect the estimand replicates.",
            call. = FALSE)
    vals <- pmax(ee$values, 0)
    V <- ee$vectors %*% diag(vals, nrow = n) %*% t(ee$vectors)
    V <- (V + t(V)) / 2
    if (any(diag(V) <= 0))
      stop("PSD correction left non-positive variances; no partition ",
           "was produced.", call. = FALSE)
  }
  dimnames(V) <- list(labels, labels)

  if (n == 1L) {
    grp <- 1L; stat <- data.frame(); clus <- character()
  } else {
    work <- if (direction == "decreasing") theta else -theta
    ord <- order(work, decreasing = TRUE)
    part <- .sk_partition_generalized(
      work[ord], V[ord, ord, drop = FALSE], labels[ord],
      sig.level = sig.level, engine = engine, B = B, seed = seed)
    grp <- integer(n); grp[ord] <- part$group
    stat <- part$stat; clus <- part$clus
  }
  letters.g <- .sk_group_letters(grp)
  names(grp) <- labels; names(letters.g) <- labels
  tab <- data.frame(label = labels, theta = theta, SE = sqrt(diag(V)),
                    group = unname(grp), letter = unname(letters.g),
                    stringsAsFactors = FALSE)
  structure(list(table = tab, letters = letters.g, group = grp,
                 stat = stat, clus = clus, theta = stats::setNames(theta, labels),
                 vcov = V, scale = scale, direction = direction,
                 sig.level = sig.level, engine = engine, seed = seed,
                 psd = psd),
            class = c("SK.estimands", "list"))
}

#' @export
print.SK.estimands <- function(x, ...) {
  cat("Scott-Knott groups for estimands (scale:", x$scale,
      "| direction:", x$direction,
      "| engine:", x$engine,
      "| sig.level:", x$sig.level, ")\n")
  tab <- x$table[order(x$table$group, -x$table$theta), , drop = FALSE]
  print(tab, row.names = FALSE)
  if (isTRUE(x$psd$clipped))
    cat("Note: 'vcov' was not positive semidefinite; negative eigenvalues",
        "were clipped (see $psd).\n")
  invisible(x)
}
