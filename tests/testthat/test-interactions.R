test_that("emmeans-style simple effects can be requested as list", {
  set.seed(3)
  d <- expand.grid(A = factor(letters[1:3]), B = factor(c("b1", "b2")),
                   C = factor(c("c1", "c2")), rep = 1:8)
  d$y <- rpois(nrow(d), exp(.2 + .4 * as.numeric(d$A) + .3 * (d$B == "b2")))
  m <- glm(y ~ A * B * C, poisson(), data = d)
  z <- SK_interaction(m, ~ A * B * C,
                      simple = list("A", c("A", "B")), B = 199, seed = 10)
  expect_s3_class(z, "SK.list")
  expect_length(z$analyses, 2)
  expect_true(all(vapply(z$analyses, inherits, logical(1), "SK.by")))
})

test_that("explicit conditioning after pipe is retained", {
  set.seed(4)
  d <- expand.grid(A = factor(letters[1:3]), B = factor(c("b1", "b2")),
                   C = factor(c("c1", "c2")), rep = 1:8)
  d$y <- rpois(nrow(d), 2 + as.numeric(d$A) + (d$B == "b2"))
  m <- glm(y ~ A * B * C, poisson(), data = d)
  z <- SK_interaction(m, ~ A * B | C, simple = "A", B = 199, seed = 11)
  expect_s3_class(z, "SK.list")
  expect_true("C" %in% z$explicit.by)
})

test_that("Scott-Knott interaction strata use the same EMM grid as direct emmeans", {
  set.seed(41)
  d <- expand.grid(A = factor(letters[1:3]), B = factor(c("b1", "b2")),
                   C = factor(c("c1", "c2")), rep = 1:10)
  d$y <- rpois(nrow(d), exp(.2 + .35 * as.numeric(d$A) + .25 * (d$B == "b2") +
                            .15 * (d$C == "c2")))
  m <- glm(y ~ A * B * C, poisson(), data = d)
  sk <- SK_interaction(m, ~ A * B * C, simple = "A", B = 199, seed = 410)
  got <- SK_table(sk$analyses[[1L]])
  got <- got[, c("A", "B", "C", "rate")]
  ref <- as.data.frame(emmeans::emmeans(m, ~ A | B * C, type = "response"))
  ref <- ref[, c("A", "B", "C", "rate")]
  names(got)[4L] <- "estimate"
  names(ref)[4L] <- "estimate"
  got <- got[do.call(order, got[c("A", "B", "C")]), ]
  ref <- ref[do.call(order, ref[c("A", "B", "C")]), ]
  expect_equal(got$estimate, ref$estimate, tolerance = 1e-10)
})
