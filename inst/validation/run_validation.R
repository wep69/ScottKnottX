#!/usr/bin/env Rscript
# ScottKnottX validation executor (Fase 6F) ------------------------------------
#
# Usage (from a shell):
#   Rscript run_validation.R --profile static|smoke|full \
#       [--pkg /path/to/ScottKnottX-main] [--workdir /path/to/work] \
#       [--logdir /path/to/logs]
#
# Profiles:
#   static - structural/documentary integrity only; no package install,
#            no vignette rendering. Fast.
#   smoke  - static + install of an independent copy into a fresh library,
#            essential test files, and numeric spot-checks
#            (consolidated table vs SK_table()/SK_bootstrap_ci();
#            SK_report_bundle() end to end). If the install fails, the
#            numeric checks still run via devtools::load_all() on the
#            copy and are recorded as smoke-r-loadall — evidence for
#            the numbers, explicitly NOT a substitute for the install.
#   full   - smoke + R CMD build, R CMD check --as-cran, the full testthat
#            suite, and the manual PDF (the VALIDATION_LOCAL.md section 8
#            protocol). Slow (vignette rebuild dominates).
#
# Every run works on an INDEPENDENT COPY of the package directory (never
# the working copy itself) and, when it installs anything, into a FRESH
# temporary library. Each step writes its own log file under --logdir.
#
# Outcome vocabulary (one per check, recorded in the summary):
#   PASS    - the check ran and met its criterion.
#   FAIL    - the check ran and did not meet its criterion (a real defect
#             or a known pending item; see the detail column).
#   MISSING - a required dependency (R package or external program) is
#             absent, so the check could not run. Not a package defect
#             by itself; the missing item is named.
#   MANUAL  - the check cannot be automated in this environment (e.g. it
#             needs Windows, visual inspection, or a human decision).
#             The summary names what a human must do.
#   ERROR   - the executor itself failed (bad path, I/O error); not a
#             package verdict.
#
# Exit code: 0 when no check is FAIL or ERROR; 1 otherwise. MISSING and
# MANUAL do not fail the run, but they are listed in the summary so a
# release decision cannot mistake them for passes.

# ---------------------------------------------------------------- utilities --
args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default = NULL) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) return(sub(paste0("^--", name, "="), "", hit[1L]))
  hit <- which(args == paste0("--", name))
  if (length(hit) && hit[1L] < length(args)) return(args[hit[1L] + 1L])
  default
}
has.flag <- function(name) any(args == paste0("--", name))

profile <- opt("profile", "static")
if (!profile %in% c("static", "smoke", "full")) {
  cat("Unknown --profile:", profile, "(use static|smoke|full)\n")
  quit(status = 2)
}
pkg.dir <- opt("pkg", NULL)
if (is.null(pkg.dir)) {
  # default: the package directory that contains this script
  # (inst/validation/run_validation.R -> package root)
  ca <- commandArgs(trailingOnly = FALSE)
  ff <- grep("^--file=", ca, value = TRUE)
  script.dir <- if (length(ff)) dirname(normalizePath(sub("^--file=", "", ff[1L])))
                else getwd()
  pkg.dir <- normalizePath(file.path(script.dir, "..", ".."), mustWork = FALSE)
}
pkg.dir <- normalizePath(pkg.dir, mustWork = TRUE)
workdir <- opt("workdir", file.path(tempdir(), paste0("skx-validation-", profile)))
logdir <- opt("logdir", file.path(getwd(), "logs"))
dir.create(workdir, showWarnings = FALSE, recursive = TRUE)
dir.create(logdir, showWarnings = FALSE, recursive = TRUE)
if (is.null(Sys.getenv("TMPDIR")) || !nzchar(Sys.getenv("TMPDIR")))
  Sys.setenv(TMPDIR = file.path(path.expand("~"), "workspace", "tmp", "Rtmp"))
dir.create(Sys.getenv("TMPDIR"), showWarnings = FALSE, recursive = TRUE)

stamp <- format(Sys.time(), "%Y%m%d-%H%M%S", tz = "UTC")
run.tag <- paste0(profile, "-", stamp)
results <- list()
logf <- function(name) file.path(logdir, paste0(run.tag, "-", name, ".log"))
note <- function(id, status, detail = "") {
  results[[id]] <<- list(id = id, status = status, detail = detail)
  cat(sprintf("[%s] %s: %s\n", status, id, detail))
}
log_sink <- function(path) {
  con <- file(path, open = "wt")
  sink(con, type = "output")
  sink(con, type = "message")
  invisible(con)
}
log_unsink <- function(con) {
  sink(type = "message")
  sink(type = "output")
  close(con)
}
# Run a shell command, tee its output to a log file, return its exit code.
run_cmd <- function(cmd, log) {
  full <- paste0(cmd, " > ", shQuote(log), " 2>&1")
  system(full)
}
rscript <- normalizePath(file.path(R.home("bin"), "Rscript"), mustWork = FALSE)
if (!file.exists(rscript)) rscript <- "Rscript"
r_bin <- normalizePath(file.path(R.home("bin"), "R"), mustWork = FALSE)
if (!file.exists(r_bin)) r_bin <- "R"

cat("ScottKnottX validation executor\n")
cat("profile :", profile, "\n")
cat("package :", pkg.dir, "\n")
cat("workdir :", workdir, "\n")
cat("logdir  :", logdir, "\n")
cat("R       :", R.version.string, "\n")
cat("run tag :", run.tag, "\n\n")

# ------------------------------------------------------------- static checks --
static_checks <- function(pkg) {
  desc <- file.path(pkg, "DESCRIPTION")
  if (!file.exists(desc)) {
    note("static-description", "ERROR", "DESCRIPTION not found.")
    return(invisible(NULL))
  }
  dcf <- read.dcf(desc)
  ver <- dcf[1L, "Version"]
  # The expected version is the one declared in DESCRIPTION itself
  # (single source of truth): the check validates that a well-formed
  # version is present and records it, so a future bump cannot stale
  # the executor again with a hard-coded expectation.
  ver.ok <- !is.na(ver) && grepl("^[0-9]+[.][0-9]+[.][0-9]+([.][0-9]+)?$", unname(ver))
  note("static-version", if (ver.ok) "PASS" else "FAIL",
       paste("DESCRIPTION Version =", ver, "(expected: version declared in DESCRIPTION)"))

  rfiles <- sort(list.files(file.path(pkg, "R"), pattern = "[.]R$", full.names = TRUE))
  parse.err <- NULL
  for (f in rfiles) {
    ok <- tryCatch({ parse(f); TRUE }, error = function(e) e)
    if (inherits(ok, "error")) { parse.err <- paste(basename(f), conditionMessage(ok)); break }
  }
  note("static-parse", if (is.null(parse.err)) "PASS" else "FAIL",
       if (is.null(parse.err)) paste(length(rfiles), "R files parse.")
       else paste("parse error:", parse.err))

  # Collate must list every R file (R CMD INSTALL errors otherwise).
  collate <- dcf[1L, "Collate"]
  collate.files <- if (is.na(collate)) character() else {
    gsub("'", "", trimws(strsplit(collate, "\n")[[1L]]))
  }
  missing.collate <- setdiff(basename(rfiles), collate.files)
  note("static-collate",
       if (!length(missing.collate)) "PASS" else "FAIL",
       if (!length(missing.collate)) "Every R file is listed in Collate."
       else paste("R files missing from Collate (R CMD INSTALL fails on them):",
                  paste(missing.collate, collapse = ", "),
                  "- add them to DESCRIPTION Collate (deferred to subfase 6D)."))

  # Every @export in roxygen must have an export() in NAMESPACE, and
  # every export() must have a man/*.Rd (the .Rd generation is 6D work).
  ns.path <- file.path(pkg, "NAMESPACE")
  ns.txt <- if (file.exists(ns.path)) readLines(ns.path, warn = FALSE) else character()
  ns.exports <- sub('^export\\(([^)]+)\\).*$', "\\1",
                    grep("^export\\(", ns.txt, value = TRUE))
  # S3 methods are registered with S3method(generic, method), which
  # documents the function generic.method; they need no export().
  s3.lines <- grep("^S3method\\(", ns.txt, value = TRUE)
  s3.names <- vapply(s3.lines, function(l) {
    m <- regmatches(l, regexec("^S3method\\(([^,]+),\\s*([^)]+)\\)", l))[[1L]]
    if (length(m) >= 3L) paste0(trimws(m[2L]), ".", trimws(m[3L])) else ""
  }, character(1L))
  registered <- unique(c(ns.exports, s3.names[nzchar(s3.names)]))
  rox <- unlist(lapply(rfiles, function(f) {
    x <- readLines(f, warn = FALSE)
    grep("^#' @export", x, value = TRUE)
  }))
  # function name after the @export roxygen block: the next non-roxygen line
  get_roxygen_exports <- function(files) {
    out <- character()
    for (f in files) {
      x <- readLines(f, warn = FALSE)
      for (i in seq_along(x)) {
        if (grepl("^#' @export", x[i])) {
          j <- i + 1L
          while (j <= length(x) && grepl("^#'", x[j])) j <- j + 1L
          if (j <= length(x)) {
            m <- regmatches(x[j], regexec("^([A-Za-z0-9_.]+)\\s*(<-|=)\\s*function", x[j]))[[1L]]
            if (length(m) >= 2L) out <- c(out, m[2L])
          }
        }
      }
    }
    unique(out)
  }
  rox.exports <- get_roxygen_exports(rfiles)
  missing.ns <- setdiff(rox.exports, registered)
  note("static-namespace-exports",
       if (!length(missing.ns)) "PASS" else "FAIL",
       if (!length(missing.ns)) paste(length(ns.exports), "exports in NAMESPACE cover all roxygen @export tags.")
       else paste("roxygen @export without NAMESPACE export():",
                  paste(missing.ns, collapse = ", "),
                  "- register in NAMESPACE (deferred to subfase 6D)."))
  rd.files <- list.files(file.path(pkg, "man"), pattern = "[.]Rd$", full.names = TRUE)
  rd.aliases <- unique(unlist(lapply(rd.files, function(f) {
    x <- paste(readLines(f, warn = FALSE), collapse = "\n")
    m <- regmatches(x, gregexpr("\\\\alias\\{[^}]+\\}", x))[[1L]]
    gsub("\\\\alias\\{|\\}", "", m)
  })))
  missing.rd <- setdiff(ns.exports, rd.aliases)
  note("static-man-pages",
       if (!length(missing.rd)) "PASS" else "FAIL",
       if (!length(missing.rd)) "Every NAMESPACE export has a man/*.Rd page."
       else paste("exports without a man/*.Rd page:",
                  paste(missing.rd, collapse = ", "),
                  "- generate from roxygen (deferred to subfase 6D)."))

  # No placeholder repository account anywhere in the package: look
  # for the placeholder URL itself (the bare word "ACCOUNT" also
  # appears in legitimate prose about the placeholder).
  all.txt <- list.files(pkg, recursive = TRUE, full.names = TRUE)
  all.txt <- all.txt[!grepl("[/]\\.git[/]", all.txt)]
  # The executor itself mentions the placeholder URL in its own check
  # strings; exclude this file so the check does not flag itself.
  all.txt <- all.txt[basename(all.txt) != "run_validation.R"]
  all.txt <- all.txt[!grepl("[.](pdf|png|svg|rds|RData|gz|zip|ico)$", all.txt,
                            ignore.case = TRUE)]
  hits <- character()
  for (f in all.txt) {
    if (isTRUE(file.info(f)$isdir)) next
    if (is.na(file.info(f)$size) || file.info(f)$size > 5e6) next
    x <- tryCatch(suppressWarnings(readLines(f, warn = FALSE)),
                  error = function(e) NULL)
    if (!is.null(x) && any(grepl("github.com/ACCOUNT", x, fixed = TRUE) |
                           grepl("ACCOUNT/ScottKnottX", x, fixed = TRUE)))
      hits <- c(hits, f)
  }
  note("static-no-account-placeholder", if (!length(hits)) "PASS" else "FAIL",
       if (!length(hits)) "No 'github.com/ACCOUNT' placeholder URL in package files."
       else paste("Placeholder URL found in:", paste(hits, collapse = ", ")))

  # LICENSE present in the repository root (excluded from the tarball
  # via .Rbuildignore; see FASE5 adendo).
  note("static-license",
       if (file.exists(file.path(pkg, "LICENSE"))) "PASS" else "FAIL",
       if (file.exists(file.path(pkg, "LICENSE"))) "LICENSE present in package root."
       else "LICENSE missing from package root.")

  # Vignettes: the YAML front matter (between the first two --- lines)
  # must parse; the whole .Rmd is not YAML. The 6A report validated
  # the same way (yaml::yaml.load on the front matter).
  vigs <- list.files(file.path(pkg, "vignettes"), pattern = "[.]Rmd$", full.names = TRUE)
  yaml.bad <- character()
  if (requireNamespace("yaml", quietly = TRUE)) {
    for (v in vigs) {
      ok <- tryCatch({
        x <- readLines(v, warn = FALSE)
        d <- which(x == "---")
        if (length(d) < 2L) stop("no YAML front matter")
        yaml::yaml.load(paste(x[(d[1L] + 1L):(d[2L] - 1L)], collapse = "\n"))
        TRUE
      }, error = function(e) conditionMessage(e))
      if (!isTRUE(ok)) yaml.bad <- c(yaml.bad, paste(basename(v), ok))
    }
  } else {
    note("static-vignette-yaml", "MISSING", "R package 'yaml' is not installed.")
    yaml.bad <- NA_character_
  }
  if (!identical(yaml.bad, NA_character_)) {
    note("static-vignette-yaml", if (!length(yaml.bad)) "PASS" else "FAIL",
         if (!length(yaml.bad)) paste(length(vigs), "vignettes with valid YAML.")
         else paste("YAML errors:", paste(yaml.bad, collapse = "; ")))
  }
  bib <- file.path(pkg, "vignettes", "references.bib")
  note("static-bibliography",
       if (file.exists(bib)) "PASS" else "FAIL",
       if (file.exists(bib)) "vignettes/references.bib present." else "references.bib missing.")
  note("static-vignette-count",
       if (length(vigs) == 15L) "PASS" else "FAIL",
       paste(length(vigs), "vignettes (expected 15: v00-v14)."))

  # Expected inst/ artefacts from the Fase 6 subphases.
  for (d in c("figures-fase6", "infographics", "reference-companion",
              "references", "validation")) {
    p <- file.path(pkg, "inst", d)
    note(paste0("static-inst-", d),
         if (dir.exists(p) && length(list.files(p, recursive = TRUE))) "PASS" else "FAIL",
         if (dir.exists(p)) paste0("inst/", d, " present (",
                                   length(list.files(p, recursive = TRUE)), " files).")
         else paste0("inst/", d, " missing."))
  }

  # testthat files parse.
  tfiles <- list.files(file.path(pkg, "tests", "testthat"), pattern = "[.]R$",
                       full.names = TRUE)
  terr <- NULL
  for (f in tfiles) {
    ok <- tryCatch({ parse(f); TRUE }, error = function(e) e)
    if (inherits(ok, "error")) { terr <- paste(basename(f), conditionMessage(ok)); break }
  }
  note("static-test-parse", if (is.null(terr)) "PASS" else "FAIL",
       if (is.null(terr)) paste(length(tfiles), "test files parse.")
       else paste("parse error:", terr))
  invisible(NULL)
}

# ------------------------------------------------- independent package copy --
copy_pkg <- function(pkg, workdir) {
  dest <- file.path(workdir, "ScottKnottX-main")
  if (dir.exists(dest)) unlink(dest, recursive = TRUE)
  dir.create(dest, showWarnings = FALSE, recursive = TRUE)
  ok <- file.copy(list.files(pkg, full.names = TRUE), dest, recursive = TRUE)
  if (!all(ok)) {
    note("copy-package", "ERROR", "file.copy failed for the package tree.")
    return(NULL)
  }
  note("copy-package", "PASS", paste("independent copy at", dest))
  dest
}

# ---------------------------------------------------------------- smoke run --
smoke_run <- function(pkg.copy, workdir, logdir, tag) {
  lib <- file.path(workdir, "lib")
  dir.create(lib, showWarnings = FALSE, recursive = TRUE)
  # 1. install the copy into the fresh library
  log1 <- logf("smoke-install")
  st <- run_cmd(paste(shQuote(r_bin), "CMD INSTALL -l", shQuote(lib), shQuote(pkg.copy)), log1)
  installed <- st == 0L
  if (!installed) {
    note("smoke-install", "FAIL",
         paste("R CMD INSTALL exit", st, "- see", basename(log1),
               "(a Collate gap fails here; see static-collate)."))
  } else {
    note("smoke-install", "PASS", paste("installed into fresh library", lib))
  }

  # 2. load + numeric spot-checks + report bundle. When the install
  # failed, the same checks run via devtools::load_all() on the copy
  # instead (recorded as smoke-r-loadall, NOT a substitute for the
  # install: load_all ignores the Collate field, install does not).
  body <- c(
    "options(download.file.method = 'curl')",
    "cat('packageVersion:', as.character(packageVersion('ScottKnottX')), '\\n')",
    "set.seed(5)",
    "d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)",
    "d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])",
    "m <- glm(y ~ trt, poisson(), data = d)",
    "sk <- SK(m, which = 'trt', B = 199, seed = 1)",
    "tab <- SK_table(sk)",
    "ct <- SK_consolidated_table(sk, B = 99, seed = 6201)",
    "stopifnot(isTRUE(all.equal(ct$estimate, as.numeric(tab[match(ct$trt, tab$trt), getFromNamespace('.sk_estimate_column', 'ScottKnottX')(tab)]), tolerance = 1e-8)))",
    "stopifnot(isTRUE(all.equal(ct$SE, as.numeric(tab$SE[match(ct$trt, tab$trt)]), tolerance = 1e-8)))",
    "stopifnot(all(ct$group == as.character(tab$Group[match(ct$trt, tab$trt)])))",
    "boot <- SK_bootstrap_ci(m, which = 'trt', B = 99, seed = 6201, bca = FALSE)",
    "stopifnot(isTRUE(all.equal(ct$lower.boot, boot$lower.percentile[match(ct$trt, boot$level)], tolerance = 1e-8)))",
    "cat('numeric spot-checks: PASS\\n')",
    "f <- file.path(tempdir(), 'smoke-report.html')",
    "r <- SK_report_bundle(sk, B = 49, seed = 6201, file = f)",
    "stopifnot(file.exists(f), file.info(f)$size > 10000)",
    "html <- paste(readLines(f, warn = FALSE), collapse = '\\n')",
    "for (s in c('Partition and group letters', 'Consolidated table', 'Figures',",
    "            'Diagnostics and pre-flight', 'Reproducibility', 'sessionInfo'))",
    "  stopifnot(grepl(s, html, fixed = TRUE))",
    "cat('SK_report_bundle smoke: PASS\\n')",
    "cat('SMOKE DONE\\n')"
  )
  if (installed) {
    script <- file.path(workdir, "smoke.R")
    writeLines(c(paste0(".libPaths(c(", deparse(lib), ", .libPaths()))"),
                 "library(ScottKnottX)", body), script)
    log2 <- logf("smoke-r")
    st2 <- run_cmd(paste(shQuote(rscript), shQuote(script)), log2)
    if (st2 != 0L) {
      note("smoke-r", "FAIL", paste("smoke R script exit", st2, "- see", basename(log2)))
      return(FALSE)
    }
    note("smoke-r", "PASS",
         "numeric spot-checks + SK_report_bundle() smoke passed (installed package).")
  } else {
    script <- file.path(workdir, "smoke-loadall.R")
    writeLines(c(paste0("devtools::load_all(", deparse(pkg.copy), ", quiet = TRUE)"),
                 body), script)
    log2 <- logf("smoke-r-loadall")
    st2 <- run_cmd(paste(shQuote(rscript), shQuote(script)), log2)
    if (st2 != 0L) {
      note("smoke-r-loadall", "FAIL",
           paste("smoke R script (load_all) exit", st2, "- see", basename(log2)))
      return(FALSE)
    }
    note("smoke-r-loadall", "PASS",
         "numeric spot-checks + SK_report_bundle() smoke passed via load_all (install failed; NOT a substitute for smoke-install).")
  }

  # 3. essential test files via load_all on the copy (fast subset)
  if (!requireNamespace("devtools", quietly = TRUE) ||
      !requireNamespace("testthat", quietly = TRUE)) {
    note("smoke-testthat", "MISSING", "devtools/testthat not installed.")
    return(TRUE)
  }
  script3 <- file.path(workdir, "smoke-testthat.R")
  writeLines(c(
    "options(download.file.method = 'curl')",
    paste0("devtools::load_all(", deparse(pkg.copy), ", quiet = TRUE)"),
    "for (tf in c('test-report-bundle.R', 'test-fase6c-consolidated.R', 'test-bootstrap-ci.R')) {",
    "  cat('=== ', tf, ' ===\\n', sep = '')",
    paste0("  testthat::test_file(file.path(", deparse(pkg.copy),
           ", 'tests', 'testthat', tf), reporter = 'summary')"),
    "}",
    "cat('SMOKE TESTTHAT DONE\\n')"
  ), script3)
  log3 <- logf("smoke-testthat")
  st3 <- run_cmd(paste(shQuote(rscript), shQuote(script3)), log3)
  if (st3 != 0L) {
    note("smoke-testthat", "FAIL", paste("testthat run exit", st3, "- see", basename(log3)))
    return(FALSE)
  }
  note("smoke-testthat", "PASS",
       "test-report-bundle.R, test-fase6c-consolidated.R, test-bootstrap-ci.R ran (see log).")
  TRUE
}

# ----------------------------------------------------------------- full run --
full_run <- function(pkg.copy, workdir, logdir, tag) {
  build.dir <- file.path(workdir, "build")
  dir.create(build.dir, showWarnings = FALSE, recursive = TRUE)
  # 1. R CMD build
  log1 <- logf("full-build")
  st <- run_cmd(paste("cd", shQuote(build.dir), "&&",
                      shQuote(r_bin), "CMD build", shQuote(pkg.copy)), log1)
  tb <- list.files(build.dir, pattern = "ScottKnottX_.*[.]tar[.]gz$", full.names = TRUE)
  if (st != 0L || !length(tb)) {
    note("full-build", "FAIL", paste("R CMD build exit", st, "- see", basename(log1)))
    note("full-check", "FAIL",
         "skipped: the build failed, so there is no tarball to check (same cause as full-build).")
    note("full-testthat", "FAIL",
         "skipped: the build failed; the full testthat suite is covered separately by load_all (see FASE6F-relatorio.md §3).")
    return(FALSE)
  }
  note("full-build", "PASS",
       paste("tarball:", basename(tb[1]), "size", file.info(tb[1])$size, "bytes."))
  # 2. R CMD check --as-cran
  log2 <- logf("full-check")
  env <- paste(paste0("TMPDIR=", shQuote(Sys.getenv("TMPDIR"))),
               "LC_ALL=C.UTF-8",
               "_R_CHECK_CRAN_INCOMING_REMOTE_=false",
               "_R_CHECK_SYSTEM_CLOCK_=false")
  st2 <- run_cmd(paste("cd", shQuote(build.dir), "&&", env,
                       shQuote(r_bin), "CMD check --as-cran", shQuote(tb[1])), log2)
  check.log <- file.path(build.dir, "ScottKnottX.Rcheck", "00check.log")
  status <- "check log not found"
  if (file.exists(check.log)) {
    txt <- readLines(check.log, warn = FALSE)
    hit <- grep("^Status:", txt, value = TRUE)
    if (length(hit)) status <- hit[1L]
    file.copy(check.log, file.path(logdir, paste0(tag, "-00check.log")),
              overwrite = TRUE)
  }
  note("full-check",
       if (grepl("0 ERROR", status) && grepl("0 WARNING", status)) "PASS" else "FAIL",
       paste("R CMD check exit", st2, "-", status, "- see", basename(log2)))
  # 3. full testthat suite on the copy
  if (requireNamespace("devtools", quietly = TRUE)) {
    script <- file.path(workdir, "full-testthat.R")
    writeLines(c(
      "options(download.file.method = 'curl')",
      paste0("devtools::test(", deparse(pkg.copy), ", reporter = 'summary')"),
      "cat('FULL TESTTHAT DONE\\n')"
    ), script)
    log3 <- logf("full-testthat")
    st3 <- run_cmd(paste(shQuote(rscript), shQuote(script)), log3)
    note("full-testthat", if (st3 == 0L) "PASS" else "FAIL",
         paste("devtools::test exit", st3, "- see", basename(log3),
               "(expected: 0 failed, 1 expected warning)."))
  } else {
    note("full-testthat", "MISSING", "devtools not installed.")
  }
  invisible(NULL)
}

# ------------------------------------------------------------------- driver --
static_checks(pkg.dir)
pkg.copy <- NULL
if (profile %in% c("smoke", "full")) {
  pkg.copy <- copy_pkg(pkg.dir, workdir)
  if (!is.null(pkg.copy)) {
    ok.smoke <- smoke_run(pkg.copy, workdir, logdir, run.tag)
    if (profile == "full") {
      if (isTRUE(ok.smoke)) {
        full_run(pkg.copy, workdir, logdir, run.tag)
      } else {
        note("full-check", "FAIL",
             "skipped: smoke install failed, so build/check would fail the same way.")
        note("full-testthat", "FAIL", "skipped: smoke install failed.")
      }
    }
  }
}
if (profile == "static") {
  note("smoke-install", "MANUAL",
       "not run in the static profile; run --profile smoke.")
  note("full-check", "MANUAL",
       "not run in the static profile; run --profile full.")
}

# ------------------------------------------------------------------ summary --
n.fail <- sum(vapply(results, function(r) r$status %in% c("FAIL", "ERROR"), logical(1L)))
n.missing <- sum(vapply(results, function(r) r$status == "MISSING", logical(1L)))
n.manual <- sum(vapply(results, function(r) r$status == "MANUAL", logical(1L)))
summary.md <- file.path(logdir, paste0(run.tag, "-summary.md"))
con <- file(summary.md, open = "wt")
writeLines(c(
  paste("# ScottKnottX validation run —", profile, "profile"),
  "",
  paste("- Date (UTC):", format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")),
  paste("- Package:", pkg.dir),
  paste("- R:", R.version.string),
  paste("- Pandoc:", tryCatch(system2("pandoc", "--version", stdout = TRUE)[1L],
                              error = function(e) "not found")),
  paste("- Locale:", Sys.getlocale("LC_CTYPE")),
  paste("- TMPDIR:", Sys.getenv("TMPDIR")),
  paste("- Run tag:", run.tag),
  "",
  "## Results",
  "",
  "| Check | Status | Detail |",
  "|---|---|---|",
  vapply(results, function(r) {
    paste0("| ", r$id, " | ", r$status, " | ", gsub("[|\n]", " ", r$detail), " |")
  }, character(1L)),
  "",
  paste("FAIL/ERROR:", n.fail, "| MISSING:", n.missing, "| MANUAL:", n.manual),
  "",
  if (n.fail > 0) "Release recommendation: NO-GO until the FAIL items are resolved or explicitly accepted with a recorded reason."
  else "Release recommendation: GO on the checks executed (MISSING/MANUAL items still need their own evidence)."
), con)
close(con)
cat("\nSummary:", summary.md, "\n")
cat("FAIL/ERROR:", n.fail, " MISSING:", n.missing, " MANUAL:", n.manual, "\n")
quit(status = if (n.fail > 0) 1L else 0L)
