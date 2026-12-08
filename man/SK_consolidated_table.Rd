% Hand-written for Phase 6D from the roxygen in R/bootstrap-ci.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_consolidated_table}
\alias{SK_consolidated_table}
\title{Consolidated Table: mvnorm and Bootstrap Intervals Side by Side}
\usage{
SK_consolidated_table(x, B = 999, level = 0.95, seed = NULL,
  ci.type = c("percentile", "normal", "bca"), bca = TRUE)
}
\arguments{
\item{x}{An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
object.}
\item{B}{Number of bootstrap replicates passed to
\code{SK_bootstrap_ci()} (default 999).}
\item{level}{Confidence level for both interval systems (default
0.95).}
\item{seed}{Optional reproducibility seed, passed to
\code{SK_bootstrap_ci()}. The user's random-number state is
restored afterwards.}
\item{ci.type}{Which bootstrap interval to report: \code{"percentile"}
(default), \code{"normal"}, or \code{"bca"}.}
\item{bca}{Logical; compute the BCa interval when feasible (passed to
\code{SK_bootstrap_ci()}; only used when \code{ci.type = "bca"}).}
}
\description{
Builds one table per analysis from an \code{SK.generalized} object
(one table per stratum for \code{SK.by}, one per analysis for
\code{SK.list}) with, for every level, the estimate and standard error
from \code{SK_table()}, the mvnorm/emmeans interval, the parametric
bootstrap interval from \code{SK_bootstrap_ci()} (same model, scales
and level), the Scott-Knott group letter, and \code{B.used}.
}
\details{
The mvnorm interval is taken from the \code{SK} table itself when the
requested \code{level} matches the level used by the \code{SK()} call
(so it is identical to \code{SK_table()} by construction); otherwise
it is recomputed as estimate +/- the t (or normal, when no finite
degrees of freedom are stored) critical value times the standard
error. The bootstrap interval is computed on the display scale of the
\code{SK} object.

Bootstrap intervals need \code{SK_bootstrap_ci()}, which supports
\code{lm}/\code{glm}/\code{negbin}/\code{lmerMod}/\code{glmerMod}
models. For other model classes the bootstrap columns are \code{NA},
a warning is issued, and the reason is recorded in the
\code{boot.note} attribute; the mvnorm columns are still returned.
Legacy \code{SK} objects are not supported: they store neither the
fitted model nor the covariance matrix, so neither interval system
can be rebuilt from them (re-run \code{SK()} on the model object).
}
\value{
A data frame of class \code{SK.consolidated} (a named list of
them for \code{SK.list}) with the identifying columns of the
\code{SK} table and \code{estimate}, \code{SE},
\code{lower.mvnorm}, \code{upper.mvnorm}, \code{lower.boot},
\code{upper.boot}, \code{boot.SE}, \code{group} (Scott-Knott
letter) and \code{B.used}. Attributes record \code{level},
\code{mvnorm.level}, \code{B}, \code{B.used}, \code{ci.type},
\code{seed}, the scales, the engine, and \code{boot.note} /
\code{bca.note} when applicable.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple consolidated table (small B, no BCa, for speed)
ct <- SK_consolidated_table(sk, B = 49, seed = 6201, bca = FALSE)
ct

## Example 2: realistic comparison at the 90\% level, normal bootstrap interval
ct90 <- SK_consolidated_table(sk, B = 99, level = 0.90,
  ci.type = "normal", seed = 6201, bca = FALSE)
ct90

## Example 3: limit case -- a model class without bootstrap support
## (betareg): the bootstrap columns are NA with a warning, and the
## reason is recorded in the boot.note attribute.
\dontrun{
set.seed(4201)
db <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:45)
mu <- c(.22, .27, .54, .78)[db$trt]
phi <- c(18, 35, 14, 45)[db$trt]
db$prop <- rbeta(nrow(db), mu * phi, (1 - mu) * phi)
sk_beta <- SK(betareg::betareg(prop ~ trt | trt, data = db),
  which = "trt", target = "mean")
ct_beta <- SK_consolidated_table(sk_beta, B = 49, seed = 6201)
ct_beta
attr(ct_beta, "boot.note")
}
}
