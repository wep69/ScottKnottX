# S3 adapters for generalized models ------------------------------------------

# Compatibility-preserving wrappers -------------------------------------------

# Methods for generalized result objects --------------------------------------

plot.SK.generalized <- function(x, ...) {
  p <- SK_plot(x, ...)
  print(p)
  invisible(p)
}

print.SK.by <- function(x, digits = 4L, ...) {
  cat("Generalized Scott-Knott clustering by:", paste(x$by, collapse = ", "), "\n")
  cat("Engine:", x$engine, " | significance level:", x$sig.level, "\n")
  approx <- unique(unlist(lapply(x$strata, function(s) s$estimand$covariance.approximation)))
  if (length(approx)) cat("Covariance approximation:", paste(approx, collapse = "; "), "\n")
  cat("\n")
  for (nm in names(x$strata)) {
    cat("===== ", nm, " =====\n", sep = "")
    print(x$strata[[nm]]$table, digits = digits, ...)
    cat("\n")
  }
  invisible(x)
}

summary.SK.by <- function(object, ...) {
  print.SK.by(object, ...)
  invisible(object)
}

plot.SK.by <- function(x, stratum = NULL, ...) {
  if (is.null(stratum)) {
    p <- SK_plot(x, ...)
  } else if (is.character(stratum)) {
    if (!stratum %in% names(x$strata)) stop("Unknown stratum.")
    p <- SK_plot(x$strata[[stratum]], ...)
  } else {
    stratum <- as.integer(stratum)[1L]
    if (stratum < 1L || stratum > length(x$strata)) stop("Invalid stratum index.")
    p <- SK_plot(x$strata[[stratum]], ...)
  }
  print(p)
  invisible(p)
}

boxplot.SK.generalized <- function(x, ...) {
  mf <- tryCatch(stats::model.frame(x$model), error = function(e) NULL)
  if (is.null(mf)) stop("The model frame is unavailable for a raw-data boxplot.")
  form <- tryCatch(stats::formula(x$model), error = function(e) NULL)
  vars <- .sk_label_vars(x$which)
  if (is.null(form) || !is.symbol(form[[2L]]) || length(vars) != 1L || !all(c(as.character(form[[2L]]), vars) %in% names(mf)))
    stop("boxplot() for generalized results currently requires a simple response and one grouping factor.")
  response <- as.character(form[[2L]])
  trt <- vars[1L]
  lev <- rownames(x$out$Result)
  mf[[trt]] <- factor(mf[[trt]], levels = lev)
  graphics::boxplot(stats::as.formula(paste(response, "~", trt)), data = mf, ...)
  invisible(x)
}
