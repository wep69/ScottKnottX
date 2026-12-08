% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_emm_cov_heatmap}
\alias{SK_emm_cov_heatmap}
\title{Heatmap of the EMM Covariance Matrix V}
\usage{
SK_emm_cov_heatmap(x, type = c("covariance", "correlation"),
  base_size = 11, digits = 3)
}
\arguments{
\item{x}{An \code{SK.generalized} object (a list of heatmaps for
\code{SK.by} / \code{SK.list}).}
\item{type}{\code{"covariance"} (default) or \code{"correlation"}.}
\item{base_size}{Base font size passed to
\code{theme_sk_publication()}.}
\item{digits}{Significant digits printed in the cells (default 3).}
}
\description{
Plots the covariance matrix \code{V} of the estimated marginal
means stored in an \code{SK.generalized} object (or, with
\code{type = "correlation"}, the corresponding correlation matrix)
as a heatmap with the values printed in the cells. The diagonal of
\code{V} holds the variances (squared standard errors); large
off-diagonal entries mean the two levels' estimates move together
across sampling replicates, which is exactly the information the
covariance-aware split calibration uses and a marginal standard
error cannot show.
}
\details{
There is no H/E statistic in Scott-Knott partitioning, and none is
plotted here: the heatmap shows the matrix itself, which is the
object the H/E-style summaries of other methods are computed from.
}
\value{
A \code{ggplot} object (a list of them for \code{SK.by} /
\code{SK.list}). The matrix \code{V}, the correlation matrix and
the condition number are stored as the \code{V},
\code{correlation} and \code{condition} attributes.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple covariance heatmap
p <- SK_emm_cov_heatmap(sk)
p
attr(p, "condition")

## Example 2: realistic -- correlation matrix, which is the scale
## on which off-diagonal structure is easiest to read
p2 <- SK_emm_cov_heatmap(sk, type = "correlation")
p2

## Example 3: diagnostic -- one heatmap per stratum of an SK.by
## analysis (a list is returned). In this balanced case V is
## (numerically) diagonal within each stratum, as in Example 1;
## the list form -- one heatmap per stratum -- is the point here.
set.seed(11)
d3 <- expand.grid(trt = factor(LETTERS[1:4]), env = factor(c("E1", "E2")), rep = 1:8)
d3$y <- rpois(nrow(d3), c(3, 6, 9, 12)[d3$trt])
sk_by <- SK(glm(y ~ trt * env, poisson(), data = d3),
  which = "trt", by = "env", B = 99, seed = 1)
plist <- SK_emm_cov_heatmap(sk_by, type = "correlation")
length(plist)
plist[[1]]
}
