% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_forest_plot}
\alias{SK_forest_plot}
\title{Forest Plot: mvnorm and Bootstrap Intervals Side by Side}
\usage{
SK_forest_plot(x, B = 999, level = 0.95, seed = NULL,
  ci.type = c("percentile", "normal", "bca"), bca = TRUE,
  base_size = 11)
}
\arguments{
\item{x}{An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
object, or a table returned by \code{SK_consolidated_table()}
(in which case no new bootstrap is run).}
\item{B, level, seed, ci.type, bca}{Passed to
\code{SK_consolidated_table()} when \code{x} is an \code{SK}
object.}
\item{base_size}{Base font size passed to
\code{theme_sk_publication()}.}
}
\description{
Draws, for every level, the estimate with the two interval systems
of \code{SK_consolidated_table()} dodged side by side: the
mvnorm/emmeans interval (solid, blue) and the parametric bootstrap
interval (vermillion). Points are filled with the colour of their
Scott-Knott group and the group letter is printed at the right of
the intervals, so agreement or disagreement between the two
calibrations can be read off level by level.
}
\value{
A \code{ggplot} object (a list of them for \code{SK.list}).
The consolidated table is stored in the \code{table} attribute.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple forest plot (small B, no BCa, for speed)
p <- SK_forest_plot(sk, B = 49, seed = 6201, bca = FALSE)
p

## Example 2: realistic -- reuse a precomputed consolidated table
## at the 90\% level (no new bootstrap is run)
ct90 <- SK_consolidated_table(sk, B = 99, level = 0.90,
  ci.type = "normal", seed = 6201, bca = FALSE)
p2 <- SK_forest_plot(ct90, base_size = 14)
p2

## Example 3: limit case -- counts that differ only modestly, so the
## partition keeps all four levels in a single group "a"; the plot
## still draws, with every level in group "a" (deterministic: no
## random numbers are used here)
d0 <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
d0$y <- rep(c(3, 4, 5, 5, 6, 4, 5, 6, 5, 4, 5, 6), 4)
sk0 <- SK(glm(y ~ trt, poisson(), data = d0), which = "trt", B = 99, seed = 1)
SK_table(sk0)
p0 <- SK_forest_plot(sk0, B = 49, seed = 6201, bca = FALSE)
p0
}
