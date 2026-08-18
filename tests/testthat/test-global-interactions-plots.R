test_that("global interaction scope uses one family budget across list analyses", {
  set.seed(1401)
  d <- expand.grid(A = factor(letters[1:3]), B = factor(c("b1", "b2")),
                   C = factor(c("c1", "c2")), rep = 1:12)
  d$y <- rpois(nrow(d), exp(.2 + .45 * as.numeric(d$A) +
                            .35 * (d$B == "b2") + .15 * (d$C == "c2")))
  m <- glm(y ~ A * B * C, poisson(), data = d)
  z <- SK_interaction(m, ~ A * B | C,
                      simple = list(A = "A", B = "B", AB = c("A", "B")),
                      family.scope = "global", multiplicity = "sidak",
                      engine = "mvnorm", B = 199, preflight = "none", seed = 141)
  expect_s3_class(z, "SK.list")
  expect_true(is.finite(z$global.family.size) && z$global.family.size > 1)
  sizes <- unlist(lapply(z$analyses, function(a) {
    if (inherits(a, "SK.by")) vapply(a$strata, `[[`, numeric(1), "family.size") else a$family.size
  }))
  expect_true(all(sizes == z$global.family.size))
})

test_that("all publication group displays return buildable ggplot objects", {
  skip_if_not_installed("ggplot2")
  set.seed(1402)
  d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:18)
  d$y <- rpois(nrow(d), c(3, 3.1, 6, 9, 13)[d$trt])
  z <- SK(glm(y ~ trt, poisson(), data = d), which = "trt",
          engine = "mvnorm", B = 199, preflight = "none", seed = 142)
  for (g in c("letters", "bands", "brackets", "none")) {
    p <- SK_plot(z, group.display = g, show.data = "no")
    expect_s3_class(p, "ggplot")
    expect_no_error(ggplot2::ggplot_build(p))
  }
})
