\name{SK-generalized}
\alias{SK.negbin}
\alias{SK.glmerMod}
\alias{SK.glmmTMB}
\alias{SK.gamlss}
\alias{SK.lm}
\alias{SK.lmerMod}
\alias{print.SK.generalized}
\alias{summary.SK.generalized}
\alias{plot.SK.generalized}
\alias{boxplot.SK.generalized}
\alias{print.SK.by}
\alias{summary.SK.by}
\alias{plot.SK.by}
\title{Covariance-Aware Scott-KnottX Partitioning for Statistical Models}
\description{
Model-based Scott-Knott partitioning using estimated marginal means (EMMs),
their full covariance matrix, adaptive simulation calibration, explicit
estimands, conservative family-scope multiplicity controls, and optional
constraint-based parametric bootstrap.
}
\usage{
\method{SK}{negbin}(x, ...)

\method{SK}{glmerMod}(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
  sig.level = 0.05, round = 2, by = NULL,
  engine = c("mvnorm", "bootstrap", "chisq"), B = NULL,
  mc.control = list(), averaging.scale = c("model", "response"),
  inference.scale = c("model", "response"), analysis.scale = NULL,
  display.scale = c("response", "model", "link"),
  split.criterion = c("wald", "between"),
  criterion = c("significance", "both", "effect_size"),
  min.effect = 0, effect.scale = c("absolute", "relative"),
  alpha.method = c("inherit", "spend"),
  family.scope = c("node", "stratum", "analysis", "global"),
  multiplicity = c("none", "bonferroni", "sidak"),
  at = NULL, weights = "equal", emm.args = list(),
  preflight = c("warn", "stop", "none"), preflight.args = list(),
  seed = NULL, ...)

\method{SK}{glmmTMB}(x, which = NULL, sig.level = 0.05, round = 2, by = NULL,
  component = c("cond", "zi", "disp", "response", "cmean"),
  engine = c("mvnorm", "chisq"), B = NULL,
  mc.control = list(), averaging.scale = c("model", "response"),
  inference.scale = c("model", "response"), analysis.scale = NULL,
  display.scale = c("response", "model", "link"),
  split.criterion = c("wald", "between"),
  criterion = c("significance", "both", "effect_size"),
  min.effect = 0, effect.scale = c("absolute", "relative"),
  alpha.method = c("inherit", "spend"),
  family.scope = c("node", "stratum", "analysis", "global"),
  multiplicity = c("none", "bonferroni", "sidak"),
  at = NULL, weights = "equal", emm.args = list(),
  preflight = c("warn", "stop", "none"), preflight.args = list(),
  seed = NULL, ...)

\method{SK}{gamlss}(x, which = NULL, sig.level = 0.05, round = 2, by = NULL,
  what = c("mu", "sigma", "nu", "tau"),
  target = c("parameter", "mean", "median", "quantile", "variance", "exceedance"),
  target.prob = 0.5, threshold = NULL, functional.quadrature = 2048L,
  engine = c("mvnorm", "chisq"), B = NULL, mc.control = list(),
  averaging.scale = c("model", "response"),
  inference.scale = c("model", "response"), analysis.scale = NULL,
  display.scale = c("response", "model", "link"),
  split.criterion = c("wald", "between"),
  criterion = c("significance", "both", "effect_size"),
  min.effect = 0, effect.scale = c("absolute", "relative"),
  alpha.method = c("inherit", "spend"),
  family.scope = c("node", "stratum", "analysis", "global"),
  multiplicity = c("none", "bonferroni", "sidak"),
  at = NULL, weights = "equal", emm.args = list(),
  preflight = c("warn", "stop", "none"), preflight.args = list(),
  seed = NULL, ...)

\method{SK}{lm}(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
  sig.level = 0.05, round = 2, by = NULL,
  engine = c("legacy", "mvnorm", "bootstrap", "chisq"), B = NULL,
  mc.control = list(), averaging.scale = c("model", "response"),
  inference.scale = c("model", "response"), analysis.scale = NULL,
  display.scale = c("response", "model", "link"),
  split.criterion = c("wald", "between"),
  criterion = c("significance", "both", "effect_size"),
  min.effect = 0, effect.scale = c("absolute", "relative"),
  alpha.method = c("inherit", "spend"),
  family.scope = c("node", "stratum", "analysis", "global"),
  multiplicity = c("none", "bonferroni", "sidak"),
  at = NULL, weights = "equal", emm.args = list(),
  preflight = c("warn", "stop", "none"), preflight.args = list(),
  seed = NULL, ...)

\method{SK}{lmerMod}(x, which = NULL, fl1 = NULL, fl2 = NULL, error = NULL,
  sig.level = 0.05, round = 2, by = NULL,
  engine = c("legacy", "mvnorm", "bootstrap", "chisq"), B = NULL,
  mc.control = list(), averaging.scale = c("model", "response"),
  inference.scale = c("model", "response"), analysis.scale = NULL,
  display.scale = c("response", "model", "link"),
  df.method = c("auto", "kenward-roger", "satterthwaite", "asymptotic"),
  split.criterion = c("wald", "between"),
  criterion = c("significance", "both", "effect_size"),
  min.effect = 0, effect.scale = c("absolute", "relative"),
  alpha.method = c("inherit", "spend"),
  family.scope = c("node", "stratum", "analysis", "global"),
  multiplicity = c("none", "bonferroni", "sidak"),
  at = NULL, weights = "equal", emm.args = list(),
  preflight = c("warn", "stop", "none"), preflight.args = list(),
  seed = NULL, ...)
}
\arguments{
  \item{x}{A supported fitted model.}
  \item{which}{Factor or interaction to partition, for example \code{"trt"} or \code{"trt:dose"}.}
  \item{fl1,fl2,error}{Legacy ANOVA arguments; generalized models use \code{by}.}
  \item{sig.level}{Nominal significance level.}
  \item{round}{Displayed decimal places in the compatibility table.}
  \item{by}{Conditioning factors, analogous to \code{emmeans(..., by=)}.}
  \item{engine}{\code{"mvnorm"} uses adaptive multivariate-normal calibration; \code{"bootstrap"} uses linear-constraint parametric bootstrap for supported model classes; \code{"chisq"} is an uncalibrated diagnostic approximation.}
  \item{B}{Optional fixed Monte Carlo size. When supplied it overrides adaptive minimum/maximum sizes.}
  \item{mc.control}{List with \code{min.B}, \code{max.B}, \code{batch}, and \code{target.mcse}.}
  \item{averaging.scale}{Scale on which predictions are averaged when constructing the marginal estimand. \code{"response"} requests response-scale re-gridding before averaging.}
  \item{inference.scale}{Scale used by the recursive split statistic.}
  \item{analysis.scale}{Deprecated compatibility alias for \code{inference.scale}; \code{"link"} maps to \code{"model"}.}
  \item{display.scale}{Scale used for tables and figures. \code{"link"} is retained as an alias of \code{"model"}.}
  \item{split.criterion}{Criterion used to choose the best contiguous split.}
  \item{criterion}{Require significance, a practical effect, or both.}
  \item{min.effect}{Minimum practical effect.}
  \item{effect.scale}{Absolute or relative practical-effect scale.}
  \item{alpha.method}{Whether descendants inherit the node alpha or recursively spend half.}
  \item{family.scope}{Multiplicity family: one node, all possible nodes within a stratum, an analysis, or a global interaction list.}
  \item{multiplicity}{No family adjustment, Bonferroni, or Sidak allocation.}
  \item{at,weights,emm.args}{Reference-grid and marginal-averaging controls passed to \code{emmeans}.}
  \item{preflight}{How to react to \code{SK_preflight()} findings.}
  \item{preflight.args}{Additional arguments for \code{SK_preflight()}.}
  \item{seed}{Optional reproducibility seed.}
  \item{component}{For \code{glmmTMB}, component \code{cond}, \code{zi}, \code{disp}, \code{response}, or \code{cmean}.}
  \item{what}{For GAMLSS parameter grouping, one of \code{mu}, \code{sigma}, \code{nu}, or \code{tau}.}
  \item{target}{GAMLSS parameter or derived distribution target.}
  \item{target.prob}{Probability for \code{target="quantile"}.}
  \item{threshold}{Threshold for \code{target="exceedance"}.}
  \item{functional.quadrature}{Number of deterministic quantile points used to approximate GAMLSS means and variances.}
  \item{df.method}{Degrees-of-freedom method for \code{lmerMod}: \code{"auto"}, \code{"kenward-roger"}, \code{"satterthwaite"}, or \code{"asymptotic"}.}
  \item{...}{Additional method-specific arguments.}
}
\details{
For ordered estimates \eqn{\hat\theta} and covariance matrix \eqn{V}, each
candidate split is represented by a contrast \eqn{c}. The default split
statistic is
\deqn{W = (c'\hat\theta)^2 / (c'Vc).}
With \code{engine="mvnorm"}, ScottKnottX repeats both ordering and split
selection in centered multivariate-normal draws. Adaptive simulation stops only
after the requested Monte Carlo precision and decision-stability criteria are
met, or after \code{max.B}.

The constraint-based bootstrap imposes equality of the node EMMs through
linear restrictions on fixed-effect coefficients, projects the fitted
coefficient vector onto that null space, simulates from the restricted fitted
model, refits the original model, and repeats the full split search. It is
currently enabled only when those EMM restrictions map exactly to fixed effects
and a restricted simulation is available: \code{lm}/\code{glm}/\code{negbin},
\code{lmerMod}/\code{glmerMod}, \code{gam} (full coefficient vector, smoothing
parameters re-estimated per refit), and \code{betareg} with
\code{target="link"} (mean coefficients only, precision held at fitted values).
It is intentionally disabled for \code{glmmTMB} (no stable linfct-to-coefficient
map across components, and \code{simulate()} ignores restricted values), GAMLSS
functionals (block-diagonal covariance approximation; no constrained simulation),
ordinal \code{clm}/\code{clmm} (the \code{ordinal} package provides no
\code{simulate()} method), and GEE (no validated null-centred cluster bootstrap).

Bootstrap auditability: every tested node records its Monte Carlo
calibration in \code{result$stat} (\code{Engine}, \code{B.used},
\code{MCSE}, \code{MC.stopped.early}), and \code{SK_diagnostics()} exposes
the same columns per node (per stratum for \code{SK.by} results). The
adaptive simulation (\code{mc.control}: \code{min.B}, \code{max.B},
\code{batch}, \code{target.mcse}) stops early only once the Monte Carlo
standard error is below \code{target.mcse} and the accept/reject decision
is stable; with a fixed \code{B} it always uses exactly \code{B} draws per
node. Two calls with the same \code{seed} return identical partitions,
p-values, and \code{B.used}; the seed is restored afterwards, so the
caller's random-number state is unchanged. Bootstrap requires
\code{averaging.scale = "model"} and \code{inference.scale = "model"} and
is supported only for \code{lm}/\code{glm}/\code{negbin}/\code{lmerMod}/
\code{glmerMod} fits; other requests fail before partitioning with the
reason and the engine to use instead (\code{"mvnorm"}). With
\code{criterion = "effect_size"} no Monte Carlo calibration is performed,
so \code{B.used} is 0 and \code{P.value} is \code{NA} by design; likewise
\code{engine = "chisq"} performs no simulation.

Degenerate covariance: if the EMM covariance matrix is non-finite or
(numerically) zero after all recovery attempts, \code{SK()} stops with an
error instead of partitioning with undefined split statistics. A zero
covariance usually means the selected covariance estimator was never
computed by the fit; for example, a \code{geeglm} fit queried with
\code{vcov.method = "vbeta.j1s"}/\code{"vbeta.fij"} returns an identically
zero matrix unless the model was fitted with \code{std.err = "j1s"} (for
\code{"vbeta.j1s"}) or \code{std.err = "fij"} (for \code{"vbeta.fij"}).
(\code{std.err = "jack"} does \emph{not} populate those slots.)
Use a computed estimator (such as \code{vcov.method = "robust"}) instead.

Multiplicity scopes use a conservative candidate-node budget. Within a stratum
of \eqn{n} ordered estimates, the budget counts all contiguous subsets that
could become recursive nodes, \eqn{n(n-1)/2}. Analysis and global scopes sum
these budgets across strata or requested interaction analyses. These controls
should be described as conservative alpha allocation, not as a proven step-down
maxT procedure.

For nonlinear links, \code{averaging.scale="model", display.scale="response"}
is not the same estimand as \code{averaging.scale="response"}; ScottKnottX
stores these choices in \code{result$estimand}.

GAMLSS derived targets are functionals of natural-scale parameter EMMs. Their
covariance currently combines parameter-specific covariance blocks and records
this block-diagonal cross-parameter approximation in the result metadata.
}
\value{
An object of class \code{SK.generalized}, or \code{SK.by} for conditioned
analyses. Results retain the model, EMM grid, covariance matrix, partition
statistics, Monte Carlo precision, pre-flight diagnostics, and estimand
metadata.
}
\examples{
set.seed(101)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:16)
d$y <- rpois(nrow(d), c(4, 4.2, 7, 7.4, 12)[d$trt])
m <- glm(y ~ trt, poisson(), data = d)

sk <- SK(m, which = "trt",
  averaging.scale = "model", inference.scale = "model",
  display.scale = "response",
  family.scope = "analysis", multiplicity = "sidak",
  mc.control = list(min.B = 199, max.B = 999, target.mcse = 0.02),
  seed = 1)
SK_table(sk)
SK_diagnostics(sk)

## Overdispersed counts: a negative-binomial fit (MASS::glm.nb)
## is partitioned by SK.negbin on the same engine
set.seed(101)
dnb <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
dnb$y <- rnbinom(nrow(dnb), size = 4, mu = c(3, 3.2, 6, 9, 9.2)[dnb$trt])
sk_nb <- SK(MASS::glm.nb(y ~ trt, data = dnb), which = "trt",
  engine = "mvnorm", B = 99, seed = 1)
SK_table(sk_nb)

## Mixed models, fast check-tier settings (asymptotic degrees of
## freedom for lmerMod, mvnorm for glmerMod, small B). The
## preflight "review" warning is expected for these toy fits (the
## random-effect variance is estimated at the boundary); the
## Kenward-Roger and bootstrap variants are in \dontrun below.
library(lme4)
d$block <- factor(rep(1:16, each = 5))
lmm <- lmer(log1p(y) ~ trt + (1 | block), data = d)
SK(lmm, which = "trt", engine = "mvnorm", df.method = "asymptotic",
  B = 99, seed = 1)
glmm <- glmer(y ~ trt + (1 | block), poisson(), data = d)
SK(glmm, which = "trt", engine = "mvnorm", B = 99, seed = 1)

\dontrun{
# Constrained parametric bootstrap: it refits the model once per draw, so
# it takes about 8 seconds here and is shown rather than run during
# R CMD check. It is exercised by the package test suite
# (test-constrained-bootstrap-preflight.R).
sk_boot <- SK(m, which = "trt", engine = "bootstrap",
  B = 99, preflight = "warn", seed = 2)

library(lme4)
d$block <- factor(rep(1:16, each = 5))
lmm <- lmer(log1p(y) ~ trt + (1 | block), data = d)
SK(lmm, which = "trt", engine = "mvnorm", df.method = "kenward-roger")

glmm <- glmer(y ~ trt + (1 | block), poisson(), data = d)
SK(glmm, which = "trt", engine = "bootstrap", B = 499)

library(glmmTMB)
tm <- glmmTMB(y ~ trt + (1 | block), family = nbinom2, data = d)
SK(tm, which = "trt", component = "response")

library(gamlss)
gs <- gamlss(y + 0.1 ~ trt, sigma.formula = ~ trt, family = GA, data = d)
SK(gs, which = "trt", what = "sigma", target = "parameter")
SK(gs, which = "trt", target = "quantile", target.prob = 0.90)
}
}
