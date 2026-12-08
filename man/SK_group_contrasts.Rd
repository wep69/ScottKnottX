% Hand-written for Phase 6D from the roxygen in R/generalized-core.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_group_contrasts}
\alias{SK_group_contrasts}
\title{Contrasts Between Scott-Knott Groups}
\usage{
SK_group_contrasts(x, level = 0.95)
}
\arguments{
\item{x}{An \code{SK.generalized}, \code{SK.by}, or \code{SK.list}
object.}
\item{level}{Confidence level for the intervals (default 0.95).}
}
\description{
For every pair of Scott-Knott groups, the difference between the
group means of the estimated marginal means (mean of the EMMs in one
group minus mean of the EMMs in the other), with its standard error
from the EMM covariance matrix \code{V} (\code{Var(c'theta) = c'Vc},
where \code{c} has \code{1/n1} on the members of the first group and
\code{-1/n2} on the members of the second), a normal-approximation
test statistic and p-value, and a confidence interval at
\code{level}. The contrasts are computed on the *analysis* scale
(the scale the partition was computed on, recorded in the
\code{scale} attribute); they are not back-transformed to the
display scale.
}
\details{
There is deliberately no \dQuote{H} or \dQuote{E} statistic here:
Scott-Knott partitioning has no H/E analogue in this package, and
none is invented. The group contrasts, the covariance heatmap
(\code{SK_emm_cov_heatmap()}) and the split tree
(\code{SK_split_tree()}) are the honest counterparts: they expose
the same information (which groups differ, by how much, with what
uncertainty, and which split produced them) without pretending a
statistic exists that does not.
}
\value{
A data frame of class \code{SK.group.contrasts} with one row
per unordered pair of groups and columns \code{group1},
\code{group2} (numeric group codes), \code{label1},
\code{label2} (group letters), \code{n1}, \code{n2} (group
sizes), \code{estimate}, \code{SE}, \code{statistic},
\code{p.value}, \code{lower}, \code{upper}. With a single group
the result has zero rows and the reason in the \code{note}
attribute. For \code{SK.by} the rows of all strata are stacked
with the stratum columns first; for \code{SK.list} a named list
of tables is returned. Attributes record \code{level},
\code{scale} and the method.
}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
sk <- SK(glm(y ~ trt, poisson(), data = d), which = "trt", B = 199, seed = 1)

## Example 1: simple contrast between the two groups (a - b)
ct <- SK_group_contrasts(sk)
ct

## Example 2: realistic -- the same contrast at the 90\% level, on
## the analysis (log) scale recorded in the attributes
ct90 <- SK_group_contrasts(sk, level = 0.90)
ct90
attr(ct90, "scale")

## Example 3: limit case -- a single Scott-Knott group gives zero
## rows, with the reason in the note attribute (not an error).
## The counts below differ only modestly, so the partition keeps
## all four levels in group "a" (deterministic: no random numbers
## are used here).
d0 <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:12)
d0$y <- rep(c(3, 4, 5, 5, 6, 4, 5, 6, 5, 4, 5, 6), 4)
sk0 <- SK(glm(y ~ trt, poisson(), data = d0), which = "trt", B = 99, seed = 1)
ct0 <- SK_group_contrasts(sk0)
ct0
attr(ct0, "note")
}
