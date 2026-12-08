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
\item{model}{A fitted \code{lmerMod}, \code{glmerMod}, \code{lm}, \code{glm}, or \code{geeglm} model.}
\item{which}{Factor or interaction to partition.}
\item{by}{Optional conditioning variables.}
\item{methods}{Alternative small-sample/calibration methods. For \code{lmerMod},
\code{kenward-roger}, \code{satterthwaite}, or \code{asymptotic}; for
\code{lmerMod} with a calibration comparison, \code{mvnorm} or
\code{bootstrap}; for \code{glmerMod}, \code{lm}, and \code{glm},
\code{mvnorm} or \code{bootstrap}; for \code{geeglm}, use one or more covariance choices such as \code{robust}, \code{naive}, \code{vbeta.j1s}, or \code{vbeta.fij}.}
\item{B}{Optional fixed Monte Carlo size.}
\item{mc.control}{Adaptive Monte Carlo controls.}
\item{seed}{Random seed.}
\item{...}{Arguments passed to \code{SK()}.}
}
\description{
Repeats a Scott-KnottX grouping analysis under alternative finite-sample, calibration, or covariance-estimator choices and compares the resulting exclusive partitions. The
comparison is a fitted-data sensitivity analysis, not a replacement for a
Monte Carlo validation study. When partitions diverge, the print method
lists the tested nodes where two methods reached different accept/reject
decisions, with their p-values, \code{B.used}, and engines (see
\code{divergent.nodes}).
}
\value{
An object of class \code{SK.sensitivity} containing each analysis, a pairwise
co-membership agreement matrix, an exact-partition agreement matrix, and a
\code{divergent.nodes} table listing the tested nodes where two methods
reached different accept/reject decisions (with their p-values,
\code{B.used}, and engines).
}
\examples{
## Example 0 (runs during R CMD check): a single-method lm run is
## fast once the Monte Carlo calibration is capped; it reports the
## trivially identical partition against itself
set.seed(11)
d0 <- data.frame(trt = factor(rep(LETTERS[1:4], each = 8)),
                 y = rnorm(32, rep(c(5, 5, 8, 8), each = 8)))
SK_sensitivity(lm(y ~ trt, data = d0), which = "trt", methods = "mvnorm",
  mc.control = list(min.B = 99L, max.B = 199L, batch = 50L,
                    target.mcse = 0.05))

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

## Example 3b: LM/GLM MVN versus constrained bootstrap
glm_fit <- glm(y_count ~ trt, poisson(), data = d)
SK_sensitivity(glm_fit, which = "trt",
  methods = c("mvnorm", "bootstrap"), B = 499)

## Example 4: GEE sandwich/model-based covariance sensitivity
library(geepack)
gdat <- transform(d, id = block, time = as.integer(trt))
gee <- geeglm(y_count ~ trt, id = id, corstr = "exchangeable", data = gdat)
SK_sensitivity(gee, which = "trt", methods = c("robust", "naive"))
}
}
