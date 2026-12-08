% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_contrast_plot}
\alias{SK_contrast_plot}
\title{Plot of Contrasts Between Scott-Knott Groups}
\usage{
SK_contrast_plot(x, level = 0.95, base_size = 11)
}
\arguments{
\item{x}{An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
object, or a table returned by \code{SK_group_contrasts()}.}
\item{level}{Confidence level, passed to
\code{SK_group_contrasts()} when \code{x} is an \code{SK} object
(default 0.95).}
\item{base_size}{Base font size passed to
\code{theme_sk_publication()}.}
}
\description{
Forest plot of the group contrasts from
\code{SK_group_contrasts()}: one row per pair of groups, with the
confidence interval and a dashed line at zero (no difference).
Points are coloured by whether the normal-approximation p-value is
below 0.05. With a single group there is nothing to contrast, and
the plot says so instead of drawing an empty panel.
}
\value{
A \code{ggplot} object (a list of them for \code{SK.list}).
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple contrast plot
p <- SK_contrast_plot(sk)
p

## Example 2: realistic -- reuse a precomputed contrasts table at
## the 90\% level (no recomputation)
ct90 <- SK_group_contrasts(sk, level = 0.90)
p2 <- SK_contrast_plot(ct90, base_size = 14)
p2

## Example 3: limit case -- a single Scott-Knott group: the plot
## states that there are no between-group contrasts instead of
## drawing an empty panel. The counts below differ only modestly,
## so the partition keeps all four levels in group "a"
## (deterministic: no random numbers are used here).
d0 <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
d0$y <- rep(c(3, 4, 5, 5, 6, 4, 5, 6, 5, 4, 5, 6), 4)
sk0 <- SK(glm(y ~ trt, poisson(), data = d0), which = "trt", B = 99, seed = 1)
p0 <- SK_contrast_plot(sk0)
p0
}
