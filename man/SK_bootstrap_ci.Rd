\name{SK_bootstrap_ci}
\alias{SK_bootstrap_ci}
\alias{print.SK.bootstrap.ci}
\title{Parametric Bootstrap Confidence Intervals for Estimated Marginal Means}
\usage{
SK_bootstrap_ci(model, which, by = NULL, B = 999, level = 0.95,
  seed = NULL, averaging.scale = c("model", "response"),
  display.scale = c("response", "model", "link"),
  weights = "equal", at = NULL, emm.args = list(),
  component = NULL, what = NULL, bca = TRUE)
}
\arguments{
\item{model}{A fitted \code{lm}, \code{glm}, \code{negbin}, \code{lmerMod}, or
\code{glmerMod} model.}
\item{which}{Factor or interaction whose EMMs are intervalled.}
\item{by}{Optional conditioning variables.}
\item{B}{Number of bootstrap replicates (default 999).}
\item{level}{Confidence level (default 0.95).}
\item{seed}{Optional reproducibility seed. The user's random-number state is
restored afterwards.}
\item{averaging.scale}{Scale on which predictions are averaged:
\code{"model"} (default) or \code{"response"}.}
\item{display.scale}{Scale of the returned estimates: \code{"response"}
(default) or \code{"model"} (\code{"link"} is an alias of \code{"model"}).}
\item{weights}{Marginal-averaging weights passed to \code{emmeans}.}
\item{at}{Reference-grid \code{at} specifications passed to \code{emmeans}.}
\item{emm.args}{Additional arguments passed to \code{emmeans}.}
\item{component, what}{Passed to \code{emmeans} for models that use them.}
\item{bca}{Logical; compute the BCa interval when feasible (default
\code{TRUE}). See Details.}
}
\description{
Simulates new responses from the fitted model (parametric bootstrap under
the fitted model, not under a null hypothesis), refits the model, and
recomputes the estimated marginal means (EMMs) in each replicate. Returns
one row per EMM level with a bootstrap standard error, a percentile
interval, a normal interval, and a BCa interval when it can be computed.
}
\details{
This is an interval for the estimate itself, not a test: unlike
\code{SK(engine = "bootstrap")}, which resamples under a node null
hypothesis to calibrate split decisions, the replicates here are drawn from
the unrestricted fitted model.

The BCa interval needs a jackknife acceleration constant, which refits the
model once per observation. BCa is therefore attempted only when the number
of observations is at most 150 (and is skipped, with a note in the
\code{bca.note} attribute, when the jackknife refits fail or the bias
correction is undefined). Set \code{bca = FALSE} to skip it, which is also
the fast option for mixed models. No coverage is claimed for any interval
beyond what the validation simulation in the package development log shows.

When \code{averaging.scale = "model"} (the default) the EMMs are linear
functions of the coefficients, so each replicate is evaluated from the
refitted coefficients through the EMM linear-function matrix instead of
rebuilding the \code{emmeans} grid; the result is identical to rebuilding
the grid and is checked against it. With
\code{averaging.scale = "response"} the grid is rebuilt in every replicate,
which is slower.

For mixed models the simulation uses \code{stats::simulate()} defaults,
i.e. new random effects are drawn from their estimated distribution
(unconditional parametric bootstrap), which matches the population-level
EMM estimand.

Failed refits (for example separation in a bootstrap replicate) are
dropped and counted in the \code{B.failed} attribute; \code{B.used} is the
number of successful replicates.
}
\value{
An object of class \code{SK.bootstrap.ci} (a data frame) with one row per
EMM level and columns \code{level}, \code{estimate}, \code{boot.SE},
\code{lower.percentile}, \code{upper.percentile}, \code{lower.bca},
\code{upper.bca}, \code{lower.normal}, \code{upper.normal}, and
\code{B.used}. Attributes record \code{B}, \code{B.failed}, \code{level},
\code{seed}, the method, the scales, and the bootstrap draws
(\code{boot.draws}, levels by successful replicates).
}
\examples{
set.seed(101)
d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
d$y <- rnorm(nrow(d), c(2, 2.1, 5, 8)[d$trt], 0.7)
m <- lm(y ~ trt, data = d)
ci <- SK_bootstrap_ci(m, which = "trt", B = 199, seed = 1)
ci
}
