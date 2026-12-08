% Hand-written for Phase 6D from the roxygen in R/report-bundle.R.
% Do not run roxygen2::roxygenise() on this package (see FASE5-relatorio.md, section 2).
\name{SK_report_bundle}
\alias{SK_report_bundle}
\title{Self-Contained HTML Report Bundle for a Scott-Knott Analysis}
\usage{
SK_report_bundle(x, boot = NULL, B = 499, level = 0.95, seed = NULL,
  ci.type = c("percentile", "normal", "bca"), bca = TRUE,
  file = NULL, dir = NULL, title = NULL, include.raw = FALSE,
  raw.data = NULL, overwrite = FALSE, width = 7, height = 5,
  dpi = 150)
}
\arguments{
\item{x}{An \code{SK.generalized}, \code{SK.by}, \code{SK.list} or
legacy \code{SK} object (as returned by \code{SK()} or
\code{SK_interaction()}).}
\item{boot}{Optional bootstrap information: \code{NULL} (default;
intervals are computed with \code{SK_consolidated_table()}), a
\code{SK.consolidated} table (used as is), or a \code{SK.bootstrap.ci}
object from \code{SK_bootstrap_ci()} (merged onto the mvnorm table;
only for a single \code{SK.generalized} analysis --- for \code{SK.by} /
\code{SK.list} it is ignored, with a note recorded in the report, and
the intervals are recomputed).}
\item{B}{Number of bootstrap replicates used when the intervals are
computed here (default 499). Ignored when \code{boot} is supplied.}
\item{level}{Confidence level for both interval systems (default
0.95).}
\item{seed}{Optional reproducibility seed, passed to the bootstrap
computation. The user's random-number state is restored
afterwards. Recorded in the report.}
\item{ci.type}{Which bootstrap interval to report: \code{"percentile"}
(default), \code{"normal"}, or \code{"bca"}.}
\item{bca}{Logical; compute the BCa interval when \code{ci.type = "bca"}
(default \code{TRUE}).}
\item{file}{Output HTML path. When \code{NULL} (default), the file is
written to \code{dir} (or \code{tempdir()}) as
\code{SK_report_bundle.html}.}
\item{dir}{Directory used only when \code{file} is \code{NULL}. Created when
missing.}
\item{title}{Report title. Default: "ScottKnottX report bundle".}
\item{include.raw}{Logical; embed the raw data in the report
(default \code{FALSE}). Requires \code{raw.data}.}
\item{raw.data}{A data frame with the raw data to embed; only used
when \code{include.raw = TRUE}. Ignored otherwise.}
\item{overwrite}{Logical; overwrite \code{file} when it already exists
(default \code{FALSE}).}
\item{width, height}{Figure size in inches passed to
\code{ggplot2::ggsave()} (default 7 x 5).}
\item{dpi}{Raster resolution of the embedded figures (default 150).}
}
\description{
Builds a single self-contained HTML file with the partition and
group letters, the consolidated table (estimate, standard error,
mvnorm interval and bootstrap interval when available), the
\code{SK_plot()} figure and, when available, the 6C forest plot
(\code{SK_forest_plot()}), the pre-flight/diagnostics, \code{sessionInfo()}
and reproducibility metadata (package version, seed, \code{B.used}).
Figures are embedded as base64 PNG data URIs and the stylesheet is
inline, so the file needs no companion file to be read.
}
\details{
The consolidated table is computed with \code{SK_consolidated_table()}
unless the caller supplies it (or a \code{SK_bootstrap_ci()} result) in
\code{boot}. For model classes \code{SK_bootstrap_ci()} does not support,
the bootstrap columns are \code{NA} and the reason is recorded in the
report (see the \code{boot.note} of the consolidated table) instead of
aborting the report. Legacy \code{SK} objects (no fitted model, no
covariance matrix stored) get a degraded report: partition, letters
and figure, but no standard errors or intervals, with the limitation
recorded. Every computational failure (bootstrap, figure, pre-flight,
diagnostics) is recorded in the "Computational failures" section of
the report instead of aborting it; only an invalid \code{x}, an invalid
output path, or a refused overwrite stops the function with an error.
The function does not perturb the caller's random-number state
(rendering the figures consumes RNG draws through ggplot2 jitter, so
\code{.Random.seed} is saved and restored on exit; the bootstrap itself
already restores it).

Raw data are never exported by default. They are embedded only when
the caller explicitly opts in with \code{include.raw = TRUE} *and*
supplies the data frame in \code{raw.data}; the report records that the
raw data were included, with their dimensions.
}
\value{
Invisibly, the output file path (character, class
\code{SK.report.bundle}). Attributes record \code{file}, the ScottKnottX
version, \code{seed}, \code{B.used} (per analysis), the number of analyses,
the \code{failures} recorded while building the report, and the
generation timestamp (UTC).
}
\examples{
## Example 1: simple lm analysis, bootstrap computed here
set.seed(11)
d <- data.frame(trt = factor(rep(LETTERS[1:4], each = 8)),
                y = rnorm(32, rep(c(5, 5, 8, 8), each = 8)))
sk <- SK(lm(y ~ trt, data = d), which = "trt", engine = "mvnorm",
         B = 99, seed = 1)
f1 <- SK_report_bundle(sk, B = 49, seed = 6201, file = tempfile(fileext = ".html"))
f1

## Example 2: realistic GLM Poisson analysis reusing SK_bootstrap_ci()
set.seed(5)
d2 <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d2$y <- rpois(nrow(d2), c(3, 3.2, 6, 9, 9.2)[d2$trt])
m2 <- glm(y ~ trt, poisson(), data = d2)
sk2 <- SK(m2, which = "trt", B = 199, seed = 1)
boot2 <- SK_bootstrap_ci(m2, which = "trt", B = 99, seed = 6201, bca = FALSE)
f2 <- SK_report_bundle(sk2, boot = boot2,
                       file = tempfile(fileext = ".html"))
f2

## Example 3: limit case -- legacy SK object (degraded report, no
## intervals) and overwrite protection (the second call errors)
sk3 <- SK(lm(y ~ trt, data = d), which = "trt")  # legacy engine
f3 <- SK_report_bundle(sk3, file = tempfile(fileext = ".html"))
f3
tryCatch(SK_report_bundle(sk3, file = f3),
         error = function(e) conditionMessage(e))
}
