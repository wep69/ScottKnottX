test_that("explicit estimand metadata reproduces response-scale regridding", {
  set.seed(1001)
  d <- expand.grid(A = factor(LETTERS[1:4]), B = factor(c("b1", "b2")), rep = 1:18)
  d <- d[!(d$A == "D" & d$B == "b2" & d$rep > 5), ]
  eta <- 0.2 + c(0, .15, .5, .8)[d$A] + .7 * (d$B == "b2")
  d$y <- rpois(nrow(d), exp(eta))
  m <- glm(y ~ A + B, poisson(), data = d)

  z <- SK(m, which = "A", averaging.scale = "response",
          inference.scale = "response", display.scale = "response",
          engine = "mvnorm", B = 199, preflight = "none", seed = 101)
  ref <- as.data.frame(emmeans::emmeans(m, ~ A, regrid = "response"))
  got <- SK_table(z)
  # SK sorts by decreasing estimate; sort both by factor level for comparison
  got_sorted <- got[order(rownames(got)), , drop = FALSE]
  ref_sorted <- ref[order(ref$A), , drop = FALSE]
  expect_equal(got_sorted$rate, ref_sorted$rate, tolerance = 1e-10)
  expect_equal(z$estimand$averaging.scale, "response")
  expect_equal(z$estimand$inference.scale, "response")
  expect_equal(z$estimand$display.scale, "response")
  expect_equal(z$estimand$reference.grid$grid.nrow, 4)
  expect_true("A" %in% z$estimand$reference.grid$grid.variables)
  expect_true(is.character(z$estimand$reference.grid$emmeans.version))
})

test_that("family scope produces explicit conservative alpha allocation", {
  set.seed(1002)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:15)
  d$y <- rpois(nrow(d), c(3, 3.5, 7, 10)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  z <- SK(m, which = "trt", engine = "mvnorm", B = 199,
          family.scope = "analysis", multiplicity = "bonferroni",
          preflight = "none", seed = 102)
  # Four ordered levels have 4*3/2 = 6 candidate contiguous nodes.
  expect_equal(z$family.size, 6)
  expect_equal(z$out$Effective.alpha, 0.05 / 6)
  expect_true(all(z$stat$Family.scope == "analysis"))
  expect_true(all(z$stat$Multiplicity == "bonferroni"))
  expect_true(all(z$stat$Nominal.alpha == 0.05))
})

test_that("adaptive Monte Carlo reports precision and actual simulation effort", {
  set.seed(1003)
  d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:20)
  d$y <- rpois(nrow(d), c(2, 2.2, 8, 15)[d$trt])
  z <- SK(glm(y ~ trt, poisson(), data = d), which = "trt",
          engine = "mvnorm", mc.control = list(min.B = 99, max.B = 499,
          batch = 50, target.mcse = 0.20), preflight = "none", seed = 103)
  expect_true(all(z$stat$B.used >= 99))
  expect_true(all(z$stat$B.used <= 499))
  expect_true(all(is.finite(z$stat$MCSE)))
  expect_true(all(z$stat$MCSE >= 0))
})
