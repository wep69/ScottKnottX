test_that("SK_estimands recovers planted groups (decreasing)", {
  theta <- c(A = 0.2, B = 0.25, C = 1.4, D = 1.5)
  V <- diag(0.01, 4); V[1, 2] <- V[2, 1] <- 0.003
  res <- SK_estimands(theta, V, scale = "logit", seed = 1, B = 999)
  expect_s3_class(res, "SK.estimands")
  expect_identical(unname(res$group), c(2L, 2L, 1L, 1L))
  expect_identical(unname(res$letters), c("b", "b", "a", "a"))
  expect_identical(names(res$letters), c("A", "B", "C", "D"))
  expect_identical(res$scale, "logit")
  expect_false(res$psd$clipped)
  expect_true(any(res$stat$Accepted))
})

test_that("direction = 'increasing' gives 'a' to the smallest estimand", {
  theta <- c(fast = log(2), mid = log(2.1), slow = log(6), slower = log(6.3))
  V <- diag(0.002, 4)
  res <- SK_estimands(theta, V, scale = "log", direction = "increasing",
                      seed = 1, B = 999)
  expect_identical(unname(res$letters), c("a", "a", "b", "b"))
  res2 <- SK_estimands(theta, V, scale = "log", seed = 1, B = 999)
  expect_identical(unname(res2$letters), c("b", "b", "a", "a"))
})

test_that("no split when estimands are indistinguishable", {
  theta <- c(A = 1, B = 1.01, C = 0.99)
  res <- SK_estimands(theta, diag(0.05, 3), seed = 1, B = 999)
  expect_true(all(res$group == 1L))
  expect_true(all(res$letters == "a"))
})

test_that("non-PSD vcov is clipped with warning and recorded", {
  theta <- c(A = 0, B = 0.1, C = 2)
  V <- matrix(c(1, 1.2, 0,
                1.2, 1, 0,
                0, 0, 0.01), 3, 3)  # negative eigenvalue
  expect_warning(res <- SK_estimands(theta, V, seed = 1, B = 999),
                 "not positive semidefinite")
  expect_true(res$psd$clipped)
  expect_true(min(eigen(res$vcov, symmetric = TRUE,
                        only.values = TRUE)$values) > -1e-8)
})

test_that("seed is reproducible and caller RNG is restored", {
  theta <- c(A = 0, B = 0.4, C = 0.45, D = 1.2)
  V <- diag(0.02, 4)
  set.seed(42); before <- .Random.seed
  r1 <- SK_estimands(theta, V, seed = 7, B = 999)
  expect_identical(.Random.seed, before)
  r2 <- SK_estimands(theta, V, seed = 7, B = 999)
  expect_identical(r1$letters, r2$letters)
  expect_identical(r1$stat$P.value, r2$stat$P.value)
})

test_that("single estimand and input validation", {
  res <- SK_estimands(c(only = 1.5), matrix(0.04, 1, 1))
  expect_identical(unname(res$letters), "a")
  expect_error(SK_estimands(c(1, NA), diag(2)), "non-finite")
  expect_error(SK_estimands(c(1, 2), diag(3)), "2 x 2")
  expect_error(SK_estimands(c(1, 2), matrix(c(0, 0, 0, 1), 2)),
               "non-positive diagonal")
  expect_error(SK_estimands(c(1, 2), diag(2), labels = c("x", "x")),
               "unique")
  expect_error(SK_estimands(c(1, 2), diag(2), sig.level = 2), "sig.level")
})

test_that("chisq engine runs and print works", {
  theta <- c(A = 0, B = 2)
  res <- SK_estimands(theta, diag(0.01, 2), engine = "chisq")
  expect_identical(unname(res$letters), c("b", "a"))
  expect_output(print(res), "Scott-Knott groups for estimands")
})
