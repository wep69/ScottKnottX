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
}
