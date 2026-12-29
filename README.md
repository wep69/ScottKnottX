# ScottKnottX

**ScottKnottX 0.4.0** is an independent, GitHub-oriented extension of the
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

Install `remotes` first if you do not have it yet:

```r
install.packages("remotes")
```

**Quick install** — fast, no vignettes rebuilt:

```r
remotes::install_github("wep69/ScottKnottX")
```

**Full install** — rebuilds all 15 vignettes (slower, and requires
[pandoc](https://pandoc.org/installing.html)):

```r
remotes::install_github("wep69/ScottKnottX", build_vignettes = TRUE)
```

**Install all dependencies** — including every package listed in
`Suggests` (used by the vignettes, the 3D views, the report bundle and
the validation tools), and update packages you already have installed:

```r
remotes::install_github(
  "wep69/ScottKnottX",
  dependencies = TRUE,
  build_vignettes = TRUE,
  upgrade = "always"
)
```

`upgrade = "always"` updates already-installed dependencies without
asking. If you prefer to be asked before anything is updated, use the
conservative alternative `upgrade = "ask"`. The quick and full installs
above leave already-installed packages untouched unless a newer version
is required by the package.

### Alternative: pak

```r
pak::pak("wep69/ScottKnottX")
```

`pak` installs fast prebuilt binaries where available. It has no
vignette switch: it installs the package without rebuilding the
vignettes. To get the vignettes, use the `remotes` full install above
with `build_vignettes = TRUE`.

### From CRAN (when available)

```r
install.packages("ScottKnottX")
```

### Local tarball

```r
# pak
pak::local_install("path/to/ScottKnottX_0.4.0.tar.gz")

# remotes
remotes::install_local("path/to/ScottKnottX_0.4.0.tar.gz")

# base R
install.packages("path/to/ScottKnottX_0.4.0.tar.gz", repos = NULL, type = "source")
```

## Infographics

The 24 infographics that accompany the vignettes are available as a
single PDF atlas and as editable SVG files:

* atlas — one PDF with all 24 infographics:
  [inst/infographics/atlas-infograficos.pdf](inst/infographics/atlas-infograficos.pdf)
* editable SVGs: [inst/infographics/svg/](inst/infographics/svg/)
* index and catalogue:
  [inst/infographics/indice.html](inst/infographics/indice.html) and
  [inst/infographics/catalogo-infograficos.csv](inst/infographics/catalogo-infograficos.csv)

Quantitative infographics use only frozen, sourced results from the
validation runs; the remaining ones are schematic diagrams, marked as
such in the atlas.

* dense English series (0.4.0.9001) — 20 panels covering all 29
  exported names, as PNGs and a single PDF atlas:
  [inst/infographics/image-en/](inst/infographics/image-en/) and
  [ScottKnottX-infographics-en-0.4.0.9001-atlas.pdf](inst/infographics/image-en/ScottKnottX-infographics-en-0.4.0.9001-atlas.pdf)
* cheatsheet (0.4.0.9001), same colour scheme:
  [inst/cheatsheets/ScottKnottX-cheatsheet-0.4.0.9001.pdf](inst/cheatsheets/ScottKnottX-cheatsheet-0.4.0.9001.pdf)

## What is new in 0.4.0

Version 0.4.0 adds eleven exported functions on top of 0.3.0,
with no signature or default change to existing functions:

* new consolidated outputs — `SK_consolidated_table()` (mvnorm
  and bootstrap intervals side by side), `SK_forest_plot()`,
  `SK_partition_stability()` with `SK_stability_plot()`,
  `SK_emm_cov_heatmap()`, `SK_split_tree()`,
  `SK_group_contrasts()` with `SK_contrast_plot()`;
* new 3D views — `SK_interaction_surface_3d()` and
  `SK_bootstrap_3d()`, interactive with `plotly` when installed,
  static base-graphics fallback otherwise;
* new `SK_report_bundle()` — a self-contained HTML report for
  one or more analyses (partition, consolidated table, figures,
  node tests, diagnostics, `sessionInfo()`); raw data only on
  explicit opt-in;
* five new vignettes (v10–v14), 24 SVG infographics with an atlas,
  eight thematic cheatsheets, a Reference Companion, and an
  Example Cookbook; see `NEWS.md` for the full list;
* two legacy defect repairs: `boxplot()` now works on `lm` and
  formula results, and `fl1`/`fl2` in `SK.nest.lm()` (and the
  `aovlist`/`lmerMod` siblings) now accept level names as well
  as indices;
* `plotly`, `htmlwidgets`, and `base64enc` declared in `Suggests`.

## What is new in 0.3.0

Version 0.3.0 consolidates the `0.2.0.9000` development line. It is
a minor release, not a patch release, because the API changed:

* new `SK_bootstrap_ci()` — parametric bootstrap intervals
  (percentile, normal, BCa) for estimated marginal means of `lm`,
  `glm`, `negbin`, `lmerMod`, and `glmerMod` fits;
* new `SK_plot_alt_text()` — the figure's alternative text,
  generated from the plotted means table; `SK_save_plot()` writes
  it to a `.alt.txt` sidecar by default;
* `group.display = "brackets"` now works for interaction and
  faceted plots (one bracket set per trace level / per panel);
  bands are drawn below the data and labelled with group letters;
  figures use the colourblind-safe Okabe-Ito palette by default;
* constrained bootstrap extended to `gam` fits and to `betareg`
  with `target = "link"`; it remains unavailable for `glmmTMB`,
  GAMLSS derived functionals, `geeglm`, and ordinal models;
* `SK.betareg()` now refuses `target = "quantile"` (`emmeans`
  returns no standard errors for betareg quantile EMMs);
* a degenerate-covariance guard: `SK()` stops instead of
  partitioning when the EMM covariance is zero or non-finite;
* known limits: GEE with few clusters is anti-conservative
  (FWER 0.24–0.33 with 12 clusters in the Phase C development
  run), so FWER control must not be claimed there; see `NEWS.md`
  for the full list.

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

The `0.3.0` release includes adapters that use the same estimand +
full-covariance partition engine as the earlier generalized methods:

```r
# GEE: marginal treatment groups using sandwich covariance
SK(gee_fit, which = "treatment", vcov.method = "robust")

# Beta regression: different scientific targets
SK(beta_fit, which = "treatment", target = "mean")
SK(beta_fit, which = "treatment", target = "precision")
SK(beta_fit, which = "treatment", target = "link")
# NOTE: target = "quantile" is refused for betareg since 0.3.0
# (emmeans returns no standard errors for betareg quantile EMMs).
# Quantile targets remain available for GAMLSS fits (see below).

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

# Bootstrap intervals for the EMMs (new in 0.3.0; lm/glm/negbin/
# lmerMod/glmerMod only)
ci <- SK_bootstrap_ci(m, which = "trt", B = 199, seed = 1)
print(ci)

# Alt text for a figure (new in 0.3.0; SK_save_plot() also writes
# it to a .alt.txt sidecar next to the figure)
p <- SK_plot(sk, group.display = "letters")
SK_plot_alt_text(p)
```

## Estimand matters

`averaging.scale = "model"` means predictions are averaged on the model/link
scale. `display.scale = "response"` only back-transforms the reported EMMs.
Setting `averaging.scale = "response"` requests response-scale re-gridding
*before* marginal averaging, which defines a different estimand for nonlinear
links. `ScottKnottX` stores these choices in every generalized result.

## Interaction decomposition and global family scope

```r
# Self-contained simulated data: treatment (3 levels) x dose (2 levels)
# in two environments, 12 replicates per cell. The response has a
# treatment effect, a dose effect and a treatment-by-dose interaction.
set.seed(2026)
d <- expand.grid(treatment = factor(c("A", "B", "C")),
                 dose = factor(c("low", "high")),
                 environment = factor(c("E1", "E2")),
                 rep = 1:12)
d$y <- 10 +
  c(A = 0, B = 2, C = 5)[d$treatment] +
  1.5 * (d$dose == "high") +
  2 * (d$treatment == "C" & d$dose == "high") +
  0.5 * (d$environment == "E2") +
  rnorm(nrow(d), sd = 1.5)
fitted_model <- lm(y ~ treatment * dose * environment, data = d)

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

# Group letters: SK_table() on an SK.list returns one table per
# analysis; here the treatment simple effect (analysis 1)
SK_table(z)[["treatment | environment:dose"]]

# Figure: treatment means with 95% intervals and group letters,
# faceted by environment and dose (analysis 1 is the default)
p <- SK_plot(z, group.display = "letters")
p
```

```text
# treatment | environment:dose (estimated marginal means, group)
# E1, high: C 19.06 a, B 13.26 b, A 11.28 b
# E1, low:  C 14.64 a, B 12.09 b, A 10.41 b
# E2, high: C 19.06 a, B 13.79 b, A 12.71 b
# E2, low:  C 15.06 a, B 12.78 b, A  9.43 c
```

The figure plots the 12 treatment means with their 95% intervals,
faceted by environment and dose, with the group letters above the
intervals. Treatment C is alone in group a in every stratum; A and B
share group b, except in E2 at low dose, where A alone is group c.
`SK_plot(z, analysis = 2L)` plots the dose simple effect and
`analysis = 3L` the treatment-by-dose cells.

For global scope, `ScottKnottX` computes a conservative candidate-node family
size across the analyses requested in the list and uses a common adjusted alpha.
This is intentionally described as conservative family-scope control rather
than as a proven step-down maxT procedure.

## GAMLSS derived targets

```r
# Requires gamlss and gamlss.dist
# Self-contained simulated data: positive continuous response (gamma,
# GA family) for 3 treatments, 25 replicates each. Group means are
# 50, 70 and 100, so the 0.90 quantile and the exceedance of 100
# differ across treatments.
set.seed(2026)
d <- expand.grid(treatment = factor(c("A", "B", "C")), rep = 1:25)
d$y <- rgamma(nrow(d), shape = 5, scale = c(10, 14, 20)[d$treatment])
gamlss_fit <- gamlss::gamlss(y ~ treatment, sigma.formula = ~ treatment,
                             family = gamlss.dist::GA, data = d, trace = FALSE)

sk_q <- SK(gamlss_fit, which = "treatment",
           target = "quantile", target.prob = 0.90)

sk_exc <- SK(gamlss_fit, which = "treatment",
             target = "exceedance", threshold = 100)

# Group letters for both targets
SK_table(sk_q)
SK_table(sk_exc)

# Figures: estimates with 95% intervals and group letters
p_q <- SK_plot(sk_q, group.display = "letters")
p_q
p_exc <- SK_plot(sk_exc, group.display = "letters")
p_exc
```

```text
# 0.90 quantile: C 197.23 a, B 108.83 b, A 76.71 c
# P(Y > 100):   C 0.526 a, B 0.144 b, A 0.018 c
```

Both figures plot the three treatment estimates with their 95%
intervals and the group letters above them; the three treatments fall
in three separate groups for both targets.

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
or public release. The code in this release was validated in the
Phase 6 consolidation run (2026-12-08, R 4.6.2): `R CMD build`
passed (tarball `ScottKnottX_0.4.0.tar.gz`; the SHA-256 is in
`release/ScottKnottX_0.4.0.tar.gz.sha256` and in
`working/FASE6-consolidacao.md`);
`R CMD check --as-cran` 0 ERROR, 0 WARNING, 2 NOTEs (slow example
`SK_stability_plot`, about 6.7 s; HTML manual validation skipped, no
`tidy`/`V8` in this environment); testthat `[ FAIL 0 | WARN 2 |
SKIP 0 | PASS 614 ]` (one expected warning, `SK_preflight()`
status `review` for `glmerMod`; one environmental `timedatectl`
warning); all 15 vignettes built and rebuilt in the check;
manual PDF OK. Re-run the protocol against the
`0.4.0` tarball before tagging the release, and record the results
in the template at the end of `inst/VALIDATION_LOCAL.md`. The
previous release (0.3.0) was validated in the Phase 5 final run:
`R CMD check --as-cran` 0 ERROR, 0 WARNING, 1 NOTE; testthat 405
passed, 0 failed, 1 expected warning; all 10 vignettes built and
rebuilt in the check.
