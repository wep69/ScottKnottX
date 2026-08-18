# Interaction decomposition ----------------------------------------------------
#
# emmeans-inspired interface for Scott-Knott simple effects. The grouping
# semantics remain Scott-Knott (mutually exclusive groups); only the way in
# which marginal means are requested/conditioned follows emmeans conventions.

.sk_parse_specs <- function(specs) {
  if (missing(specs) || is.null(specs))
    stop("'specs' is required, e.g. ~ treatment * dose or ~ treatment * dose | environment.")

  if (is.character(specs)) {
    if (length(specs) == 1L && grepl("^\\s*~", specs)) {
      specs <- stats::as.formula(specs)
    } else {
      vars <- unique(specs)
      if (!length(vars)) stop("'specs' contains no variables.")
      return(list(primary = vars, by = character(), formula = NULL))
    }
  }

  if (!inherits(specs, "formula"))
    stop("'specs' must be a formula or character vector.")

  rhs <- specs[[length(specs)]]
  explicit.by <- character()
  primary.expr <- rhs
  if (is.call(rhs) && identical(as.character(rhs[[1L]]), "|")) {
    primary.expr <- rhs[[2L]]
    explicit.by <- unique(all.vars(rhs[[3L]]))
  }
  primary <- unique(all.vars(primary.expr))
  if (!length(primary)) stop("No factor was found on the left side of '|' in 'specs'.")
  list(primary = primary, by = explicit.by, formula = specs)
}

.sk_simple_items <- function(simple, primary) {
  if (is.null(simple) || identical(simple, "all")) {
    return(list(all = primary))
  }
  if (length(simple) == 1L && is.character(simple) && identical(simple, "each")) {
    out <- lapply(primary, function(z) z)
    names(out) <- primary
    return(out)
  }
  if (is.list(simple)) {
    out <- lapply(simple, function(z) unique(as.character(z)))
    nms <- names(out)
    if (is.null(nms)) nms <- rep("", length(out))
    generated <- vapply(out, function(z) paste(z, collapse = ":"), character(1))
    nms[!nzchar(nms)] <- generated[!nzchar(nms)]
    names(out) <- nms
  } else {
    out <- list(simple = unique(as.character(simple)))
    names(out) <- paste(out[[1L]], collapse = ":")
  }
  bad <- unique(unlist(out, use.names = FALSE))
  bad <- setdiff(bad, primary)
  if (length(bad))
    stop("Variables in 'simple' not present in the primary specs: ", paste(bad, collapse = ", "))
  out
}

.sk_interaction_name <- function(simple.vars, by.vars) {
  lhs <- paste(simple.vars, collapse = ":")
  if (!length(by.vars)) lhs else paste0(lhs, " | ", paste(by.vars, collapse = ":"))
}

#' @export
summary.SK.list <- function(object, ...) {
  print.SK.list(object, ...)
  invisible(object)
}

#' @export
plot.SK.list <- function(x, analysis = 1L, ...) {
  p <- SK_plot(x, analysis = analysis, ...)
  if (inherits(p, "ggplot")) print(p)
  else if (is.list(p)) invisible(lapply(p, print))
  invisible(p)
}
