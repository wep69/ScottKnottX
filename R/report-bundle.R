# Self-contained HTML report bundle for a Scott-Knott analysis ------------------
#
# SK_report_bundle() collects, in one HTML file, everything needed to read,
# check and reproduce a Scott-Knott partition: the partition and group
# letters, the consolidated table (estimate, SE, mvnorm interval and
# bootstrap interval when available), the SK_plot() figure and, when
# available, the forest plot of the 6C consolidated table, the
# pre-flight/diagnostics, sessionInfo() and reproducibility metadata
# (package version, seed, B.used).
#
# The HTML is self-contained: figures are embedded as base64 PNG data
# URIs (encoded by a small dependency-free encoder in this file, so no
# extra package is needed), and the stylesheet is inline. No external
# file is required to read the report.
#
# Raw data are NEVER exported by default. They are embedded only when
# the caller explicitly opts in with include.raw = TRUE *and* supplies
# the data frame in raw.data; the report records that choice.
#
# NOTE (Fase 6F): this file is new in the package and is not yet listed
# in the DESCRIPTION Collate field, and SK_report_bundle() is not yet
# exported in NAMESPACE nor documented in man/. Both are deferred to
# subfase 6D (see working/FASE6F-nova-api.md): until then R CMD INSTALL
# fails with "files ... missing from 'Collate' field" (verified with a
# minimal package, logs/65-probe3.log). devtools::load_all() does load
# the file, so the testthat suite can exercise it meanwhile.

.sk_report_escape <- function(x) {
  x <- as.character(x)
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub('"', "&quot;", x, fixed = TRUE)
  x
}

# Dependency-free base64 encoder for raw vectors (RFC 4648, standard
# alphabet with "=" padding). Checked against base64enc::base64encode
# on random bytes and on a PNG file in logs/65-b64-check.log.
.sk_report_b64 <- function(raw) {
  if (!length(raw)) return("")
  b64 <- strsplit("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/",
                  "", fixed = TRUE)[[1L]]
  x <- as.integer(raw)
  n <- length(x)
  pad <- (3L - n %% 3L) %% 3L
  if (pad) x <- c(x, rep(0L, pad))
  m <- matrix(x, nrow = 3L)
  v <- m[1L, ] * 65536 + m[2L, ] * 256 + m[3L, ]
  idx <- rbind(v %/% 262144, (v %/% 4096) %% 64, (v %/% 64) %% 64, v %% 64) + 1L
  out <- paste0(b64[as.vector(idx)], collapse = "")
  if (pad) {
    substr(out, nchar(out) - pad + 1L, nchar(out)) <-
      paste(rep("=", pad), collapse = "")
  }
  out
}

.sk_report_fmt_num <- function(x, digits = 4L) {
  vapply(x, function(v) {
    if (is.na(v)) return("NA")
    if (!is.finite(v)) return(if (v > 0) "Inf" else "-Inf")
    formatC(v, format = "g", digits = digits)
  }, character(1L))
}

# A data frame as an HTML table. Numeric columns are formatted with
# .sk_report_fmt_num(); every cell is HTML-escaped.
.sk_report_table_html <- function(df, caption = NULL) {
  if (is.null(df) || !nrow(df)) return("<p>No rows.</p>")
  fmt <- function(col) {
    if (is.numeric(col)) .sk_report_fmt_num(col)
    else .sk_report_escape(as.character(col))
  }
  cells <- lapply(df, fmt)
  head <- paste0("<th>", .sk_report_escape(names(df)), "</th>", collapse = "")
  rows <- vapply(seq_len(nrow(df)), function(i) {
    paste0("<tr>", paste0("<td>", vapply(cells, function(cc) cc[i],
                                         character(1L)), "</td>", collapse = ""),
           "</tr>")
  }, character(1L))
  cap <- if (!is.null(caption) && nzchar(caption))
    paste0("<caption>", .sk_report_escape(caption), "</caption>") else ""
  paste0("<table>", cap, "<thead><tr>", head, "</tr></thead><tbody>",
         paste(rows, collapse = "\n"), "</tbody></table>")
}

# A ggplot as an embedded base64 PNG data URI (or an error string).
.sk_report_plot_png <- function(plot, width = 7, height = 5, dpi = 150) {
  if (!inherits(plot, "ggplot")) return(list(uri = NULL, alt = NULL,
                                             error = "Not a ggplot object."))
  f <- tempfile(fileext = ".png")
  on.exit(unlink(f), add = TRUE)
  ok <- tryCatch({
    ggplot2::ggsave(filename = f, plot = plot, width = width, height = height,
                    units = "in", dpi = dpi)
    TRUE
  }, error = function(e) conditionMessage(e))
  if (!isTRUE(ok)) return(list(uri = NULL, alt = NULL, error = as.character(ok)))
  raw <- readBin(f, "raw", file.info(f)$size)
  alt <- tryCatch(SK_plot_alt_text(plot), error = function(e) NULL)
  list(uri = paste0("data:image/png;base64,", .sk_report_b64(raw)),
       alt = if (is.character(alt) && length(alt) == 1L) alt else NULL,
       error = NULL)
}

.sk_report_pre_html <- function(x) {
  txt <- paste(utils::capture.output(x), collapse = "\n")
  paste0("<pre>", .sk_report_escape(txt), "</pre>")
}

# Group-letter summary: one line per group letter, "a: E, D, C".
.sk_report_group_lines <- function(tab, id.vars, group.col) {
  if (is.null(tab) || !nrow(tab) || !(group.col %in% names(tab))) return(NULL)
  labs <- .sk_make_labels(tab, id.vars[id.vars %in% names(tab)])
  if (!length(labs) || anyNA(labs)) labs <- as.character(tab[[id.vars[1L]]])
  grp <- as.character(tab[[group.col]])
  out <- vapply(sort(unique(grp)), function(g) {
    paste0(g, ": ", paste(labs[grp == g], collapse = ", "))
  }, character(1L))
  unname(out)
}

# One analysis (one SK.generalized / one SK.by / one legacy SK, or one
# element of an SK.list) rendered into a list of HTML fragments plus
# the metadata the reproducibility section needs. Computational
# failures are recorded, never fatal: a failed figure or bootstrap
# leaves a note in the report instead of aborting it.
.sk_report_one <- function(z, label, boot, B, level, seed, ci.type, bca,
                           width, height, dpi) {
  failures <- character()
  note <- function(step, e) {
    failures <<- c(failures, paste0(step, ": ", conditionMessage(e)))
  }
  is.generalized <- inherits(z, "SK.generalized")
  is.by <- inherits(z, "SK.by")
  is.legacy <- inherits(z, "SK") && !is.generalized && !is.by

  ## -- result table (SK_table) ------------------------------------------
  tab <- tryCatch(SK_table(z), error = function(e) e)
  if (inherits(tab, "error")) {
    note("SK_table()", tab)
    tab <- NULL
  }

  ## -- consolidated table (mvnorm + bootstrap intervals) -----------------
  cons <- NULL
  B.used <- NA_integer_
  boot.note <- NULL
  if (is.generalized || is.by) {
    cons <- tryCatch({
      if (!is.null(boot) && inherits(boot, "SK.consolidated")) {
        boot
      } else if (!is.null(boot) && inherits(boot, "SK.bootstrap.ci") &&
                 is.generalized) {
        .sk_consolidated_one(z, B = B, level = level, seed = seed,
                             ci.type = ci.type, bca = bca, boot = boot)
      } else {
        if (!is.null(boot) && (is.by || inherits(boot, "SK.bootstrap.ci")))
          failures <<- c(failures,
            paste0("supplied bootstrap object: ignored for this object class; ",
                   "intervals were recomputed with SK_consolidated_table()."))
        SK_consolidated_table(z, B = B, level = level, seed = seed,
                              ci.type = ci.type, bca = bca)
      }
    }, error = function(e) e)
    if (inherits(cons, "error")) {
      note("SK_consolidated_table()", cons)
      cons <- NULL
    } else {
      B.used <- suppressWarnings(as.integer(attr(cons, "B.used")))
      if (length(B.used) != 1L || is.na(B.used)) B.used <- NA_integer_
      boot.note <- attr(cons, "boot.note")
      if (is.null(boot.note)) boot.note <- attr(cons, "bca.note")
    }
  } else if (is.legacy) {
    failures <- c(failures,
      paste0("consolidated table: unavailable for legacy SK objects ",
             "(they store neither the fitted model nor the covariance ",
             "matrix); re-run SK() on the model object for intervals."))
  }

  ## -- figures ------------------------------------------------------------
  plot.png <- tryCatch({
    p <- SK_plot(z)
    .sk_report_plot_png(p, width = width, height = height, dpi = dpi)
  }, error = function(e) e)
  if (inherits(plot.png, "error")) {
    note("SK_plot()", plot.png)
    plot.png <- list(uri = NULL, alt = NULL, error = conditionMessage(plot.png))
  }
  forest.png <- list(uri = NULL, alt = NULL, error = NULL)
  if (is.generalized || is.by) {
    forest.png <- tryCatch({
      fp <- if (!is.null(cons)) SK_forest_plot(cons)
            else SK_forest_plot(z, B = B, level = level, seed = seed,
                                ci.type = ci.type, bca = bca)
      .sk_report_plot_png(fp, width = width, height = height, dpi = dpi)
    }, error = function(e) e)
    if (inherits(forest.png, "error")) {
      note("SK_forest_plot()", forest.png)
      forest.png <- list(uri = NULL, alt = NULL,
                         error = conditionMessage(forest.png))
    }
  }

  ## -- pre-flight ---------------------------------------------------------
  preflight <- NULL
  pf.text <- "Pre-flight not available for this object (no fitted model stored)."
  if (is.by) {
    pf <- lapply(z$strata, function(s) {
      tryCatch(if (!is.null(s$model)) SK_preflight(s$model) else NULL,
               error = function(e) e)
    })
    pf.text <- paste(vapply(seq_along(pf), function(i) {
      pfi <- pf[[i]]
      if (inherits(pfi, "error")) return(paste0("stratum ", i, ": pre-flight failed: ",
                                                conditionMessage(pfi)))
      if (is.null(pfi)) return(paste0("stratum ", i, ": no fitted model stored."))
      n.iss <- if (is.data.frame(pfi$issues)) nrow(pfi$issues) else length(pfi$issues)
      paste0("stratum ", i, " (", paste(z$by, collapse = ", "), "): status ",
             pfi$status, "; ", n.iss, " issue(s).")
    }, character(1L)), collapse = "\n")
    preflight <- pf
  } else if (!is.null(z$model)) {
    pf <- tryCatch(SK_preflight(z$model), error = function(e) e)
    if (inherits(pf, "error")) {
      note("SK_preflight()", pf)
    } else {
      preflight <- pf
      n.issues <- if (is.data.frame(pf$issues)) nrow(pf$issues) else length(pf$issues)
      pf.text <- paste0("Status: ", pf$status, "; ", n.issues, " issue(s).")
      if (n.issues) {
        iss <- pf$issues
        lines <- if (is.data.frame(iss)) {
          vapply(seq_len(nrow(iss)), function(j) {
            paste0("- [", iss$severity[j], "] ", iss$code[j], ": ", iss$message[j])
          }, character(1L))
        } else {
          vapply(iss, function(it) {
            paste0("- [", it$severity, "] ", it$code, ": ", it$message)
          }, character(1L))
        }
        pf.text <- paste0(pf.text, "\n", paste(lines, collapse = "\n"))
      }
    }
  }

  ## -- diagnostics --------------------------------------------------------
  diag.text <- "Diagnostics not available for this object."
  diag <- tryCatch(SK_diagnostics(z), error = function(e) e)
  if (inherits(diag, "error")) {
    note("SK_diagnostics()", diag)
  } else if (is.list(diag) && isTRUE(diag$generalized)) {
    diag.text <- paste0(
      "levels: ", diag$n.levels, "; groups: ", diag$n.groups,
      "; engine: ", diag$engine,
      "; V condition number: ", formatC(diag$vcov.condition, format = "g", digits = 4),
      "; tested nodes: ", diag$tested.nodes,
      "; accepted splits: ", diag$accepted.splits, ".")
  }

  ## -- HTML fragments ------------------------------------------------------
  id.vars <- character()
  group.col <- "group"
  if (!is.null(cons)) {
    id.vars <- c(attr(cons, "which.vars"), attr(cons, "by.vars"))
    id.vars <- id.vars[!is.na(id.vars)]
  } else if (!is.null(tab)) {
    id.vars <- names(tab)[vapply(tab, function(cc) is.character(cc) || is.factor(cc),
                                 logical(1L))]
    id.vars <- setdiff(id.vars, c("Group", "SK.numeric.group"))
  }
  group.lines <- NULL
  if (!is.null(cons)) {
    group.lines <- .sk_report_group_lines(cons, id.vars, "group")
  } else if (!is.null(tab) && "Group" %in% names(tab)) {
    group.lines <- .sk_report_group_lines(tab, id.vars, "Group")
  }
  partition.html <- if (!is.null(group.lines)) {
    paste0("<ul>", paste0("<li>", .sk_report_escape(group.lines), "</li>",
                          collapse = "\n"), "</ul>")
  } else "<p>Group letters could not be recovered from the result table.</p>"
  if (!is.null(tab) && "SK.numeric.group" %in% names(tab)) {
    partition.html <- paste0(partition.html,
      "<p>Numeric group codes follow the order of the estimates ",
      "(group 1 = highest estimates).</p>")
  }

  table.html <- ""
  if (!is.null(cons)) {
    table.html <- paste0(
      "<p>Estimates on the display scale (", .sk_report_escape(
        as.character(attr(cons, "display.scale"))),
      "); mvnorm interval at level ",
      formatC(attr(cons, "level"), format = "g", digits = 3),
      "; bootstrap interval (", .sk_report_escape(as.character(attr(cons, "ci.type"))),
      ", B.used = ",
      if (is.na(B.used)) "NA" else as.character(B.used), ").</p>",
      .sk_report_table_html(cons))
    if (!is.null(boot.note) && nzchar(boot.note))
      table.html <- paste0(table.html, "<p><strong>Bootstrap note:</strong> ",
                           .sk_report_escape(boot.note), "</p>")
  } else if (!is.null(tab)) {
    table.html <- paste0(
      "<p>No consolidated (mvnorm + bootstrap) table is available for this ",
      "object; the table below is <code>SK_table()</code> as stored.</p>",
      .sk_report_table_html(tab))
  } else {
    table.html <- "<p>The result table could not be produced; see Computational failures.</p>"
  }

  fig.html <- ""
  if (!is.null(plot.png$uri)) {
    fig.html <- paste0(fig.html,
      "<figure><img src=\"", plot.png$uri, "\" alt=\"",
      .sk_report_escape(if (!is.null(plot.png$alt)) plot.png$alt else
        "Scott-KnottX figure"), "\" />",
      "<figcaption>SK_plot() figure.",
      if (!is.null(plot.png$alt))
        paste0(" Alt text: ", .sk_report_escape(plot.png$alt)) else "",
      "</figcaption></figure>")
  } else {
    fig.html <- paste0(fig.html, "<p>SK_plot() figure unavailable: ",
                       .sk_report_escape(plot.png$error %||% "unknown error"), "</p>")
  }
  if (!is.null(forest.png$uri)) {
    fig.html <- paste0(fig.html,
      "<figure><img src=\"", forest.png$uri, "\" alt=\"",
      "Forest plot: mvnorm vs bootstrap intervals\" />",
      "<figcaption>Forest plot (6C): mvnorm vs bootstrap intervals, ",
      "with Scott-Knott group letters.</figcaption></figure>")
  } else if (is.generalized || is.by) {
    fig.html <- paste0(fig.html, "<p>Forest plot unavailable: ",
                       .sk_report_escape(forest.png$error %||% "unknown error"), "</p>")
  }

  stat.html <- ""
  if (is.generalized && !is.null(z$stat) && nrow(z$stat)) {
    stat.html <- paste0("<h3>Split tree (node tests)</h3>",
                        .sk_report_table_html(z$stat))
  } else if (is.by) {
    stat.html <- paste0("<h3>Split tree (node tests)</h3>",
      "<p>One node table per stratum; see the SK object (<code>$strata[[i]]$stat</code>).</p>")
  }

  list(label = label, failures = failures, B.used = B.used,
       boot.note = boot.note, n.levels = if (!is.null(tab)) nrow(tab) else NA_integer_,
       n.groups = if (!is.null(group.lines)) length(group.lines) else NA_integer_,
       partition.html = partition.html, table.html = table.html,
       fig.html = fig.html, stat.html = stat.html,
       preflight.text = pf.text, diag.text = diag.text,
       preflight = preflight, diagnostics = diag,
       model.class = if (!is.null(z$model)) paste(class(z$model), collapse = "/")
                     else if (is.by && length(z$strata) && !is.null(z$strata[[1L]]$model))
                       paste(class(z$strata[[1L]]$model), collapse = "/")
                     else "unknown")
}

#' Self-contained HTML report bundle for a Scott-Knott analysis
#'
#' Builds a single self-contained HTML file with the partition and
#' group letters, the consolidated table (estimate, standard error,
#' mvnorm interval and bootstrap interval when available), the
#' `SK_plot()` figure and, when available, the 6C forest plot
#' (`SK_forest_plot()`), the pre-flight/diagnostics, `sessionInfo()`
#' and reproducibility metadata (package version, seed, `B.used`).
#' Figures are embedded as base64 PNG data URIs and the stylesheet is
#' inline, so the file needs no companion file to be read.
#'
#' The consolidated table is computed with `SK_consolidated_table()`
#' unless the caller supplies it (or a `SK_bootstrap_ci()` result) in
#' `boot`. For model classes `SK_bootstrap_ci()` does not support,
#' the bootstrap columns are `NA` and the reason is recorded in the
#' report (see the `boot.note` of the consolidated table) instead of
#' aborting the report. Legacy `SK` objects (no fitted model, no
#' covariance matrix stored) get a degraded report: partition, letters
#' and figure, but no standard errors or intervals, with the limitation
#' recorded. Every computational failure (bootstrap, figure, pre-flight,
#' diagnostics) is recorded in the "Computational failures" section of
#' the report instead of aborting it; only an invalid `x`, an invalid
#' output path, or a refused overwrite stops the function with an error.
#' The function does not perturb the caller's random-number state
#' (rendering the figures consumes RNG draws through ggplot2 jitter, so
#' `.Random.seed` is saved and restored on exit; the bootstrap itself
#' already restores it).
#'
#' Raw data are never exported by default. They are embedded only when
#' the caller explicitly opts in with `include.raw = TRUE` *and*
#' supplies the data frame in `raw.data`; the report records that the
#' raw data were included, with their dimensions.
#'
#' @param x An `SK.generalized`, `SK.by`, `SK.list` or legacy `SK`
#'   object (as returned by `SK()` or `SK_interaction()`).
#' @param boot Optional bootstrap information: `NULL` (default;
#'   intervals are computed with `SK_consolidated_table()`), a
#'   `SK.consolidated` table (used as is), or a `SK.bootstrap.ci`
#'   object from `SK_bootstrap_ci()` (merged onto the mvnorm table;
#'   only for a single `SK.generalized` analysis — for `SK.by` /
#'   `SK.list` it is ignored, with a note recorded in the report, and
#'   the intervals are recomputed).
#' @param B Number of bootstrap replicates used when the intervals are
#'   computed here (default 499). Ignored when `boot` is supplied.
#' @param level Confidence level for both interval systems (default
#'   0.95).
#' @param seed Optional reproducibility seed, passed to the bootstrap
#'   computation. The user's random-number state is restored
#'   afterwards. Recorded in the report.
#' @param ci.type Which bootstrap interval to report: `"percentile"`
#'   (default), `"normal"`, or `"bca"`.
#' @param bca Logical; compute the BCa interval when `ci.type = "bca"`
#'   (default `TRUE`).
#' @param file Output HTML path. When `NULL` (default), the file is
#'   written to `dir` (or `tempdir()`) as `SK_report_bundle.html`.
#' @param dir Directory used only when `file` is `NULL`. Created when
#'   missing.
#' @param title Report title. Default: "ScottKnottX report bundle".
#' @param include.raw Logical; embed the raw data in the report
#'   (default `FALSE`). Requires `raw.data`.
#' @param raw.data A data frame with the raw data to embed; only used
#'   when `include.raw = TRUE`. Ignored otherwise.
#' @param overwrite Logical; overwrite `file` when it already exists
#'   (default `FALSE`).
#' @param width,height Figure size in inches passed to
#'   `ggplot2::ggsave()` (default 7 x 5).
#' @param dpi Raster resolution of the embedded figures (default 150).
#' @return Invisibly, the output file path (character, class
#'   `SK.report.bundle`). Attributes record `file`, the ScottKnottX
#'   version, `seed`, `B.used` (per analysis), the number of analyses,
#'   the `failures` recorded while building the report, and the
#'   generation timestamp (UTC).
#' @examples
#' ## Example 1: simple lm analysis, bootstrap computed here
#' set.seed(11)
#' d <- data.frame(trt = factor(rep(LETTERS[1:4], each = 8)),
#'                 y = rnorm(32, rep(c(5, 5, 8, 8), each = 8)))
#' sk <- SK(lm(y ~ trt, data = d), which = "trt", engine = "mvnorm",
#'          B = 99, seed = 1)
#' f1 <- SK_report_bundle(sk, B = 49, seed = 6201, file = tempfile(fileext = ".html"))
#' f1
#'
#' ## Example 2: realistic GLM Poisson analysis reusing SK_bootstrap_ci()
#' set.seed(5)
#' d2 <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
#' d2$y <- rpois(nrow(d2), c(3, 3.2, 6, 9, 9.2)[d2$trt])
#' m2 <- glm(y ~ trt, poisson(), data = d2)
#' sk2 <- SK(m2, which = "trt", B = 199, seed = 1)
#' boot2 <- SK_bootstrap_ci(m2, which = "trt", B = 99, seed = 6201, bca = FALSE)
#' f2 <- SK_report_bundle(sk2, boot = boot2,
#'                        file = tempfile(fileext = ".html"))
#' f2
#'
#' ## Example 3: limit case — legacy SK object (degraded report, no
#' ## intervals) and overwrite protection (the second call errors)
#' sk3 <- SK(lm(y ~ trt, data = d), which = "trt")  # legacy engine
#' f3 <- SK_report_bundle(sk3, file = tempfile(fileext = ".html"))
#' f3
#' tryCatch(SK_report_bundle(sk3, file = f3),
#'          error = function(e) conditionMessage(e))
#' @export
SK_report_bundle <- function(x, boot = NULL, B = 499, level = 0.95, seed = NULL,
                             ci.type = c("percentile", "normal", "bca"),
                             bca = TRUE,
                             file = NULL, dir = NULL,
                             title = NULL, include.raw = FALSE, raw.data = NULL,
                             overwrite = FALSE, width = 7, height = 5, dpi = 150) {
  call.text <- paste(deparse(match.call()), collapse = "\n")
  if (!inherits(x, c("SK.generalized", "SK.by", "SK.list", "SK")))
    stop("'x' must be an SK object (SK.generalized, SK.by, SK.list or legacy SK).",
         call. = FALSE)
  ci.type <- match.arg(ci.type)
  B <- as.integer(B)[1L]
  if (!is.finite(B) || B < 1L) stop("'B' must be a positive integer.", call. = FALSE)
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1)
    stop("'level' must be between 0 and 1.", call. = FALSE)
  if (!is.null(seed) && (!is.numeric(seed) || length(seed) != 1L || !is.finite(seed)))
    stop("'seed' must be NULL or a single finite number.", call. = FALSE)
  if (!is.null(boot) && !inherits(boot, c("SK.consolidated", "SK.bootstrap.ci")))
    stop("'boot' must be NULL, a SK.consolidated table, or a SK.bootstrap.ci object.",
         call. = FALSE)
  if (isTRUE(include.raw)) {
    if (is.null(raw.data) || !is.data.frame(raw.data))
      stop("'include.raw = TRUE' requires 'raw.data' to be a data frame.", call. = FALSE)
  }
  if (!is.numeric(width) || width <= 0 || !is.numeric(height) || height <= 0)
    stop("'width' and 'height' must be positive numbers.", call. = FALSE)
  if (!is.numeric(dpi) || length(dpi) != 1L || dpi <= 0)
    stop("'dpi' must be a positive number.", call. = FALSE)

  ## The report must not perturb the caller's random-number state: the
  ## seeded bootstrap restores it already, but rendering the figures
  ## (ggplot2 position jitter for the raw points) consumes RNG draws.
  ## Save and restore .Random.seed on exit, mirroring .sk_with_seed().
  had.seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had.seed) old.seed <- get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  on.exit({
    if (had.seed) assign(".Random.seed", old.seed, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)

  if (is.null(file)) {
    out.dir <- if (!is.null(dir)) dir else tempdir()
    if (!dir.exists(out.dir)) dir.create(out.dir, recursive = TRUE)
    file <- file.path(out.dir, "SK_report_bundle.html")
  } else {
    file <- as.character(file)[1L]
    parent <- dirname(file)
    if (!dir.exists(parent)) dir.create(parent, recursive = TRUE)
  }
  if (file.exists(file) && !isTRUE(overwrite))
    stop("Output file already exists: '", file, "'. ",
         "Use overwrite = TRUE to replace it.", call. = FALSE)
  if (is.null(title) || !nzchar(title)) title <- "ScottKnottX report bundle"

  pkg.version <- tryCatch(as.character(utils::packageVersion("ScottKnottX")),
                          error = function(e) "unknown")
  generated <- format(Sys.time(), "%Y-%m-%d %H:%M:%S UTC", tz = "UTC")

  ## -- normalise to a list of analyses ------------------------------------
  analyses <- list()
  if (inherits(x, "SK.list")) {
    nms <- names(x$analyses)
    if (is.null(nms)) nms <- paste0("analysis ", seq_along(x$analyses))
    analyses <- Map(function(z, nm) list(obj = z, label = nm),
                    x$analyses, nms)
  } else {
    lab <- if (inherits(x, "SK.by")) "stratified analysis (SK.by)"
           else if (inherits(x, "SK.generalized")) "generalized analysis"
           else "legacy SK analysis"
    analyses <- list(list(obj = x, label = lab))
  }

  built <- lapply(analyses, function(a) {
    .sk_report_one(a$obj, a$label, boot = boot, B = B, level = level,
                   seed = seed, ci.type = ci.type, bca = bca,
                   width = width, height = height, dpi = dpi)
  })
  failures <- unlist(lapply(built, function(b) b$failures), use.names = FALSE)
  B.used <- vapply(built, function(b) b$B.used, integer(1L))
  names(B.used) <- vapply(built, function(b) b$label, character(1L))

  ## -- assemble the HTML ----------------------------------------------------
  sections <- vapply(seq_along(built), function(i) {
    b <- built[[i]]
    paste0(
      "<section id=\"analysis-", i, "\">",
      "<h2>Analysis ", i, ": ", .sk_report_escape(b$label), "</h2>",
      "<p>Model class: ", .sk_report_escape(b$model.class),
      "; levels: ", if (is.na(b$n.levels)) "NA" else b$n.levels,
      "; groups: ", if (is.na(b$n.groups)) "NA" else b$n.groups,
      "; B.used: ", if (is.na(b$B.used)) "NA" else b$B.used, ".</p>",
      "<h3 id=\"partition-", i, "\">Partition and group letters</h3>",
      b$partition.html,
      "<h3 id=\"consolidated-table-", i, "\">Consolidated table</h3>",
      b$table.html,
      "<h3 id=\"figures-", i, "\">Figures</h3>",
      b$fig.html,
      b$stat.html,
      "<h3 id=\"diagnostics-", i, "\">Diagnostics and pre-flight</h3>",
      "<p>", .sk_report_escape(b$diag.text), "</p>",
      "<p>Pre-flight: ", .sk_report_escape(b$preflight.text), "</p>",
      "</section>")
  }, character(1L))

  raw.html <- paste0(
    "<section id=\"raw-data\"><h2>Raw data</h2>",
    "<p>Raw data are <strong>not</strong> included in this report (default). ",
    "They are embedded only with the explicit opt-in ",
    "<code>include.raw = TRUE</code> together with <code>raw.data</code>.</p>",
    "</section>")
  if (isTRUE(include.raw)) {
    csv.text <- paste(utils::capture.output(
      utils::write.csv(raw.data, row.names = FALSE)), collapse = "\n")
    raw.html <- paste0(
      "<section id=\"raw-data\"><h2>Raw data</h2>",
      "<p><strong>Raw data were explicitly included in this report</strong> ",
      "(<code>include.raw = TRUE</code>): ", nrow(raw.data), " rows x ",
      ncol(raw.data), " columns. Do not redistribute this file without ",
      "checking data-sharing permissions.</p>",
      "<details><summary>Show raw data (CSV)</summary><pre>",
      .sk_report_escape(csv.text), "</pre></details></section>")
  }

  fail.html <- if (!length(failures)) {
    "<p>None recorded.</p>"
  } else {
    paste0("<ul>", paste0("<li>", .sk_report_escape(failures), "</li>",
                          collapse = "\n"), "</ul>")
  }

  si.text <- paste(utils::capture.output(utils::sessionInfo()), collapse = "\n")
  html <- paste0(
    "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\" />\n",
    "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\" />\n",
    "<title>", .sk_report_escape(title), "</title>\n",
    "<style>body{font-family:sans-serif;max-width:960px;margin:2em auto;padding:0 1em;",
    "color:#222}h1,h2,h3{color:#003366}table{border-collapse:collapse;margin:1em 0;",
    "font-size:0.9em}th,td{border:1px solid #999;padding:4px 8px;text-align:right}",
    "th{background:#eef}td:first-child,th:first-child{text-align:left}",
    "figure{margin:1em 0}img{max-width:100%}figcaption{font-size:0.9em;color:#555}",
    "pre{background:#f6f6f6;padding:1em;overflow:auto;font-size:0.85em}",
    "details{margin:1em 0}code{background:#f0f0f0;padding:0 3px}</style>\n",
    "</head>\n<body>\n",
    "<h1>", .sk_report_escape(title), "</h1>\n",
    "<section id=\"metadata\"><h2>Metadata</h2><ul>",
    "<li>ScottKnottX version: ", .sk_report_escape(pkg.version), "</li>",
    "<li>Generated: ", .sk_report_escape(generated), "</li>",
    "<li>R version: ", .sk_report_escape(R.version.string), "</li>",
    "<li>Seed: ", if (is.null(seed)) "NULL (not set)" else as.character(seed), "</li>",
    "<li>B (bootstrap replicates requested): ", as.character(B), "</li>",
    "<li>B.used per analysis: ",
    .sk_report_escape(paste(paste0(names(B.used), " = ",
                                   ifelse(is.na(B.used), "NA", B.used)),
                            collapse = "; ")), "</li>",
    "<li>Confidence level: ", formatC(level, format = "g", digits = 3), "</li>",
    "<li>Bootstrap interval type: ", .sk_report_escape(ci.type), "</li>",
    "<li>Call: <code>", .sk_report_escape(call.text), "</code></li>",
    "</ul></section>\n",
    paste(sections, collapse = "\n"),
    "<section id=\"failures\"><h2>Computational failures</h2>",
    "<p>Failures recorded while building this report (a failed step is ",
    "reported here instead of aborting the report):</p>",
    fail.html, "</section>\n",
    raw.html,
    "<section id=\"reproducibility\"><h2>Reproducibility</h2>",
    "<p>To reproduce this report, re-run the call above with the same ",
    "package version, seed and bootstrap settings. The bootstrap ",
    "intervals use the seed recorded in the metadata; the user's ",
    "random-number state is restored after the computation.</p>",
    "<h3>sessionInfo()</h3>",
    "<pre>", .sk_report_escape(si.text), "</pre></section>\n",
    "</body>\n</html>\n")

  writeLines(html, con = file, useBytes = TRUE)
  out <- structure(file, class = c("SK.report.bundle", "character"),
                   file = file, package.version = pkg.version,
                   seed = seed, B.used = B.used,
                   n.analyses = length(built), failures = failures,
                   generated = generated)
  invisible(out)
}
