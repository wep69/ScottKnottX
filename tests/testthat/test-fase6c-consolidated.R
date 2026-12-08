# Phase 6C: consolidated tables/figures, H/E analogues, justified 3D ----------
# Fast tests: small B, fixed seeds. The figures in inst/figures-fase6/
# are the rendered evidence; the tests check the numbers behind them.

.sk_6c_glm <- function() {
  set.seed(5)
  d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
  d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
  m <- glm(y ~ trt, poisson(), data = d)
  list(d = d, m = m, sk = SK(m, which = "trt", B = 99, seed = 1))
}

test_that("SK_consolidated_table matches SK_table and SK_bootstrap_ci", {
  f <- .sk_6c_glm()
  ct <- SK_consolidated_table(f$sk, B = 99, seed = 7)
  expect_s3_class(ct, "SK.consolidated")
  expect_equal(nrow(ct), 5L)
  expect_true(all(c("trt", "estimate", "SE", "lower.mvnorm", "upper.mvnorm",
                    "lower.boot", "upper.boot", "boot.SE", "group", "B.used") %in% names(ct)))
  tab <- SK_table(f$sk)
  # Same rows (same order: descending estimate).
  expect_equal(as.character(ct$trt), as.character(tab$trt))
  expect_equal(ct$estimate, unname(tab$rate), tolerance = 1e-8)
  expect_equal(ct$SE, unname(tab$SE), tolerance = 1e-8)
  # mvnorm interval is the SK_table interval at level 0.95.
  expect_equal(ct$lower.mvnorm, unname(tab$asymp.LCL), tolerance = 1e-8)
  expect_equal(ct$upper.mvnorm, unname(tab$asymp.UCL), tolerance = 1e-8)
  expect_equal(ct$group, as.character(tab$Group))
  # Bootstrap interval is SK_bootstrap_ci with the same seed/B.
  ci <- SK_bootstrap_ci(f$m, which = "trt", B = 99, seed = 7, bca = FALSE)
  ii <- match(ct$trt, ci$level)
  expect_equal(ct$lower.boot, unname(ci$lower.percentile[ii]), tolerance = 1e-8)
  expect_equal(ct$upper.boot, unname(ci$upper.percentile[ii]), tolerance = 1e-8)
  expect_equal(ct$boot.SE, unname(ci$boot.SE[ii]), tolerance = 1e-8)
  expect_true(all(ct$B.used == 99))
  expect_equal(attr(ct, "level"), 0.95)
  expect_equal(attr(ct, "ci.type"), "percentile")
  expect_null(attr(ct, "boot.note"))
})

test_that("SK_consolidated_table at another level recomputes the mvnorm CI", {
  f <- .sk_6c_glm()
  ct <- SK_consolidated_table(f$sk, B = 99, level = 0.90, seed = 7)
  # df is Inf here, so the critical value is the normal one.
  man.lo <- ct$estimate - stats::qnorm(0.95) * ct$SE
  man.hi <- ct$estimate + stats::qnorm(0.95) * ct$SE
  expect_equal(ct$lower.mvnorm, man.lo, tolerance = 1e-8)
  expect_equal(ct$upper.mvnorm, man.hi, tolerance = 1e-8)
  expect_equal(attr(ct, "mvnorm.level"), 0.90)
  # And the bootstrap interval is the 90% one.
  ci <- SK_bootstrap_ci(f$m, which = "trt", B = 99, level = 0.90, seed = 7, bca = FALSE)
  ii <- match(ct$trt, ci$level)
  expect_equal(ct$lower.boot, unname(ci$lower.percentile[ii]), tolerance = 1e-8)
  expect_equal(ct$upper.boot, unname(ci$upper.percentile[ii]), tolerance = 1e-8)
  # The 90% intervals are strictly narrower than the 95% ones.
  ct95 <- SK_consolidated_table(f$sk, B = 99, level = 0.95, seed = 7)
  expect_true(all(ct$upper.mvnorm - ct$lower.mvnorm < ct95$upper.mvnorm - ct95$lower.mvnorm))
})

test_that("SK_consolidated_table is reproducible and validates its inputs", {
  f <- .sk_6c_glm()
  a <- SK_consolidated_table(f$sk, B = 99, seed = 7)
  b <- SK_consolidated_table(f$sk, B = 99, seed = 7)
  expect_identical(a, b)
  expect_error(SK_consolidated_table(f$sk, B = 0), "positive integer")
  expect_error(SK_consolidated_table(f$sk, level = 1.5), "between 0 and 1")
  expect_error(SK_consolidated_table(f$m), "SK.generalized")
})

test_that("SK_consolidated_table degrades gracefully for unsupported classes", {
  skip_if_not_installed("betareg")
  set.seed(11)
  db <- data.frame(trt = factor(rep(LETTERS[1:4], each = 15)),
                   y = stats::rbeta(60, 5, 2))
  mb <- betareg::betareg(y ~ trt, data = db)
  skb <- SK(mb, which = "trt", target = "link", B = 99, seed = 1)
  expect_warning(ct <- SK_consolidated_table(skb, B = 49, seed = 3),
                 "not available for model class")
  expect_true(all(is.na(ct$lower.boot)) && all(is.na(ct$upper.boot)))
  expect_true(all(is.na(ct$B.used)))
  expect_true(is.finite(ct$lower.mvnorm[1L]))
  expect_match(attr(ct, "boot.note"), "betareg")
})

test_that("SK_forest_plot returns a ggplot from an SK object or a table", {
  f <- .sk_6c_glm()
  p1 <- SK_forest_plot(f$sk, B = 99, seed = 7)
  expect_s3_class(p1, "ggplot")
  expect_s3_class(attr(p1, "table"), "SK.consolidated")
  ct <- SK_consolidated_table(f$sk, B = 99, seed = 7)
  p2 <- SK_forest_plot(ct)
  expect_s3_class(p2, "ggplot")
  # Two interval layers (mvnorm + bootstrap) are drawn.
  layers <- vapply(p1$layers, function(l) class(l$geom)[1L], character(1))
  expect_true("GeomErrorbar" %in% layers)
  expect_true("GeomPoint" %in% layers)
})

test_that("SK_partition_stability is reproducible and internally consistent", {
  f <- .sk_6c_glm()
  st <- SK_partition_stability(f$sk, B = 49, seed = 7, mc.B = 99)
  expect_s3_class(st, "SK.partition.stability")
  expect_equal(nrow(st), 10L) # 5*4/2 pairs
  expect_true(all(st$stability >= 0 & st$stability <= 1))
  expect_true(all(st$B.used == 49))
  mat <- attr(st, "matrix")
  expect_equal(dim(mat), c(5L, 5L))
  expect_true(isTRUE(all.equal(mat, t(mat))))
  expect_true(all(diag(mat) == 1))
  expect_true(attr(st, "exact.match") >= 0 && attr(st, "exact.match") <= 1)
  expect_equal(attr(st, "B.used"), 49L)
  expect_equal(attr(st, "mc.B"), 99L)
  # Pairs in the same observed group are the stable ones here: the
  # E-D and A-B stabilities exceed every cross-group stability.
  same <- st$stability[st$same.group.observed]
  diff <- st$stability[!st$same.group.observed]
  expect_true(min(same) > max(diff))
  # Fully reproducible with the same seed (bootstrap draws + inner
  # calibrations are both seeded).
  st2 <- SK_partition_stability(f$sk, B = 49, seed = 7, mc.B = 99)
  expect_identical(st, st2)
  # A different seed gives a different (but valid) answer.
  st3 <- SK_partition_stability(f$sk, B = 49, seed = 8, mc.B = 99)
  expect_false(identical(st, st3))
  expect_true(all(st3$stability >= 0 & st3$stability <= 1))
  expect_error(SK_partition_stability(f$m), "SK.generalized")
})

test_that("SK_stability_plot returns a ggplot", {
  f <- .sk_6c_glm()
  st <- SK_partition_stability(f$sk, B = 29, seed = 7, mc.B = 99)
  p <- SK_stability_plot(st)
  expect_s3_class(p, "ggplot")
  expect_error(SK_stability_plot(st$stability), "SK_partition_stability")
})

test_that("SK_emm_cov_heatmap shows V and its correlation form", {
  f <- .sk_6c_glm()
  p <- SK_emm_cov_heatmap(f$sk)
  expect_s3_class(p, "ggplot")
  expect_equal(attr(p, "V"), f$sk$vcov)
  expect_equal(attr(p, "correlation"), stats::cov2cor(f$sk$vcov))
  expect_true(is.finite(attr(p, "condition")) && attr(p, "condition") >= 1)
  pc <- SK_emm_cov_heatmap(f$sk, type = "correlation")
  expect_s3_class(pc, "ggplot")
  expect_true(all(diag(attr(pc, "correlation")) == 1))
  expect_error(SK_emm_cov_heatmap(f$m), "SK.generalized")
})

test_that("SK_split_tree reconstructs the partition tree from stat", {
  f <- .sk_6c_glm()
  p <- SK_split_tree(f$sk)
  expect_s3_class(p, "ggplot")
  nd <- attr(p, "nodes")
  ed <- attr(p, "edges")
  # One non-leaf node per tested node in stat.
  expect_equal(sum(nd$kind != "leaf"), nrow(f$sk$stat))
  # Root statistics are the first stat row.
  root <- nd[nd$kind == "split" & nd$depth == 0, ]
  expect_equal(nrow(root), 1L)
  expect_equal(root$W, f$sk$stat$W[1L])
  expect_equal(root$p.value, f$sk$stat$P.value[1L])
  expect_equal(root$B.used, f$sk$stat$B.used[1L])
  expect_equal(root$MCSE, f$sk$stat$MCSE[1L])
  # Every edge joins two nodes that exist.
  expect_true(all(ed$parent %in% nd$id) && all(ed$child %in% nd$id))
  # Every level appears exactly once across leaves and terminal groups.
  leaf.lev <- sub(" \\(.*$", "", nd$label[nd$kind == "leaf"])
  term.lev <- unlist(strsplit(sub("^group [a-z]+: ([^\n]+).*", "\\1",
                                  nd$label[nd$kind == "terminal"]), ", "))
  expect_equal(sort(c(leaf.lev, term.lev)), sort(c("E", "D", "C", "A", "B")))
  # Terminal nodes carry the group of their levels.
  tm <- nd[nd$kind == "terminal", ]
  expect_equal(sort(unique(tm$group)), c(1L, 2L))
  # A case with single-level children: lm with engine mvnorm, groups a b c c.
  set.seed(1301)
  d4 <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
  d4$y <- stats::rnorm(nrow(d4), c(2, 2.1, 5, 8)[d4$trt], 0.7)
  m4 <- lm(y ~ trt, data = d4)
  sk4 <- SK(m4, which = "trt", engine = "mvnorm", B = 99, seed = 1)
  expect_equal(as.character(sk4$table$Group), c("a", "b", "c", "c"))
  p4 <- SK_split_tree(sk4)
  nd4 <- attr(p4, "nodes")
  lf4 <- nd4[nd4$kind == "leaf", ]
  expect_equal(nrow(lf4), 2L)
  expect_equal(lf4$label, c("D (a)", "C (b)"))
  expect_equal(sum(nd4$kind != "leaf"), nrow(sk4$stat))
})

test_that("SK_group_contrasts matches the manual c'Vc computation", {
  f <- .sk_6c_glm()
  gc <- SK_group_contrasts(f$sk)
  expect_s3_class(gc, "SK.group.contrasts")
  expect_equal(nrow(gc), 1L) # groups {E,D,C} vs {A,B}
  expect_equal(gc$group1, 1L)
  expect_equal(gc$group2, 2L)
  expect_equal(gc$label1, "a")
  expect_equal(gc$label2, "b")
  expect_equal(gc$n1, 3L)
  expect_equal(gc$n2, 2L)
  th <- f$sk$table$SK.analysis.estimate
  V <- f$sk$vcov
  i1 <- which(f$sk$table$SK.numeric.group == 1)
  i2 <- which(f$sk$table$SK.numeric.group == 2)
  cv <- numeric(5)
  cv[i1] <- 1 / length(i1)
  cv[i2] <- -1 / length(i2)
  man.est <- sum(cv * th)
  man.se <- sqrt(drop(t(cv) %*% V %*% cv))
  expect_equal(gc$estimate, man.est, tolerance = 1e-10)
  expect_equal(gc$SE, man.se, tolerance = 1e-10)
  expect_equal(gc$statistic, man.est / man.se, tolerance = 1e-10)
  expect_equal(gc$p.value, 2 * stats::pnorm(-abs(man.est / man.se)), tolerance = 1e-10)
  expect_true(gc$lower < gc$estimate && gc$estimate < gc$upper)
  expect_equal(attr(gc, "scale"), "link")
  # The contrast is on the link scale, so it is not the difference of
  # the response-scale means.
  expect_false(isTRUE(all.equal(gc$estimate,
                                mean(f$sk$table$rate[i1]) - mean(f$sk$table$rate[i2]),
                                tolerance = 1e-6)))
})

test_that("SK_group_contrasts with one group returns zero rows, not an error", {
  set.seed(3)
  d0 <- expand.grid(trt = factor(LETTERS[1:3]), rep = 1:10)
  d0$y <- stats::rpois(nrow(d0), 5)
  m0 <- glm(y ~ trt, poisson(), data = d0)
  sk0 <- SK(m0, which = "trt", B = 99, seed = 1)
  gc0 <- SK_group_contrasts(sk0)
  expect_equal(nrow(gc0), 0L)
  expect_match(attr(gc0, "note"), "single Scott-Knott group")
  p0 <- SK_contrast_plot(sk0)
  expect_s3_class(p0, "ggplot")
})

test_that("SK_contrast_plot returns a ggplot", {
  f <- .sk_6c_glm()
  p <- SK_contrast_plot(f$sk)
  expect_s3_class(p, "ggplot")
  expect_s3_class(attr(p, "contrasts"), "SK.group.contrasts")
})

test_that("SK_interaction_surface_3d grid matches predict()", {
  skip_if_not_installed("plotly")
  set.seed(6201)
  d3 <- expand.grid(trt = factor(LETTERS[1:3]), dose = c(0, 25, 50, 75, 100), rep = 1:4)
  lam <- exp(0.8 + c(0, 0.4, 0.8)[d3$trt] + c(0, 0.02, 0.005)[d3$trt] * d3$dose)
  d3$y <- stats::rpois(nrow(d3), lam)
  m3 <- glm(y ~ trt * dose, poisson(), data = d3)
  s3 <- SK_interaction_surface_3d(m3, "trt", "dose", interactive = TRUE)
  expect_s3_class(s3, "plotly")
  g3 <- attr(s3, "grid")
  expect_equal(nrow(g3), 75L) # 25 dose points x 3 treatments
  man <- as.numeric(stats::predict(m3, newdata = g3[, c("trt", "dose")], type = "response"))
  expect_equal(g3$fitted, man, tolerance = 1e-8)
  # Static fallback draws without error and returns the same grid.
  pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  g3s <- SK_interaction_surface_3d(m3, "trt", "dose", interactive = FALSE)
  expect_equal(g3s$fitted, man, tolerance = 1e-8)
  # Input validation.
  expect_error(SK_interaction_surface_3d(m3, "trt", "rep"),
               "was not found in the model frame")
  expect_error(SK_interaction_surface_3d(m3, "trt", "trt"),
               "must be numeric")
  expect_error(SK_interaction_surface_3d(m3, "dose", "dose"),
               "must be a factor")
})

test_that("SK_bootstrap_3d draws match SK_bootstrap_ci draws", {
  skip_if_not_installed("plotly")
  f <- .sk_6c_glm()
  b3 <- SK_bootstrap_3d(f$sk, B = 99, seed = 7, interactive = TRUE)
  expect_s3_class(b3, "plotly")
  draws <- attr(b3, "draws")
  expect_equal(dim(draws), c(5L, 99L))
  ci <- SK_bootstrap_ci(f$m, which = "trt", B = 99, seed = 7, bca = FALSE)
  labels <- attr(b3, "labels")
  # b3 draws are in table order (E D C A B); ci draws are in emmeans
  # order (A B C D E): reorder the ci draws into table order.
  expect_equal(unname(draws),
               unname(attr(ci, "boot.draws")[match(labels, ci$level), ]),
               tolerance = 1e-10)
  # Static fallback draws without error.
  pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  b3s <- SK_bootstrap_3d(f$sk, B = 99, seed = 7, interactive = FALSE)
  expect_equal(dim(b3s), c(5L, 99L))
  # From a bootstrap-ci table directly.
  b3c <- SK_bootstrap_3d(ci, interactive = TRUE)
  expect_s3_class(b3c, "plotly")
  expect_equal(attr(b3c, "draws"), attr(ci, "boot.draws"))
})

test_that("6C functions work per stratum for SK.by", {
  set.seed(21)
  dby <- expand.grid(trt = factor(LETTERS[1:4]), dose = factor(c("low", "high")), rep = 1:10)
  dby$y <- stats::rpois(nrow(dby), c(3, 3.1, 6, 9)[dby$trt] * ifelse(dby$dose == "high", 1.2, 1))
  mby <- glm(y ~ trt * dose, poisson(), data = dby)
  skby <- SK(mby, which = "trt", by = "dose", B = 99, seed = 1)
  expect_s3_class(skby, "SK.by")
  ct <- SK_consolidated_table(skby, B = 49, seed = 5)
  expect_equal(nrow(ct), 8L)
  expect_true(all(c("low", "high") %in% as.character(ct$dose)))
  # Estimates still match the per-stratum SK_table.
  expect_equal(ct$estimate, unname(skby$table$rate), tolerance = 1e-8)
  st <- SK_partition_stability(skby, B = 19, seed = 5, mc.B = 99)
  expect_equal(nrow(st), 12L) # 2 strata x 6 pairs
  expect_true(all(st$stability >= 0 & st$stability <= 1))
  gc <- SK_group_contrasts(skby)
  expect_true(nrow(gc) >= 0L)
  expect_true(all(c("group1", "group2", "estimate", "SE") %in% names(gc)))
})
