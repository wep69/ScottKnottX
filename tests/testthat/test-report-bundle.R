# Tests for SK_report_bundle() (Fase 6F) -----------------------------------------
#
# The report is exercised through devtools::load_all() (the new R file is
# not yet in the DESCRIPTION Collate field; see R/report-bundle.R header
# and working/FASE6F-relatorio.md). All bootstrap runs use small B and a
# fixed seed so the file stays fast.

.sk_report_html <- function(f) paste(readLines(f, warn = FALSE), collapse = "\n")

.sk_report_example <- function() {
  set.seed(5)
  d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
  d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  sk <- SK(m, which = "trt", B = 199, seed = 1)
  list(d = d, m = m, sk = sk)
}

test_that("SK_report_bundle() writes a self-contained HTML with all sections", {
  ex <- .sk_report_example()
  f <- file.path(tempdir(), "bundle-sections.html")
  if (file.exists(f)) unlink(f)
  out <- SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f)
  expect_true(file.exists(f))
  expect_gt(file.info(f)$size, 10000)
  expect_s3_class(out, "SK.report.bundle")
  expect_equal(attr(out, "package.version"),
               as.character(utils::packageVersion("ScottKnottX")))
  expect_equal(attr(out, "seed"), 6201)
  expect_equal(unname(attr(out, "B.used")), 49L)
  expect_equal(attr(out, "n.analyses"), 1L)
  expect_length(attr(out, "failures"), 0)

  html <- .sk_report_html(f)
  for (s in c("Partition and group letters", "Consolidated table", "Figures",
              "Diagnostics and pre-flight", "Computational failures",
              "Reproducibility", "sessionInfo", "Raw data",
              "lower.boot", "upper.boot", "lower.mvnorm", "upper.mvnorm",
              paste0("ScottKnottX version: ",
                     as.character(utils::packageVersion("ScottKnottX"))),
              "Seed: 6201")) {
    expect_true(grepl(s, html, fixed = TRUE), info = s)
  }
  # partition {E, D, C} / {A, B} from the example data
  expect_true(grepl("a: E, D, C", html, fixed = TRUE))
  expect_true(grepl("b: A, B", html, fixed = TRUE))
  # both figures embedded as base64 PNG (SK_plot + forest plot)
  n.img <- lengths(regmatches(html, gregexpr("data:image/png;base64", html, fixed = TRUE)))
  expect_equal(n.img, 2)
  # no external file references: no src/href to a local file
  expect_false(grepl('src="[^d]', html))
  # consolidated numbers agree with SK_consolidated_table() directly
  ct <- SK_consolidated_table(ex$sk, B = 49, seed = 6201)
  expect_true(grepl(formatC(ct$estimate[ct$trt == "E"], format = "g", digits = 4),
                    html, fixed = TRUE))
  expect_true(grepl(formatC(ct$lower.boot[ct$trt == "E"], format = "g", digits = 4),
                    html, fixed = TRUE))
})

test_that("raw data are excluded by default and embedded only on opt-in", {
  ex <- .sk_report_example()
  f0 <- file.path(tempdir(), "bundle-noraw.html")
  if (file.exists(f0)) unlink(f0)
  SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f0)
  html0 <- .sk_report_html(f0)
  expect_true(grepl("Raw data are <strong>not</strong> included", html0, fixed = TRUE))
  # the CSV header of the raw data must not appear (it is HTML-escaped
  # in the report, so the quotes show as &quot;)
  expect_false(grepl("&quot;trt&quot;", html0, fixed = TRUE))

  f1 <- file.path(tempdir(), "bundle-raw.html")
  if (file.exists(f1)) unlink(f1)
  SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f1,
                   include.raw = TRUE, raw.data = ex$d)
  html1 <- .sk_report_html(f1)
  expect_true(grepl("Raw data were explicitly included", html1, fixed = TRUE))
  expect_true(grepl("&quot;trt&quot;", html1, fixed = TRUE))
  expect_true(grepl("60 rows x 3 columns", html1, fixed = TRUE))

  expect_error(
    SK_report_bundle(ex$sk, file = file.path(tempdir(), "bundle-rawerr.html"),
                     include.raw = TRUE),
    "requires 'raw.data'")
})

test_that("overwrite protection works", {
  ex <- .sk_report_example()
  f <- file.path(tempdir(), "bundle-overwrite.html")
  if (file.exists(f)) unlink(f)
  SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f)
  expect_error(
    SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f),
    "already exists")
  expect_no_error(
    SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f, overwrite = TRUE))
  expect_true(file.exists(f))
})

test_that("invalid inputs are refused with clear errors", {
  ex <- .sk_report_example()
  expect_error(SK_report_bundle(list(a = 1),
                                file = file.path(tempdir(), "bundle-bad.html")),
               "'x' must be an SK object")
  expect_error(SK_report_bundle("not an SK object",
                                file = file.path(tempdir(), "bundle-bad2.html")),
               "'x' must be an SK object")
  expect_error(SK_report_bundle(ex$sk, B = 0,
                                file = file.path(tempdir(), "bundle-bad3.html")),
               "'B' must be a positive integer")
  expect_error(SK_report_bundle(ex$sk, level = 1.5,
                                file = file.path(tempdir(), "bundle-bad4.html")),
               "'level' must be between 0 and 1")
  expect_error(SK_report_bundle(ex$sk, boot = data.frame(a = 1),
                                file = file.path(tempdir(), "bundle-bad5.html")),
               "'boot' must be NULL")
})

test_that("a fixed seed reproduces the report numbers and restores RNG state", {
  ex <- .sk_report_example()
  f1 <- file.path(tempdir(), "bundle-rep1.html")
  f2 <- file.path(tempdir(), "bundle-rep2.html")
  for (f in c(f1, f2)) if (file.exists(f)) unlink(f)
  set.seed(99)
  seed.before <- .Random.seed
  SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f1)
  expect_identical(.Random.seed, seed.before)
  SK_report_bundle(ex$sk, B = 49, seed = 6201, file = f2)
  num.cells <- function(f) {
    h <- .sk_report_html(f)
    regmatches(h, gregexpr("<td>[0-9.eE+-]+</td>", h))[[1]]
  }
  expect_identical(num.cells(f1), num.cells(f2))
  # a different seed changes the bootstrap numbers
  f3 <- file.path(tempdir(), "bundle-rep3.html")
  if (file.exists(f3)) unlink(f3)
  SK_report_bundle(ex$sk, B = 49, seed = 7, file = f3)
  expect_false(identical(num.cells(f1), num.cells(f3)))
})

test_that("a supplied SK_bootstrap_ci() object is reused", {
  ex <- .sk_report_example()
  boot <- SK_bootstrap_ci(ex$m, which = "trt", B = 49, seed = 6201, bca = FALSE)
  f <- file.path(tempdir(), "bundle-boot.html")
  if (file.exists(f)) unlink(f)
  out <- SK_report_bundle(ex$sk, boot = boot, file = f)
  expect_equal(unname(attr(out, "B.used")), 49L)
  expect_length(attr(out, "failures"), 0)
  html <- .sk_report_html(f)
  ct <- SK_consolidated_table(ex$sk, B = 49, seed = 6201, bca = FALSE)
  expect_true(grepl(formatC(ct$lower.boot[ct$trt == "C"], format = "g", digits = 4),
                    html, fixed = TRUE))
  # a supplied consolidated table is used as is
  f2 <- file.path(tempdir(), "bundle-boot2.html")
  if (file.exists(f2)) unlink(f2)
  out2 <- SK_report_bundle(ex$sk, boot = ct, file = f2)
  expect_equal(unname(attr(out2, "B.used")), 49L)
  expect_length(attr(out2, "failures"), 0)
})

test_that("legacy SK objects get a degraded report with the limitation recorded", {
  ex <- .sk_report_example()
  skl <- SK(lm(y ~ trt, data = ex$d), which = "trt")
  expect_true(inherits(skl, "SK"))
  expect_false(inherits(skl, "SK.generalized"))
  f <- file.path(tempdir(), "bundle-legacy.html")
  if (file.exists(f)) unlink(f)
  out <- SK_report_bundle(skl, file = f)
  expect_true(file.exists(f))
  expect_length(attr(out, "failures"), 1)
  expect_true(grepl("legacy SK objects", attr(out, "failures"), fixed = TRUE))
  html <- .sk_report_html(f)
  expect_true(grepl("legacy", html, ignore.case = TRUE))
  expect_false(grepl("lower.boot", html, fixed = TRUE))
  expect_true(grepl("Partition and group letters", html, fixed = TRUE))
})

test_that("SK.by reports contain every stratum", {
  set.seed(5)
  dby <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:6,
                     block = factor(c("B1", "B2")))
  dby$y <- rpois(nrow(dby), c(3, 3.2, 6, 9, 9.2)[dby$trt])
  mby <- glm(y ~ trt + block, poisson(), data = dby)
  skby <- SK(mby, which = "trt", by = "block", B = 99, seed = 1)
  f <- file.path(tempdir(), "bundle-by.html")
  if (file.exists(f)) unlink(f)
  out <- SK_report_bundle(skby, B = 49, seed = 6201, file = f)
  expect_length(attr(out, "failures"), 0)
  html <- .sk_report_html(f)
  expect_true(grepl("B1", html, fixed = TRUE))
  expect_true(grepl("B2", html, fixed = TRUE))
  expect_true(grepl("stratified analysis", html, fixed = TRUE))
})

test_that("the dependency-free base64 encoder matches base64enc", {
  skip_if_not_installed("base64enc")
  set.seed(1)
  for (n in c(1, 2, 3, 4, 5, 10, 100, 1000)) {
    raw <- as.raw(sample(0:255, n, replace = TRUE))
    expect_identical(.sk_report_b64(raw),
                     base64enc::base64encode(raw))
  }
  expect_identical(.sk_report_escape('<a href="x">&'),
                   "&lt;a href=&quot;x&quot;&gt;&amp;")
})
