\name{SK_plot}
\alias{SK_plot}
\title{Editable Publication-Ready Scott-KnottX Graphics}
\description{
Creates editable \code{ggplot2} figures for Scott-KnottX results, including
observed data when compatible, uncertainty intervals, interaction traces, and
alternative mutually exclusive group displays.
}
\usage{
SK_plot(x, analysis = 1L, type = c("auto", "means", "interaction"),
  x.var = NULL, trace = NULL, facet = NULL,
  show.data = c("auto", "yes", "no"), raw.alpha = 0.22,
  raw.size = 1.15, letters = TRUE,
  group.display = c("letters", "bands", "brackets", "none"),
  group.legend = FALSE, interval = TRUE, connect = TRUE,
  dodge = 0.35, letter.offset = 0.04,
  xlab = NULL, ylab = NULL, title = NULL, subtitle = NULL,
  caption = NULL, base_size = 11, base_family = "",
  legend.position = "top")
}
\arguments{
  \item{x}{An \code{SK}, \code{SK.generalized}, \code{SK.by}, or \code{SK.list} object.}
  \item{analysis}{Analysis name/index for \code{SK.list}, or \code{"all"}.}
  \item{type}{Means or interaction display.}
  \item{x.var,trace,facet}{Variables used for the x axis, interaction traces, and facets.}
  \item{show.data}{Whether compatible observed responses are overlaid.}
  \item{raw.alpha,raw.size}{Appearance of observed responses.}
  \item{letters}{Backward-compatible logical controlling letter display.}
  \item{group.display}{Display groups as letters, a group strip/band, brackets, or no annotation.}
  \item{group.legend}{Show the fill legend used by bands.}
  \item{interval}{Show confidence intervals.}
  \item{connect}{Connect interaction means.}
  \item{dodge}{Horizontal dodge width.}
  \item{letter.offset}{Vertical spacing above intervals.}
  \item{xlab,ylab,title,subtitle,caption}{Figure labels.}
  \item{base_size,base_family,legend.position}{Theme controls.}
}
\details{
\code{group.display="brackets"} reorders a single unfaceted means panel by the
estimated response so each exclusive Scott-Knott group forms a contiguous
bracket. For faceted or interaction plots, bracket display falls back to
letters with a warning. \code{group.display="bands"} provides a lower-ink
alternative for many treatment levels.

Observed responses are suppressed automatically for incompatible estimands,
including variance, exceedance probability, dispersion, and zero-inflation
components. Generalized figures include an estimand caption by default.
}
\value{\code{SK_plot} returns a \code{ggplot}; \code{SK_save_plot} invisibly returns the filename.}
\examples{
set.seed(5)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d$y <- rpois(nrow(d), c(3, 3.2, 6, 9, 9.2)[d$trt])
m <- glm(y ~ trt, poisson(), data = d)
sk <- SK(m, which = "trt", B = 199, seed = 1)

## Example 1: editable letters
p1 <- SK_plot(sk, group.display = "letters")
p1 + ggplot2::labs(title = "Editable Scott-KnottX figure")

## Example 2: lower-ink group bands
SK_plot(sk, group.display = "bands", group.legend = TRUE)

## Example 3: exclusive-group brackets
SK_plot(sk, group.display = "brackets", show.data = "no")

\dontrun{
## Vector and high-resolution export
SK_save_plot(p1, "scottknottx.pdf")
SK_save_plot(p1, "scottknottx.svg")
SK_save_plot(p1, "scottknottx.tiff", dpi = 600, compression = "lzw")
}
}
