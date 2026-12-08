\name{SK_plot}
\alias{SK_plot}
\title{Editable Publication-Ready Scott-KnottX Graphics}
\description{
Creates editable \code{ggplot2} figures for Scott-KnottX results, including
observed data when compatible, uncertainty intervals, interaction traces, and
alternative mutually exclusive group displays. Trace colours and group-band
fills use the colourblind-safe Okabe-Ito palette (\code{#0072B2},
\code{#E69F00}, \code{#009E73}, \code{#D55E00}, \code{#CC79A7},
\code{#56B4E9}, \code{#F0E442}, \code{#000000}, in that order); more than
eight trace levels or groups fall back to evenly spaced hues with a warning.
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
  \item{show.data}{Whether compatible observed responses are overlaid:
    \code{"auto"} overlays them when at most 500 observations are available,
    \code{"yes"} always tries, \code{"no"} never does. Observed responses are
    shown only when the plotted estimand is on the response scale and is
    itself an observed response: they are suppressed for link-scale displays,
    for distributional targets (variance, exceedance and exceedance
    probability, precision, probability and cumulative probability, latent
    scale, linear predictor, expected class), for non-response model
    components (e.g. zero-inflation or dispersion), and for legacy \code{SK}
    objects, which do not store the fitted model. With
    \code{show.data = "yes"} the warning names the exact reason. Binomial
    \code{cbind(success, failure)} responses are overlaid as per-row success
    proportions.}
  \item{raw.alpha,raw.size}{Appearance of observed responses.}
  \item{letters}{Backward-compatible logical controlling letter display.}
  \item{group.display}{Display groups as letters, a group strip/band,
    brackets, or no annotation. \code{"brackets"} draws one bracket per
    contiguous run of a group: a single unfaceted means panel is reordered
    by the estimate, an interaction plot gets one bracket set per trace
    level (at the dodged positions), and a faceted plot gets one bracket
    set per panel, each at that panel's own height. A single-cell group
    gets a minimum-width bracket instead of a bare tick.
    \code{"bands"} draws a strip below the data coloured by group; with
    \code{group.legend = TRUE} the legend labels the strips with the
    group letters.}
  \item{group.legend}{Show the fill legend used by bands.}
  \item{interval}{Show confidence intervals.}
  \item{connect}{Connect interaction means.}
  \item{dodge}{Horizontal dodge width.}
  \item{letter.offset}{Vertical spacing above intervals.}
  \item{xlab,ylab,title,subtitle,caption}{Figure labels. The default y label
    names the plotted scale: on the link scale it reads
    \code{"Estimated ... (link scale)"}.}
  \item{base_size,base_family,legend.position}{Theme controls.}
}
\details{
\code{group.display="brackets"} reorders a single unfaceted means panel by the
estimated response so each exclusive Scott-Knott group forms a contiguous
bracket; for interaction and faceted plots the brackets are computed per
trace level and per panel instead. \code{group.display="bands"} provides a lower-ink
alternative for many treatment levels; the strip sits below the intervals and
the observed responses.

Observed responses are suppressed automatically for incompatible estimands,
including variance, exceedance probability, dispersion, and zero-inflation
components. Generalized figures include an estimand caption by default.
Long or numerous x-axis labels are angled at 45 degrees.
}
\value{\code{SK_plot} returns a \code{ggplot} (or a list of them for
\code{analysis = "all"}); \code{SK_save_plot} invisibly returns the filename.
The plot carries alt text generated from the plotted means table (levels,
estimates, 95\% intervals and Scott-Knott group letters, per trace level and
facet panel), stored in the ggplot labels (\code{labs(alt = ...)}) and as the
\code{sk_alt_text} attribute; retrieve it with \code{SK_plot_alt_text()}.
The same numbers are available as a data frame from \code{SK_table(x)} (for
\code{SK.list}, one table per analysis), which is the reproducible text
version of the figure. Legacy \code{SK} tables give means and letters but no
intervals.}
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
