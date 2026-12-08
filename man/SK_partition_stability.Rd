% Hand-written for Phase 6D from the roxygen in R/bootstrap-ci.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_partition_stability}
\alias{SK_partition_stability}
\title{Partition Stability Under Parametric Bootstrap}
\usage{
SK_partition_stability(x, B = 199, seed = NULL, mc.B = 99,
  split.criterion = c("wald", "between"))
}
\arguments{
\item{x}{An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
object. The model must be supported by \code{SK_bootstrap_ci()}
(lm/glm/negbin/lmerMod/glmerMod); other classes stop with a clear
message.}
\item{B}{Number of bootstrap replicates for the EMM draws (default
199).}
\item{seed}{Optional reproducibility seed (see Details).}
\item{mc.B}{Fixed number of Monte Carlo draws used to calibrate each
split inside each bootstrap replicate (default 99). Larger values
sharpen the replicate p-values at linear cost in run time.}
\item{split.criterion}{Split statistic used inside each replicate:
\code{"wald"} (default) or \code{"between"}. Use the same value
as in the original \code{SK()} call (the default in both).}
}
\description{
Re-partitions bootstrap draws of the estimated marginal means and
records, for every pair of levels, the proportion of replicates in
which the pair falls in the same Scott-Knott group. A pair that is
together in the observed partition but rarely together under
bootstrap has an unstable split; a pair that is apart in the observed
partition but often together under bootstrap is a split the data
barely support.
}
\details{
The draws come from \code{SK_bootstrap_ci()} on the *analysis* scale
(the scale the partition was computed on), i.e. a parametric
bootstrap under the fitted model, not under a node null. Each
replicate is re-partitioned with \code{engine = "mvnorm"} at the
effective alpha of the original analysis, with the same criterion,
minimum effect and alpha method; the inner Monte Carlo calibration
of each replicate uses a fixed \code{mc.B} draws. With \code{seed}
set, the result is fully reproducible: the bootstrap draws use
\code{seed}, and replicate \code{b} calibrates its splits under
\code{seed + b - 1}.
}
\value{
A data frame of class \code{SK.partition.stability} with one
row per unordered pair of levels and columns \code{level1},
\code{level2}, \code{same.group.observed} (whether the pair shares
a group in the observed partition), \code{stability} (proportion
of replicates with the pair in the same group) and \code{B.used}.
Attributes carry the full \code{matrix} of pairwise proportions
(diagonal 1), \code{B}, \code{B.used}, \code{B.failed},
\code{seed}, \code{mc.B}, \code{exact.match} (proportion of
replicates reproducing the observed partition exactly),
\code{partitions} (the per-replicate group vectors, in label
order) and the method note. For \code{SK.by} the rows of all
strata are stacked with the stratum columns first and
\code{matrix} / \code{exact.match} become named lists per stratum.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple stability run (small B, for speed; mc.B stays
## at the default 99 to avoid coarse Monte Carlo p-values)
stab <- SK_partition_stability(sk, B = 19, seed = 6201, mc.B = 99)
stab
attr(stab, "exact.match")

## Example 2: realistic run at the defaults of the package
## (B = 199, mc.B = 99); this takes about 40 seconds and is
## therefore shown, not run, during R CMD check
\dontrun{
stab2 <- SK_partition_stability(sk, B = 199, seed = 6201, mc.B = 99)
stab2
attr(stab2, "matrix")
}

## Example 3: limit case -- only two levels, so there is a single
## pair (and a single split) whose stability is reported
set.seed(9)
d2 <- expand.grid(trt = factor(c("A", "B")), rep = 1:12)
d2$y <- rpois(nrow(d2), c(3, 9)[d2$trt])
sk2 <- SK(glm(y ~ trt, poisson(), data = d2), which = "trt", B = 99, seed = 1)
stab3 <- SK_partition_stability(sk2, B = 19, seed = 6201, mc.B = 99)
stab3
}
