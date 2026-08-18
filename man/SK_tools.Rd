\name{SK_tools}
\alias{SK_diagnostics}
\title{Extract Tables and Diagnostics from Scott-Knott Results}
\description{Utilities for reproducible reporting and quality control of generalized Scott-Knott results.}
\usage{
SK_diagnostics(x, ...)
}
\arguments{
  \item{x}{A Scott-Knott result.}
  \item{...}{Reserved for extensions.}
}
\value{\code{SK_table} returns a data frame or named list of data frames. \code{SK_diagnostics} returns diagnostic lists.}
\examples{
set.seed(401)
d <- data.frame(trt = factor(rep(LETTERS[1:4], each = 12)))
d$y <- rpois(nrow(d), c(3, 3.2, 7, 10)[d$trt])
m <- glm(y ~ trt, poisson(), data = d)
sk <- SK(m, which = "trt", B = 299, seed = 31)

## Example 1
SK_table(sk)

## Example 2
SK_diagnostics(sk)

## Example 3: conditional result
set.seed(402)
d$env <- factor(rep(c("E1", "E2"), length.out = nrow(d)))
m2 <- glm(y ~ trt * env, poisson(), data = d)
sk2 <- SK(m2, which = "trt", by = "env", B = 299, seed = 32)
SK_table(sk2)
}
