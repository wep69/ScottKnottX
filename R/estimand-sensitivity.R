# Estimand metadata and mixed-model sensitivity utilities ----------------------

.sk_reference_grid_metadata <- function(emm, averaging.scale, inference.scale,
                                        display.scale, weights, at, emm.args) {
  grid <- tryCatch(methods::slot(emm, "grid"), error = function(e) NULL)
  misc <- tryCatch(methods::slot(emm, "misc"), error = function(e) list())
  levs <- tryCatch(methods::slot(emm, "levels"), error = function(e) NULL)
  tran <- if (!is.null(misc$tran)) misc$tran else NULL
  inv.lbl <- if (!is.null(misc$inv.lbl)) misc$inv.lbl else NULL
  list(
    averaging.scale = averaging.scale,
    inference.scale = inference.scale,
    display.scale = display.scale,
    weights = weights,
    at = at,
    emm.args = emm.args,
    grid.variables = if (is.null(grid)) character() else names(grid),
    grid.nrow = if (is.null(grid)) NA_integer_ else nrow(grid),
    grid = grid,
    levels = levs,
    transformation = tran,
    inverse.label = inv.lbl,
    emmeans.version = tryCatch(as.character(utils::packageVersion("emmeans")),
                               error = function(e) NA_character_)
  )
}

.sk_glmmtmb_component_metadata <- function(component) {
  if (is.null(component)) return(NULL)
  desc <- switch(component,
    cond = "conditional-model component",
    zi = "zero-inflation component",
    disp = "dispersion component",
    response = "overall response mean combining conditional and zero-inflation components",
    cmean = "conditional mean; for hurdle models this is the mean of the truncated conditional distribution",
    "model component"
  )
  list(component = component, description = desc,
       raw.response.directly.comparable = identical(component, "response"))
}

.sk_partition_signature <- function(tab, vars) {
  vars <- vars[vars %in% names(tab)]
  if (!length(vars)) keys <- seq_len(nrow(tab)) else
    keys <- apply(tab[, vars, drop = FALSE], 1L, paste, collapse = " | ")
  ord <- order(keys)
  list(keys = keys[ord], groups = tab$SK.numeric.group[ord])
}

.sk_same_partition <- function(a, b) {
  if (!identical(a$keys, b$keys) || length(a$groups) != length(b$groups)) return(NA)
  n <- length(a$groups)
  if (n < 2L) return(TRUE)
  aa <- outer(a$groups, a$groups, `==`)
  bb <- outer(b$groups, b$groups, `==`)
  identical(aa, bb)
}

.sk_pairwise_partition_agreement <- function(a, b) {
  if (!identical(a$keys, b$keys) || length(a$groups) != length(b$groups)) return(NA_real_)
  n <- length(a$groups)
  if (n < 2L) return(1)
  ii <- upper.tri(matrix(FALSE, n, n))
  aa <- outer(a$groups, a$groups, `==`)[ii]
  bb <- outer(b$groups, b$groups, `==`)[ii]
  mean(aa == bb)
}

.sk_sensitivity_stats <- function(z) {
  # One stat table per stratum, so node ids stay comparable across runs.
  if (inherits(z, "SK.by")) {
    out <- lapply(z$strata, function(s) s$stat)
    names(out) <- names(z$strata)
    return(out)
  }
  if (inherits(z, "SK.generalized")) return(list("." = z$stat))
  NULL
}

.sk_sensitivity_divergent_nodes <- function(analyses) {
  # Nodes tested by at least two runs, aligned by stratum + node id, where
  # the accept/reject decision differs. Node ids are assigned in recursion
  # order, so shared ids are comparable for the shared prefix of the
  # recursion; node-count differences are reported separately by print().
  valid <- analyses[!vapply(analyses, inherits, logical(1), "SK.sensitivity.error")]
  if (length(valid) < 2L) return(data.frame())
  stats <- lapply(valid, .sk_sensitivity_stats)
  strata <- unique(unlist(lapply(stats, names)))
  rows <- list()
  for (st in strata) {
    tabs <- lapply(stats, function(s) s[[st]])
    tabs <- tabs[!vapply(tabs, is.null, logical(1))]
    if (length(tabs) < 2L) next
    nodes <- sort(unique(unlist(lapply(tabs, function(t) t$Node))))
    for (nd in nodes) {
      got <- lapply(tabs, function(t) t[t$Node == nd, , drop = FALSE])
      got <- got[vapply(got, nrow, integer(1)) == 1L]
      if (length(got) < 2L) next
      acc <- vapply(got, function(g) isTRUE(g$Accepted), logical(1))
      if (length(unique(acc)) < 2L) next
      nms <- names(got)
      for (i in seq_len(length(got) - 1L)) for (j in (i + 1L):length(got)) {
        if (identical(acc[i], acc[j])) next
        rows[[length(rows) + 1L]] <- data.frame(
          stratum = if (identical(st, ".")) NA_character_ else st,
          node = nd, method.a = nms[i], method.b = nms[j],
          accepted.a = acc[i], accepted.b = acc[j],
          p.a = got[[i]]$P.value, p.b = got[[j]]$P.value,
          B.used.a = got[[i]]$B.used, B.used.b = got[[j]]$B.used,
          engine.a = got[[i]]$Engine, engine.b = got[[j]]$Engine,
          stringsAsFactors = FALSE)
      }
    }
  }
  if (!length(rows)) return(data.frame())
  do.call(rbind, rows)
}

#' Sensitivity analysis for covariance and small-sample choices
#'
#' Repeats a Scott-KnottX analysis under alternative small-sample or calibration
#' choices and summarizes whether the resulting exclusive partitions agree.
#' For Gaussian `lmerMod` fits, the default comparison is Kenward-Roger,
#' Satterthwaite, and asymptotic EMM inference. For `glmerMod`, `lm`, and
#' `glm` fits, the default comparison is covariance-aware MVN calibration
#' versus constrained parametric bootstrap; `lmerMod` fits accept that
#' comparison too when the requested methods are `"mvnorm"`/`"bootstrap"`.
#' The function does not replace a simulation study; it is a
#' model-specific robustness check for the fitted data set.
#'
#' @param model A fitted `lmerMod`, `glmerMod`, `lm`, `glm`, or `geeglm` model.
#' @param which Factor or interaction to partition.
#' @param by Optional conditioning variables.
#' @param methods Optional character vector of methods. For `lmerMod`, use
#'   `"kenward-roger"`, `"satterthwaite"`, and/or `"asymptotic"` (or
#'   `"mvnorm"`/`"bootstrap"` for the calibration comparison). For
#'   `glmerMod`, `lm`, and `glm`, use `"mvnorm"` and/or `"bootstrap"`.
#' @param B Optional fixed Monte Carlo size. If omitted, `mc.control` is used.
#' @param mc.control Adaptive Monte Carlo control passed to `SK()`.
#' @param seed Random seed; sequential methods receive deterministic offsets.
#' @param ... Additional arguments passed to `SK()`.
#' @return An object of class `SK.sensitivity` containing fitted analyses, an
#'   agreement matrix, and a `divergent.nodes` table listing the tested nodes
#'   where two methods reached different accept/reject decisions (with their
#'   p-values, `B.used`, and engines).
#' @export
SK_sensitivity <- function(model, which, by = NULL, methods = NULL, B = NULL,
                           mc.control = list(min.B = 499L, max.B = 9999L,
                                             batch = 250L, target.mcse = 0.003),
                           seed = 2026L, ...) {
  if (!inherits(model, c("lmerMod", "glmerMod", "geeglm", "lm", "glm")))
    stop("SK_sensitivity() currently supports lmerMod, glmerMod, lm, glm, and geeglm fits.", call. = FALSE)

  engine.runs <- function(methods, label) {
    allowed <- c("mvnorm", "bootstrap")
    bad <- setdiff(methods, allowed)
    if (length(bad)) stop("Unknown ", label, " sensitivity method(s): ", paste(bad, collapse = ", "))
    lapply(seq_along(methods), function(i) {
      meth <- methods[i]
      tryCatch(SK(model, which = which, by = by, engine = meth, B = B,
                  mc.control = mc.control,
                  seed = if (is.null(seed)) NULL else seed + i - 1L, ...),
               error = function(e) structure(list(method = meth, error = conditionMessage(e)),
                                             class = "SK.sensitivity.error"))
    })
  }

  if (inherits(model, "lmerMod")) {
    df.allowed <- c("kenward-roger", "satterthwaite", "asymptotic")
    if (is.null(methods)) methods <- df.allowed
    if (all(methods %in% df.allowed)) {
      bad <- setdiff(methods, df.allowed)
      if (length(bad)) stop("Unknown lmerMod sensitivity method(s): ", paste(bad, collapse = ", "))
      runs <- lapply(seq_along(methods), function(i) {
        meth <- methods[i]
        if (meth == "kenward-roger" && !requireNamespace("pbkrtest", quietly = TRUE))
          return(structure(list(method = meth, error = "Package 'pbkrtest' is not installed."), class = "SK.sensitivity.error"))
        if (meth == "satterthwaite" && !requireNamespace("lmerTest", quietly = TRUE))
          return(structure(list(method = meth, error = "Package 'lmerTest' is not installed."), class = "SK.sensitivity.error"))
        tryCatch(SK(model, which = which, by = by, engine = "mvnorm", B = B,
                    mc.control = mc.control, df.method = meth,
                    seed = if (is.null(seed)) NULL else seed + i - 1L, ...),
                 error = function(e) structure(list(method = meth, error = conditionMessage(e)),
                                               class = "SK.sensitivity.error"))
      })
    } else if (all(methods %in% c("mvnorm", "bootstrap"))) {
      runs <- engine.runs(methods, "lmerMod calibration")
    } else {
      stop("Do not mix lmerMod df methods (kenward-roger/satterthwaite/asymptotic) with ",
           "calibration methods (mvnorm/bootstrap) in one SK_sensitivity() call.", call. = FALSE)
    }
  } else if (inherits(model, "geeglm")) {
    if (is.null(methods)) methods <- c("robust", "naive", "vbeta.j1s", "vbeta.fij")
    allowed <- c("robust", "naive", "vbeta", "vbeta.naiv", "vbeta.j1s", "vbeta.fij")
    bad <- setdiff(methods, allowed)
    if (length(bad)) stop("Unknown geeglm covariance method(s): ", paste(bad, collapse = ", "))
    runs <- lapply(seq_along(methods), function(i) {
      meth <- methods[i]
      tryCatch(SK(model, which = which, by = by, engine = "mvnorm", B = B,
                  mc.control = mc.control, vcov.method = meth,
                  seed = if (is.null(seed)) NULL else seed + i - 1L, ...),
               error = function(e) structure(list(method = meth, error = conditionMessage(e)),
                                             class = "SK.sensitivity.error"))
    })
  } else {
    # glmerMod, lm, and glm: mvnorm versus constrained bootstrap calibration.
    if (is.null(methods)) methods <- c("mvnorm", "bootstrap")
    runs <- engine.runs(methods, paste(class(model)[1L], "calibration"))
  }
  names(runs) <- methods

  valid <- !vapply(runs, inherits, logical(1), "SK.sensitivity.error")
  vars <- unique(c(.sk_label_vars(which), by))
  sigs <- lapply(runs[valid], function(z) .sk_partition_signature(SK_table(z), vars))
  nm <- names(sigs)
  agr <- matrix(NA_real_, length(sigs), length(sigs), dimnames = list(nm, nm))
  exact <- matrix(NA, length(sigs), length(sigs), dimnames = list(nm, nm))
  if (length(sigs)) {
    for (i in seq_along(sigs)) for (j in seq_along(sigs)) {
      agr[i, j] <- .sk_pairwise_partition_agreement(sigs[[i]], sigs[[j]])
      exact[i, j] <- .sk_same_partition(sigs[[i]], sigs[[j]])
    }
  }
  div.nodes <- .sk_sensitivity_divergent_nodes(runs)
  structure(list(model.class = class(model), which = which, by = by,
                 methods = methods, analyses = runs,
                 pairwise.agreement = agr, exact.partition = exact,
                 divergent.nodes = div.nodes,
                 call = match.call()), class = c("SK.sensitivity", "list"))
}

#' @export
print.SK.sensitivity <- function(x, ...) {
  cat("ScottKnottX sensitivity analysis\n")
  cat("Methods:", paste(x$methods, collapse = ", "), "\n\n")
  bad <- vapply(x$analyses, inherits, logical(1), "SK.sensitivity.error")
  if (any(bad)) {
    cat("Unavailable/failed runs:\n")
    for (nm in names(x$analyses)[bad])
      cat(" - ", nm, ": ", x$analyses[[nm]]$error, "\n", sep = "")
    cat("\n")
  }
  if (length(x$pairwise.agreement)) {
    cat("Pairwise co-membership agreement (1 = identical pair decisions):\n")
    print(round(x$pairwise.agreement, 3))
    cat("\nExact partition agreement:\n")
    print(x$exact.partition)
  }
  # Node-count differences: runs that split further test extra nodes.
  valid <- !vapply(x$analyses, inherits, logical(1), "SK.sensitivity.error")
  if (sum(valid) >= 2L) {
    nn <- vapply(x$analyses[valid], function(z) {
      st <- .sk_sensitivity_stats(z)
      if (is.null(st)) NA_integer_ else sum(vapply(st, nrow, integer(1)))
    }, integer(1))
    if (length(unique(nn)) > 1L) {
      cat("\nTested-node counts differ across methods:\n")
      print(nn)
    }
  }
  if (!is.null(x$divergent.nodes) && nrow(x$divergent.nodes)) {
    cat("\nDivergent nodes (same stratum + node id, different accept/reject decision):\n")
    print(x$divergent.nodes, row.names = FALSE)
  } else if (sum(valid) >= 2L) {
    cat("\nNo tested node changed its accept/reject decision across methods.\n")
  }
  invisible(x)
}
