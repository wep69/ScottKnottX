% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_stability_plot}
\alias{SK_stability_plot}
\title{Stability Heatmap for a Partition-Stability Result}
\usage{
SK_stability_plot(stab, base_size = 11)
}
\arguments{
\item{stab}{An object of class \code{SK.partition.stability}
returned by \code{SK_partition_stability()}.}
\item{base_size}{Base font size passed to
\code{theme_sk_publication()}.}
}
\description{
Plots the pairwise stability matrix of
\code{SK_partition_stability()} as a heatmap: the colour of cell
(i, j) is the proportion of bootstrap replicates in which levels i
and j fell in the same Scott-Knott group. Cells outlined in black
are pairs that share a group in the observed partition; the diagonal
is 1 by definition (a level is always in its own group).
}
\value{
A \code{ggplot} object.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)
stab <- SK_partition_stability(sk, B = 19, seed = 6201, mc.B = 99)

## Example 1: simple stability heatmap
p <- SK_stability_plot(stab)
p

## Example 2: realistic -- same result, larger base font for a
## single-column figure, with the "between" split criterion
stab_b <- SK_partition_stability(sk, B = 19, seed = 6201, mc.B = 99,
  split.criterion = "between")
p2 <- SK_stability_plot(stab_b, base_size = 14)
p2

## Example 3: diagnostic -- the input must be a stability result,
## not an SK object; the error is shown instead of stopping the example
tryCatch(SK_stability_plot(sk),
  error = function(e) conditionMessage(e))
}
