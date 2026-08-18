\name{SK_preflight}
\alias{SK_preflight}
\alias{print.SK.preflight}
\title{Pre-Flight Diagnostics for Model-Based Scott-KnottX Grouping}
\description{
Checks fitted-model conditions that can undermine downstream EMM grouping
before partitions and publication graphics are interpreted.
}
\usage{
SK_preflight(model, simulate = FALSE, nsim = 250L,
  min.clusters = 10L, separation.coef = 20, ...)

\method{print}{SK.preflight}(x, ...)
}
\arguments{
  \item{model}{A supported fitted model.}
  \item{simulate}{If TRUE, optionally run compact DHARMa diagnostics for supported GLMM-like models.}
  \item{nsim}{Number of DHARMa simulations.}
  \item{min.clusters}{Threshold used to flag small mixed-model cluster counts.}
  \item{separation.coef}{Simple absolute coefficient threshold used to flag possible GLM instability/separation.}
  \item{x}{An \code{SK.preflight} object.}
  \item{...}{Reserved for future checks.}
}
\details{
Implemented checks include GLM convergence and boundary fits, extreme binomial
probabilities, a Pearson dispersion indicator for Poisson/binomial fits,
mixed-model singularity and optimizer messages, random-effect cluster counts,
glmmTMB Hessian/convergence status, GAMLSS convergence and non-finite residuals,
and optional DHARMa residual diagnostics. These checks are screening
diagnostics, not substitutes for model-specific scientific validation.
}
\value{A list of class \code{SK.preflight} with status \code{"ok"}, \code{"review"}, or \code{"fail"}, issue table, and diagnostic details.}
\examples{
## Example 1: ordinary Poisson GLM
set.seed(1)
d <- data.frame(y = rpois(40, 5), trt = factor(rep(LETTERS[1:4], each = 10)))
m <- glm(y ~ trt, poisson(), data = d)
SK_preflight(m)

## Example 2: deliberately separated binomial fit
d2 <- data.frame(y = c(rep(0, 10), rep(1, 10)),
                 trt = factor(rep(c("A", "B"), each = 10)))
m2 <- suppressWarnings(glm(y ~ trt, binomial(), data = d2))
SK_preflight(m2)

## Example 3: mixed model cluster screening
\dontrun{
library(lme4)
d3 <- expand.grid(trt = factor(LETTERS[1:3]), block = factor(1:6))
d3$y <- rnorm(nrow(d3), c(2, 4, 6)[d3$trt], 0.5)
m3 <- lmer(y ~ trt + (1 | block), data = d3)
SK_preflight(m3, min.clusters = 10)
SK_preflight(m3, simulate = TRUE, nsim = 500)
}
}
