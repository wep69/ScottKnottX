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

test_that("SK_interaction with one ordinal category returns that category only", {
  skip_if_not_installed("ordinal")
  set.seed(2004)
  d <- expand.grid(trt = factor(LETTERS[1:3]), dose = factor(c("low", "high")), rep = 1:40)
  eta <- c(-1, 0, 1)[d$trt] + .5 * (d$dose == "high") + rlogis(nrow(d), 0, 1)
  d$score <- ordered(cut(eta, breaks = c(-Inf, -.8, 0, .8, Inf), labels = 1:4))
  m <- ordinal::clm(score ~ trt * dose, data = d, link = "logit")
  z <- SK_interaction(m, ~ trt * dose, simple = "trt", target = "probability",
                      category = "4", B = 99, preflight = "none", seed = 300)
  expect_s3_class(z, "SK.list")
  a <- z$analyses[[1L]]
  # Two strata remain (one per dose level), both for category 4 only.
  expect_s3_class(a, "SK.by")
  expect_length(a$strata, 2)
  tab <- SK_table(a)
  expect_true(all(tab$score == "4"))
  expect_true(all(is.finite(tab$SE)))
  expect_true(all(tab$prob > 0 & tab$prob < 1))
})
