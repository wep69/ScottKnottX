% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_split_tree}
\alias{SK_split_tree}
\title{Split Tree with Node Statistics}
\usage{
SK_split_tree(x, base_size = 11)
}
\arguments{
\item{x}{An \code{SK.generalized} object (a list of trees for
\code{SK.by} / \code{SK.list}).}
\item{base_size}{Base font size passed to
\code{theme_sk_publication()}.}
}
\description{
Draws the recursive partition as a tree: circles are accepted
splits, squares are nodes that were tested but not split (terminal
groups), and dots are single levels. Every tested node is labelled
with its split statistic \code{W}, p-value, \code{B.used} and MCSE
from the \code{stat} table of the \code{SK} object, so the tree is
the graphical form of that table, not a new calculation.
}
\value{
A \code{ggplot} object (a list of them for \code{SK.by} /
\code{SK.list}). The reconstructed \code{nodes} and \code{edges}
data frames are stored as attributes.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple split tree
p <- SK_split_tree(sk)
p

## Example 2: realistic -- the tree is the graphical form of the
## node-test table; the two agree node by node
attr(p, "nodes")[, c("id", "kind", "label", "W", "p.value", "B.used", "MCSE")]
sk$stat

## Example 3: diagnostic -- a legacy SK object carries no node-test
## table, so the tree is refused with an informative error
## (shown instead of stopping the example)
sk_leg <- SK(lm(y ~ trt, data = d), which = "trt")
tryCatch(SK_split_tree(sk_leg),
  error = function(e) conditionMessage(e))
}
