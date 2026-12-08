## Phase 6D: smoke tests for the examples closed in the re-audit
## (SK.negbin, SK.aovlist, SK.nest.lm, legacy plot/boxplot/xtable,
## SK_sensitivity check-tier example, single-group contrasts).
## No new behaviour is specified here; each test only pins that the
## documented example runs and returns the documented shape.

test_that("SK.negbin example (SK-generalized.Rd) runs", {
  skip_if_not_installed("MASS")
  set.seed(101)
  dnb <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
  dnb$y <- rnbinom(nrow(dnb), size = 4, mu = c(3, 3.2, 6, 9, 9.2)[dnb$trt])
  sk_nb <- SK(MASS::glm.nb(y ~ trt, data = dnb), which = "trt",
              engine = "mvnorm", B = 99, seed = 1)
  expect_s3_class(sk_nb, "SK.generalized")
  tab <- SK_table(sk_nb)
  expect_equal(nrow(tab), 5L)
  expect_true(all(c("E", "D", "C", "A", "B") %in% rownames(tab) |
                    c("E", "D", "C", "A", "B") %in% as.character(tab$trt)))
})

test_that("SK.aovlist example (legacy page) runs", {
  set.seed(501)
  da <- expand.grid(trt = factor(LETTERS[1:4]), blk = factor(1:4), rep = 1:3)
  da$y <- rnorm(nrow(da), c(10, 10, 13, 16)[da$trt] + as.numeric(da$blk) * 0.3, 1)
  za <- SK(aov(y ~ trt + Error(blk), data = da), which = "trt", engine = "legacy")
  expect_true(inherits(za, "SK"))
  expect_equal(nrow(za$out$Result), 4L)
})

test_that("SK.nest.lm example (legacy page) runs with numeric fl1", {
  set.seed(501)
  dn <- expand.grid(A = factor(LETTERS[1:3]), B = factor(1:4), rep = 1:4)
  dn$y <- rnorm(nrow(dn), c(10, 13, 16)[dn$A] + c(0, 2, 4, 6)[dn$B], 1)
  zn <- SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = 1, engine = "legacy")
  expect_true(inherits(zn, "SK"))
  expect_equal(nrow(zn$out$Result), 4L)
  expect_true(all(rownames(zn$out$Result) == c("A/4", "A/3", "A/2", "A/1")))
})

test_that("legacy plot/boxplot/xtable examples run on the shapes that support them", {
  ## boxplot.SK() on 'aovlist' objects reconstructs the data by
  ## evaluating the stored call, so that data frame must be visible
  ## from the global environment (a test-local variable is not found:
  ## "object 'da' not found"). 'lm'/formula objects instead store the
  ## model frame in the object (E-01 fix), so they work with local data.
  set.seed(501)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:8)
  d$y <- rnorm(nrow(d), c(10, 10.2, 13, 16)[d$trt], 1)
  z1 <- SK(lm(y ~ trt, data = d), which = "trt", engine = "legacy")
  z2 <- SK(y ~ trt, data = d, which = "trt", engine = "legacy")
  da <- expand.grid(trt = factor(LETTERS[1:4]), blk = factor(1:4), rep = 1:3)
  da$y <- rnorm(nrow(da), c(10, 10, 13, 16)[da$trt] + as.numeric(da$blk) * 0.3, 1)
  assign("da_6d", da, envir = .GlobalEnv)
  za <- SK(aov(y ~ trt + Error(blk), data = da_6d), which = "trt", engine = "legacy")
  pdf(NULL)
  on.exit({ dev.off(); rm("da_6d", envir = .GlobalEnv) }, add = TRUE)
  expect_no_error(plot(z1))
  expect_no_error(plot(za))
  expect_no_error(boxplot(za))
  ## E-01 fixed: boxplot() now works on 'lm' and formula legacy objects,
  ## including with data that only exists locally (no .GlobalEnv copy).
  expect_no_error(boxplot(z1))
  expect_no_error(boxplot(z2))
  xt <- xtable(z1)
  expect_s3_class(xt, "xtable")
  # Nested legacy results do not store the fitted data, so boxplot()
  # fails with a clear message instead of a cryptic eval error (E-01).
  dn <- expand.grid(A = factor(LETTERS[1:3]), B = factor(1:4), rep = 1:4)
  dn$y <- rnorm(nrow(dn), c(10, 13, 16)[dn$A] + c(0, 2, 4, 6)[dn$B], 1)
  zn <- SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = 1, engine = "legacy")
  expect_error(boxplot(zn), "not available for this legacy")
})

test_that("SK.nest.lm accepts level names for fl1/fl2 (E-02)", {
  set.seed(501)
  dn <- expand.grid(A = factor(LETTERS[1:3]), B = factor(1:4), rep = 1:4)
  dn$y <- rnorm(nrow(dn), c(10, 13, 16)[dn$A] + c(0, 2, 4, 6)[dn$B], 1)
  zn_num <- SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = 1, engine = "legacy")
  zn_chr <- SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = "A", engine = "legacy")
  expect_equal(zn_chr$out$Result, zn_num$out$Result)
  expect_error(
    SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = "Z", engine = "legacy"),
    "not a level of factor 'A'")
  expect_error(
    SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = 99, engine = "legacy"),
    "index between 1 and 3")
  ## triple interaction: fl1/fl2 as names
  set.seed(502)
  dt <- expand.grid(A = factor(LETTERS[1:2]), B = factor(1:2), C = factor(1:2), rep = 1:4)
  dt$y <- rnorm(nrow(dt), 10 + c(0, 3)[dt$A] + c(0, 2)[dt$B] + c(0, 1)[dt$C], 1)
  zt_num <- SK(lm(y ~ A * B * C, data = dt), which = "A:B:C", fl1 = 1, fl2 = 1,
               engine = "legacy")
  zt_chr <- SK(lm(y ~ A * B * C, data = dt), which = "A:B:C", fl1 = "A", fl2 = "1",
               engine = "legacy")
  expect_equal(zt_chr$out$Result, zt_num$out$Result)
})

test_that("SK_sensitivity check-tier example runs fast", {
  set.seed(11)
  d0 <- data.frame(trt = factor(rep(LETTERS[1:4], each = 8)),
                   y = rnorm(32, rep(c(5, 5, 8, 8), each = 8)))
  s <- SK_sensitivity(lm(y ~ trt, data = d0), which = "trt", methods = "mvnorm",
                      mc.control = list(min.B = 99L, max.B = 199L, batch = 50L,
                                        target.mcse = 0.05))
  expect_s3_class(s, "SK.sensitivity")
})

test_that("single-group contrasts example returns zero rows with a note", {
  d0 <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d0$y <- rep(c(3, 4, 5, 5, 6, 4, 5, 6, 5, 4, 5, 6), 4)
  sk0 <- SK(glm(y ~ trt, poisson(), data = d0), which = "trt", B = 99, seed = 1)
  ct0 <- SK_group_contrasts(sk0)
  expect_equal(nrow(ct0), 0L)
  expect_true(!is.null(attr(ct0, "note")))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_no_error(SK_contrast_plot(sk0))
})
