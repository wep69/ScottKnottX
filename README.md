# ScottKnottX

**ScottKnottX 0.2.0** is an independent, GitHub-oriented extension of the
Scott-Knott grouping workflow to model-based estimated marginal means and
other distributional targets. It was derived from the public **ScottKnott
1.4-0** CRAN code base and preserves the historical ANOVA/MSE engine through
`engine = "legacy"`.

`ScottKnottX` is not an official release by the maintainers of the CRAN package
`ScottKnott`. The separate name and `0.x` development version are intentional:
they distinguish this research extension from the upstream package and avoid
implying that version 1.5 would be an upstream continuation.

## Installation

### From GitHub (recommended)

**Quick install** — fast, no vignettes reconstructed:

```r
# pak (recommended: fast binary installs)
pak::pak("wep69/ScottKnottX")

# remotes
remotes::install_github("wep69/ScottKnottX")
```

**Full install** — rebuilds all 10 vignettes (slower, requires pandoc):

```r
# pak
pak::pak("wep69/ScottKnottX", dependencies = TRUE)
# Then rebuild vignettes manually:
vignettes <- list.files(system.file("vignettes", package = "ScottKnottX"),
                        pattern = "\\.Rmd$", full.names = TRUE)
for (v in vignettes) rmarkdown::render(v, output_dir = tempdir())

# remotes
remotes::install_github("wep69/ScottKnottX", build_vignettes = TRUE)
```

### From CRAN (when available)

```r
install.packages("ScottKnottX")
```

### Local tarball

```r
# pak
pak::local_install("path/to/ScottKnottX_0.2.0.tar.gz")

# remotes
remotes::install_local("path/to/ScottKnottX_0.2.0.tar.gz")

# base R
install.packages("path/to/ScottKnottX_0.2.0.tar.gz", repos = NULL, type = "source")
```

## What is new

The generalized layer adds:

* safe S3 dispatch for `glm`, `glm.nb`, `glmerMod`, `glmmTMB`, `gamlss`,
  `geeglm`, `betareg`, `clm`, `clmm`, and `gam`;
* covariance-aware partitions from EMM estimates and their full covariance matrix;
* explicit **averaging**, **inference**, and **display** scales;
* persisted estimand metadata (`weights`, `at`, conditioning variables,
  component/parameter/target, multiplicity scope, effective alpha);
* adaptive Monte Carlo calibration with reported `B.used` and Monte Carlo SE;
* constraint-based parametric bootstrap for `lm`, `glm`, `glm.nb`, `lmerMod`,
  and `glmerMod` when EMM constraints map exactly to fixed effects;
* conservative multiplicity scopes `node`, `stratum`, `analysis`, and `global`
  with `none`, `bonferroni`, or `sidak` allocation;
* `SK_preflight()` diagnostics before grouping;
* Kenward-Roger, Satterthwaite, and asymptotic EMM options for Gaussian LMMs;
* `glmmTMB` component-aware analyses (`cond`, `zi`, `disp`, `response`, `cmean`);
* GAMLSS parameter grouping plus experimental derived targets `mean`, `median`,
  `quantile`, `variance`, and `exceedance`;
* `emmeans`-inspired interaction decomposition with `simple = "each"` and lists;
* editable publication figures with group **letters**, **bands**, **brackets**, or
  no group annotation; vector PDF/SVG and 600-dpi raster export.

## Phase A model extensions

The `0.2.0.9000` development line adds adapters that use the same estimand +
full-covariance partition engine as the earlier generalized methods:

```r
# GEE: marginal treatment groups using sandwich covariance
SK(gee_fit, which = "treatment", vcov.method = "robust")

# Beta regression: different scientific targets
SK(beta_fit, which = "treatment", target = "mean")
SK(beta_fit, which = "treatment", target = "precision")
SK(beta_fit, which = "treatment", target = "quantile", target.prob = 0.90)

# Ordinal models
SK(clm_fit, which = "treatment", target = "mean_class")
SK(clm_fit, which = "treatment", target = "probability", category = 5)
SK(clmm_fit, which = "treatment", target = "exceedance_probability", cut = 3)

# GAM: factor effects adjusted for nonlinear smooth terms
SK(gam_fit, which = "treatment")
```

`SK.gam()` deliberately partitions factor EMMs only. It does not interpret a
smooth function as a treatment level or claim that entire fitted curves form
Scott-Knott groups.

For GEE, `SK_sensitivity()` can compare sandwich, model-based, and jackknife
covariance estimators. The Phase C simulation script in
`inst/simulation/phaseC_validation.R` evaluates the new adapters under null and
alternative data-generating mechanisms.

## Core example

```r
library(ScottKnottX)

set.seed(1)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:15)
d$y <- rpois(nrow(d), c(4, 4.2, 7, 7.3, 12)[d$trt])
m <- glm(y ~ trt, poisson(), data = d)

pf <- SK_preflight(m)
sk <- SK(
  m,
  which = "trt",
  engine = "mvnorm",
  averaging.scale = "model",
  inference.scale = "model",
  display.scale = "response",
  family.scope = "analysis",
  multiplicity = "sidak",
  mc.control = list(min.B = 999, max.B = 19999, target.mcse = 0.002),
  seed = 100
)

SK_table(sk)
SK_diagnostics(sk)
SK_plot(sk, group.display = "letters")
SK_plot(sk, group.display = "bands")
SK_plot(sk, group.display = "brackets")
```

## Estimand matters

`averaging.scale = "model"` means predictions are averaged on the model/link
scale. `display.scale = "response"` only back-transforms the reported EMMs.
Setting `averaging.scale = "response"` requests response-scale re-gridding
*before* marginal averaging, which defines a different estimand for nonlinear
links. `ScottKnottX` stores these choices in every generalized result.

## Interaction decomposition and global family scope

```r
z <- SK_interaction(
  fitted_model,
  ~ treatment * dose | environment,
  simple = list(treatment = "treatment",
                dose = "dose",
                cells = c("treatment", "dose")),
  family.scope = "global",
  multiplicity = "sidak",
  engine = "mvnorm",
  seed = 2026
)
```

For global scope, `ScottKnottX` computes a conservative candidate-node family
size across the analyses requested in the list and uses a common adjusted alpha.
This is intentionally described as conservative family-scope control rather
than as a proven step-down maxT procedure.

## GAMLSS derived targets

```r
# Requires gamlss and gamlss.dist
sk_q <- SK(gamlss_fit, which = "treatment",
           target = "quantile", target.prob = 0.90)

sk_exc <- SK(gamlss_fit, which = "treatment",
             target = "exceedance", threshold = 100)
```

Derived GAMLSS targets are computed as functionals of natural-scale parameter
EMMs. Their covariance currently combines parameter-specific EMM covariance
blocks and records this approximation in `result$estimand`. It should therefore
be treated as an explicitly documented research approximation rather than a
hidden assumption.


## Mixed-model sensitivity

For Gaussian mixed models, `SK_sensitivity()` compares Kenward-Roger,
Satterthwaite, and asymptotic EMM inference. For `glmerMod`, it can compare
MVN calibration with constrained parametric bootstrap when the latter is
available. Agreement is reported in terms of pairwise co-membership and exact
partition recovery.

```r
sens <- SK_sensitivity(lmm, which = "treatment", seed = 2026)
print(sens)
```

## Upstream provenance

The code base used for the legacy compatibility layer is **ScottKnott 1.4-0**,
published on CRAN on 2026-05-24 (CRAN package DOI
`10.32614/CRAN.package.ScottKnott`). Its authors are J. C. Faria, E. G.
Jelihovschi, and I. B. Allaman. The upstream package remains the authoritative
source for its original datasets, demos, and ANOVA-focused documentation.

## Citation and provenance

When using the legacy code or methodology, cite the original `ScottKnott`
package article by Jelihovschi, Faria, and Allaman (2014), in addition to
`ScottKnottX`. See `citation("ScottKnottX")` and `inst/PROVENANCE.md`.


## Continuous integration on GitHub

The repository includes `.github/workflows/R-CMD-check.yaml`, using the current
`r-lib/actions` v2 interface to check R-release on Linux, Windows, and macOS,
and R-devel on Linux. This complements, rather than replaces, the full local
validation protocol in `inst/VALIDATION_LOCAL.md`.

## Validation

Run the complete local protocol in `inst/VALIDATION_LOCAL.md` before scientific
or public release. This source bundle was statically audited in an environment
without R; dynamic `R CMD check`, vignettes, optional-model tests, and Monte
Carlo validation must be executed on a local R installation.
