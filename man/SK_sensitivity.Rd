\name{SK_sensitivity}
\alias{SK_sensitivity}
\alias{print.SK.sensitivity}
\title{Sensitivity Analysis for Scott-KnottX Partitions}
\usage{
SK_sensitivity(model, which, by = NULL, methods = NULL, B = NULL,
  mc.control = list(min.B = 499L, max.B = 9999L, batch = 250L,
                    target.mcse = 0.003), seed = 2026L, ...)
}
\arguments{
\item{model}{A fitted \code{lmerMod}, \code{glmerMod}, or \code{geeglm} model.}
\item{which}{Factor or interaction to partition.}
\item{by}{Optional conditioning variables.}
\item{methods}{Alternative small-sample/calibration methods. For \code{lmerMod},
\code{kenward-roger}, \code{satterthwaite}, or \code{asymptotic}; for
\code{glmerMod}, \code{mvnorm} or \code{bootstrap}; for \code{geeglm}, use one or more covariance choices such as \code{robust}, \code{naive}, \code{vbeta.j1s}, or \code{vbeta.fij}.}
\item{B}{Optional fixed Monte Carlo size.}
\item{mc.control}{Adaptive Monte Carlo controls.}
\item{seed}{Random seed.}
\item{...}{Arguments passed to \code{SK()}.}
}
\description{
Repeats a Scott-KnottX grouping analysis under alternative finite-sample, calibration, or covariance-estimator choices and compares the resulting exclusive partitions. The
comparison is a fitted-data sensitivity analysis, not a replacement for a
Monte Carlo validation study.
}
\value{
An object of class \code{SK.sensitivity} containing each analysis, a pairwise
co-membership agreement matrix, and an exact-partition agreement matrix.
}
\examples{
\dontrun{
## Example 1: asymptotic LMM sensitivity run
library(lme4)
d <- expand.grid(trt = factor(LETTERS[1:4]), block = factor(1:12))
d$y <- c(3, 3.2, 6, 9)[d$trt] + rnorm(nrow(d), 0, 0.5)
lmm <- lmer(y ~ trt + (1 | block), data = d)
SK_sensitivity(lmm, which = "trt", methods = "asymptotic")

## Example 2: finite-sample LMM comparison
SK_sensitivity(lmm, which = "trt",
  methods = c("kenward-roger", "satterthwaite", "asymptotic"))

## Example 3: GLMM MVN versus constrained bootstrap
d$y_count <- rpois(nrow(d), c(3, 4, 7, 11)[d$trt])
glmm <- glmer(y_count ~ trt + (1 | block), poisson(), data = d)
SK_sensitivity(glmm, which = "trt",
  methods = c("mvnorm", "bootstrap"), B = 499)

## Example 4: GEE sandwich/model-based covariance sensitivity
library(geepack)
gdat <- transform(d, id = block, time = as.integer(trt))
gee <- geeglm(y_count ~ trt, id = id, corstr = "exchangeable", data = gdat)
SK_sensitivity(gee, which = "trt", methods = c("robust", "naive"))
}
}
