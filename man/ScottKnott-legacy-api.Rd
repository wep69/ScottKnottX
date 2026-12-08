\name{ScottKnott-legacy-api}
\alias{SK}
\alias{SK.default}
\alias{SK.formula}
\alias{SK.aovlist}
\alias{SK.nest.lm}
\alias{SK.nest.aovlist}
\alias{SK.nest.lmerMod}
\alias{print.xtable.SK}
\alias{plot.SK}
\alias{print.SK}
\alias{summary.SK}
\alias{boxplot.SK}
\alias{xtable.SK}
\alias{xtable}
\title{Historical Scott-Knott API}
\description{
The original ScottKnott 1.4-0 S3 interface for ANOVA-oriented analyses is
preserved. Linear-model and Gaussian mixed-model users may explicitly request
\code{engine="legacy"}; generalized model classes use covariance-aware methods.
}
\usage{
SK(x, ...)
}
\arguments{
  \item{x}{A supported model or formula object.}
  \item{...}{Arguments passed to the corresponding S3 method.}
}
\details{
The legacy methods, data structures, print, summary, base plotting, boxplot and
xtable mechanisms are retained for backward compatibility with version 1.4-0.
Generalized results use the new plotting method based on \code{ggplot2}; the
historical base plot remains available for historical \code{SK} results.
}
\value{An object inheriting from \code{SK}.}

\note{
\code{boxplot.SK()} reconstructs the data from the stored call, so
it only works on results whose call carries a recoverable model
frame: in this version it works on \code{SK.aovlist} results (see
Example 6) but fails on \code{SK} objects built from an \code{lm} or
a formula (see \code{FASE6D-erros-api.md} in the development log).
\code{plot.SK()} and \code{xtable.SK()} work on all legacy results.
}

\examples{
set.seed(501)
d <- expand.grid(trt = factor(LETTERS[1:4]), rep = 1:8)
d$y <- rnorm(nrow(d), c(10, 10.2, 13, 16)[d$trt], 1)

## Example 1: historical lm engine
m <- lm(y ~ trt, data = d)
z1 <- SK(m, which = "trt", engine = "legacy")
z1$out$Result

## Example 2: historical formula interface
z2 <- SK(y ~ trt, data = d, which = "trt", engine = "legacy")
summary(z2)

## Example 3: a legacy result can also be converted to an editable ggplot
p <- SK_plot(z1)
p

## Example 4: historical aovlist engine (split-plot style error
## term) and the base plot method
da <- expand.grid(trt = factor(LETTERS[1:4]), blk = factor(1:4), rep = 1:3)
da$y <- rnorm(nrow(da), c(10, 10, 13, 16)[da$trt] + as.numeric(da$blk) * 0.3, 1)
za <- SK(aov(y ~ trt + Error(blk), data = da), which = "trt", engine = "legacy")
za$out$Result
plot(za)

## Example 5: nested comparison -- levels of B within the first
## level of A (fl1 is the index of the level of the first factor in
## `which`, here A = "A"); SK.nest.lm is reached through SK()
dn <- expand.grid(A = factor(LETTERS[1:3]), B = factor(1:4), rep = 1:4)
dn$y <- rnorm(nrow(dn), c(10, 13, 16)[dn$A] + c(0, 2, 4, 6)[dn$B], 1)
zn <- SK(lm(y ~ A * B, data = dn), which = "A:B", fl1 = 1, engine = "legacy")
zn$out$Result

## Example 6: boxplot and xtable methods on the legacy result.
## boxplot.SK reads the original call, so it works on the aovlist
## result above; xtable.SK works on any legacy SK object.
boxplot(za)
xt <- xtable(z1)
xt
}
