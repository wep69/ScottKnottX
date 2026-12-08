% Hand-written for Phase 6D from the roxygen in R/plot-engine.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_interaction_surface_3d}
\alias{SK_interaction_surface_3d}
\title{3D Interaction Surface: Treatment x Dose x Response}
\usage{
SK_interaction_surface_3d(model, trt, dose, n.grid = 25,
  type = c("response", "link"), interactive = TRUE, seed = 1)
}
\arguments{
\item{model}{A fitted \code{lm} or \code{glm} with a
\code{trt:dose} interaction term.}
\item{trt}{Name of the treatment factor in the model frame.}
\item{dose}{Name of the numeric dose variable in the model frame.}
\item{n.grid}{Number of dose grid points per ribbon (default 25).}
\item{type}{Scale of the fitted values: \code{"response"} (default)
or \code{"link"}.}
\item{interactive}{Logical; with \code{TRUE} (default) an
interactive \code{plotly} widget is returned when \code{plotly}
is installed, and the static base-graphics fallback is drawn
(with a warning) when it is not. With \code{FALSE} the static
fallback is always drawn on the current graphics device.}
\item{seed}{Seed for the small jitter applied to the observed
points across the ribbon width (default 1).}
}
\description{
Draws the fitted response surface of a treatment-by-dose
interaction as one ribbon per treatment level over the dose range,
with the observed responses as points. The question this answers,
which a 2D trace plot cannot, is how the dose-response surfaces of
the treatments compare jointly over the whole dose range: whether
they stay parallel (no interaction), diverge, or cross, and where
the crossings happen. In 2D the traces overlap and crossings are
hard to place; in 3D the ribbons and the raw data cloud are visible
together and can be rotated.
}
\details{
The ribbons are the fitted values of \code{model} on a dose grid
(one ribbon per treatment level, not an interpolated surface
between treatments, which would be meaningless for a factor). The
plot is therefore a model display, not data: it shows what the
fitted interaction implies, and the observed points show how far
the data sit from it.
}
\value{
Invisibly, a data frame with the fitted grid (\code{trt},
\code{dose}, \code{fitted}); interactively, the \code{plotly}
object is returned visibly with the same grid in its \code{grid}
attribute. The static fallback draws on the current device and
returns the grid invisibly.
}
\examples{
## The package ships no data set with a numeric dose, so the
## examples below use simulated data (fixed seed), following the
## Poisson GLM pattern of the package vignettes.
set.seed(6201)
d3 <- expand.grid(trt = factor(LETTERS[1:3]), dose = c(0, 25, 50, 75, 100), rep = 1:4)
lam <- exp(0.8 + c(0, 0.4, 0.8)[d3$trt] + c(0, 0.02, 0.005)[d3$trt] * d3$dose)
d3$y <- rpois(nrow(d3), lam)
m3 <- glm(y ~ trt * dose, poisson(), data = d3)

## Example 1: simple static surface (no plotly needed); the fitted
## grid is returned invisibly
g <- SK_interaction_surface_3d(m3, "trt", "dose", interactive = FALSE)
head(g)

## Example 2: realistic -- interactive plotly surface on the link
## scale, with a finer grid; shown, not run, during R CMD check
## (an interactive widget is not part of the routine check)
\dontrun{
p <- SK_interaction_surface_3d(m3, "trt", "dose", n.grid = 50,
  type = "link", interactive = TRUE)
attr(p, "grid")
}

## Example 3: diagnostic -- an unknown dose variable is refused
## with an informative error (shown instead of stopping the example)
tryCatch(SK_interaction_surface_3d(m3, "trt", "unknown",
    interactive = FALSE),
  error = function(e) conditionMessage(e))
}
