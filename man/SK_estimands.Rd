% Hand-written; do not run roxygen2::roxygenise() on this package.
\name{SK_estimands}
\alias{SK_estimands}
\alias{print.SK.estimands}
\title{Scott-Knott Grouping Letters for Estimands With a Covariance Matrix}
\usage{
SK_estimands(theta, vcov, labels = NULL, scale = "identity",
  sig.level = 0.05, engine = c("mvnorm", "chisq"), seed = NULL,
  direction = c("decreasing", "increasing"), B = NULL)
}
\arguments{
\item{theta}{Numeric vector of estimand estimates, already on the
inference scale named by \code{scale} (for example logit for a fraction,
log for a positive time). No transformation is applied.}
\item{vcov}{Joint covariance matrix of \code{theta} on the same scale,
square with dimension \code{length(theta)}. It is symmetrised; if it is
not positive semidefinite beyond numerical tolerance (as can happen with
pairwise-complete bootstrap covariances), negative eigenvalues are clipped
to zero, a warning is issued, and the correction is recorded in the
result.}
\item{labels}{Labels for the estimands; defaults to \code{names(theta)}
or \code{E1, E2, ...}.}
\item{scale}{Name of the inference scale \code{theta} and \code{vcov} are
on (for example \code{"identity"}, \code{"logit"}, \code{"log"}). Recorded
in the result; never used to transform the inputs.}
\item{sig.level}{Significance level for accepting a split.}
\item{engine}{Calibration engine: \code{"mvnorm"} (default, adaptive Monte
Carlo under the multivariate-normal null) or \code{"chisq"} (uncalibrated,
not recommended for confirmatory work). The constrained bootstrap engine
of \code{\link{SK}} needs a model object and is not available here.}
\item{seed}{Optional seed for the Monte Carlo calibration; the caller's
RNG state is restored.}
\item{direction}{Which end receives letter \code{"a"}:
\code{"decreasing"} (default, largest theta is \code{"a"}) or
\code{"increasing"} (smallest theta is \code{"a"}, for estimands where
smaller is better, such as median germination time).}
\item{B}{Optional fixed Monte Carlo size; \code{NULL} uses the adaptive
defaults of the generalized engine.}
}
\description{
Partitions a vector of estimand estimates into Scott-Knott groups using
their joint covariance matrix, with the same covariance-aware engine used
for estimated marginal means. This is the entry point for estimands that
do not come from a fitted model object (for example bootstrap estimands
such as germinability fractions or median times from another package).
}
\details{
Letters are a summary of the partition on the inference scale; intervals
for the estimands themselves remain authoritative. The mvnorm calibration
assumes approximate multivariate normality of \code{theta} on that scale,
which can be optimistic with few experimental units. Multiplicity across
different estimands is the caller's responsibility: each call is one
family.
}
\value{
An object of class \code{SK.estimands}: a list with \code{table} (label,
theta, SE, group, letter, in input order), named \code{letters} and
\code{group} vectors, the node-test table \code{stat}, clusters
\code{clus}, and the recorded \code{scale}, \code{direction},
\code{sig.level}, \code{engine}, \code{seed}, the covariance matrix
actually used (\code{vcov}, after any PSD correction) and \code{psd}
diagnostics.
}
\examples{
theta <- c(A = 0.2, B = 0.25, C = 1.4, D = 1.5)
V <- diag(0.01, 4); V[1, 2] <- V[2, 1] <- 0.003
SK_estimands(theta, V, scale = "logit", seed = 1)
SK_estimands(theta, V, scale = "log", direction = "increasing", seed = 1)
}
