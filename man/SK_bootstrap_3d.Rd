% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_bootstrap_3d}
\alias{SK_bootstrap_3d}
\title{Interactive 3D View of the Bootstrap Distribution of the EMMs}
\usage{
SK_bootstrap_3d(x, B = 499, level = 0.95, seed = NULL,
  interactive = TRUE)
}
\arguments{
\item{x}{An \code{SK.generalized} object, or a table returned by
\code{SK_bootstrap_ci()} (in which case points are coloured by
level, since no groups are stored).}
\item{B, level, seed}{Passed to \code{SK_bootstrap_ci()} when \code{x}
is an \code{SK} object (default \code{B = 499}).}
\item{interactive}{Logical; with \code{TRUE} (default) an
interactive \code{plotly} widget is returned when \code{plotly}
is installed, and the static base-graphics fallback is drawn
(with a warning) when it is not. With \code{FALSE} the static
fallback is always drawn on the current graphics device.}
}
\description{
Plots every bootstrap draw of every level's estimated marginal
mean as a point in 3D: level on the x axis, bootstrap replicate on
the y axis, bootstrapped mean on the z axis, coloured by
Scott-Knott group. The question this answers, which marginal 2D
intervals cannot, is whether the bootstrap clouds of different
levels move together across replicates: the clouds are elongated
along the replicate axis when the levels' bootstrap means are
positively correlated (the covariance in \code{V} made visible),
so a split between two levels can be stable even when their
marginal intervals overlap. Rotating the cloud shows the joint
structure; a 2D interval plot shows only the marginals.
}
\value{
Invisibly, the bootstrap draws matrix (levels by
replicates); interactively, the \code{plotly} object is returned
visibly with the draws in its \code{draws} attribute and the
level labels in its \code{labels} attribute.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple static bootstrap cloud (small B, no plotly
## needed); the draws matrix is returned invisibly
dr <- SK_bootstrap_3d(sk, B = 49, seed = 6201, interactive = FALSE)
dim(dr)

## Example 2: realistic -- from a precomputed SK_bootstrap_ci()
## table (points coloured by level, since no groups are stored)
boot <- SK_bootstrap_ci(glm(y ~ trt, poisson(), data = d),
  which = "trt", B = 49, seed = 6201, bca = FALSE)
dr2 <- SK_bootstrap_3d(boot, interactive = FALSE)
dim(dr2)

## Example 3: interactive plotly cloud (default B = 499); shown,
## not run, during R CMD check (an interactive widget is not part
## of the routine check)
\dontrun{
p <- SK_bootstrap_3d(sk, B = 499, seed = 6201, interactive = TRUE)
dim(attr(p, "draws"))
}
}
