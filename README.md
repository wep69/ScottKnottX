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

## Five executed examples

All data below are simulated with declared truth and fixed seeds; every
table and figure was produced by running the code shown
(`tools/readme-examples.R`). Q1 here means the classification of the
target journal, not a data quartile: estimates are reported with 95%
intervals, group letters, and an interpretation of the numbers. Letters
summarise the partition; the intervals govern the inference.

### Example 1 — Complete sequence: pre-flight, partition, table, figure, bootstrap

```r
library(ScottKnottX)

## Poisson counts, 5 treatments x 15 replicates.
## Planted rates: A 4, B 4.2, C 7, D 7.3, E 12.
set.seed(1)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:15)
d$y <- rpois(nrow(d), c(4, 4.2, 7, 7.3, 12)[d$trt])
m <- glm(y ~ trt, poisson(), data = d)

SK_preflight(m)   # Status: OK
sk <- SK(m, which = "trt", engine = "mvnorm",
         averaging.scale = "model", inference.scale = "model",
         display.scale = "response", family.scope = "analysis",
         multiplicity = "sidak", seed = 100)
SK_table(sk)
SK_diagnostics(sk)
SK_plot(sk, group.display = "letters")
SK_bootstrap_ci(m, which = "trt", B = 199, seed = 1)
```

**Table 1.** Estimated rates (response scale), 95% intervals and
Scott-Knott groups. Inference is on the log scale; display is
back-transformed.

| Treatment | Rate | 95% CI | Group |
|---|---|---|---|
| E | 11.47 | [9.87; 13.31] | a |
| D | 7.27 | [6.02; 8.77] | b |
| C | 7.20 | [5.96; 8.69] | b |
| B | 4.40 | [3.46; 5.60] | c |
| A | 4.13 | [3.22; 5.30] | c |

![Example 1: rates with 95% intervals and group letters](man/figures/README-ex1.png)

*Interpretation.* The partition recovers the planted structure exactly:
E alone in group a, C and D together in b, A and B together in c. The
bootstrap intervals (B = 199) agree with the asymptotic ones — for E,
[9.93; 13.07] percentile against [9.87; 13.31] asymptotic — so the
letters are not an artefact of the normal approximation on the log
scale. Note what the letters do not say: C and D sharing b is absence of
a detectable split at this replication, not proof of equal rates.

`averaging.scale = "model"` means predictions are averaged on the
model/link scale; `display.scale = "response"` only back-transforms the
reported EMMs. Setting `averaging.scale = "response"` requests
response-scale re-gridding *before* marginal averaging, which defines a
different estimand for nonlinear links. ScottKnottX stores these choices
in every generalized result.

### Example 2 — Interaction decomposition with global family scope

```r
## Treatment (3) x dose (2) in two environments, 12 replicates per cell.
## Planted: C +5, B +2 over A; high dose +1.5; C-by-high interaction +2.
set.seed(2026)
d <- expand.grid(treatment = factor(c("A", "B", "C")),
                 dose = factor(c("low", "high")),
                 environment = factor(c("E1", "E2")), rep = 1:12)
d$y <- 10 + c(A = 0, B = 2, C = 5)[d$treatment] +
  1.5 * (d$dose == "high") +
  2 * (d$treatment == "C" & d$dose == "high") +
  0.5 * (d$environment == "E2") + rnorm(nrow(d), sd = 1.5)
fitted_model <- lm(y ~ treatment * dose * environment, data = d)

z <- SK_interaction(
  fitted_model, ~ treatment * dose | environment,
  simple = list(treatment = "treatment", dose = "dose",
                cells = c("treatment", "dose")),
  family.scope = "global", multiplicity = "sidak",
  engine = "mvnorm", seed = 2026)
SK_table(z)[["treatment | environment:dose"]]
SK_plot(z, group.display = "letters")
```

**Table 2.** Treatment simple effects within environment and dose
(estimated marginal means, 95% CI, group).

| Stratum | C | B | A |
|---|---|---|---|
| E1, high | 19.06 [18.19; 19.90] a | 13.26 [12.39; 14.10] b | 11.28 [10.41; 12.20] b |
| E1, low | 14.64 [13.76; 15.50] a | 12.09 [11.22; 13.00] b | 10.41 [9.54; 11.30] b |
| E2, high | 19.06 [18.19; 19.90] a | 13.79 [12.92; 14.70] b | 12.71 [11.84; 13.60] b |
| E2, low | 15.06 [14.19; 15.90] a | 12.78 [11.91; 13.60] b | 9.43 [8.56; 10.30] c |

![Example 2: treatment means by environment and dose](man/figures/README-ex2.png)

*Interpretation.* C is alone in group a in every stratum — the planted
+5 main effect plus the +2 interaction at high dose keep it separated
even under the conservative global family scope. A and B share group b
except in E2 at low dose, where A alone drops to c: that is the one
stratum where the A–B gap (3.35) is large relative to its interval
width. `SK_plot(z, analysis = 2L)` plots the dose simple effect and
`analysis = 3L` the treatment-by-dose cells. For global scope,
ScottKnottX computes a conservative candidate-node family size across
the requested analyses and uses a common adjusted alpha; this is
described as conservative family-scope control, not as a proven
step-down maxT procedure.

### Example 3 — GAMLSS derived targets: quantile and exceedance

```r
## Requires gamlss and gamlss.dist (Suggests).
## Gamma response, 3 treatments x 25 replicates; planted means 50, 70, 100.
set.seed(2026)
d <- expand.grid(treatment = factor(c("A", "B", "C")), rep = 1:25)
d$y <- rgamma(nrow(d), shape = 5, scale = c(10, 14, 20)[d$treatment])
gamlss_fit <- gamlss::gamlss(y ~ treatment, sigma.formula = ~ treatment,
                             family = gamlss.dist::GA, data = d, trace = FALSE)

sk_q   <- SK(gamlss_fit, which = "treatment",
             target = "quantile", target.prob = 0.90)
sk_exc <- SK(gamlss_fit, which = "treatment",
             target = "exceedance", threshold = 100)
SK_table(sk_q); SK_table(sk_exc)
SK_plot(sk_q, group.display = "letters")
```

**Table 3.** Derived targets by treatment (estimate [95% CI], group).

| Treatment | 0.90 quantile | P(Y > 100) |
|---|---|---|
| C | 197.23 [150.23; 244.22] a | 0.526 [0.371; 0.681] a |
| B | 108.83 [86.91; 130.75] b | 0.144 [0.033; 0.255] b |
| A | 76.71 [62.80; 90.63] c | 0.018 [-0.013; 0.049] c |

![Example 3: 0.90 quantile by treatment](man/figures/README-ex3.png)

*Interpretation.* The three treatments fall in three separate groups
for both targets, but the targets answer different questions: the
quantile separates the upper tail (C's 90th percentile is 2.6 times
A's), while the exceedance separates the probability of crossing a
fixed threshold — only C crosses 100 more often than not. The negative
lower limit for A's exceedance is the normal approximation showing; it
is reported as computed, not silently truncated. Derived GAMLSS targets
are functionals of natural-scale parameter EMMs whose covariance
combines parameter-specific blocks; the approximation is recorded in
`result$estimand` and should be treated as a documented research
approximation, not a hidden assumption.

### Example 4 — Mixed-model sensitivity to the df method

```r
## Gaussian mixed model: 8 blocks x 3 treatments x 4 replicates.
## Planted: C +3 over A; B +0.3 (near-null); block SD 1, residual SD 1.
set.seed(3)
dd <- expand.grid(block = factor(1:8), treatment = factor(c("A", "B", "C")),
                  rep = 1:4)
dd$y <- 10 + c(A = 0, B = 0.3, C = 3)[dd$treatment] +
  rnorm(8, 0, 1)[dd$block] + rnorm(nrow(dd), 0, 1)
lmm <- lme4::lmer(y ~ treatment + (1 | block), data = dd)

sens <- SK_sensitivity(lmm, which = "treatment", seed = 2026)
print(sens)
SK_plot(sens$analyses[["kenward-roger"]], group.display = "letters")
```

**Table 4.** Treatment EMMs under three df methods (estimate [95% CI],
group). Pairwise co-membership agreement is 1.00 and the exact
partition agrees across all three methods.

| Treatment | Kenward–Roger | Satterthwaite | Asymptotic |
|---|---|---|---|
| C | 12.98 [12.31; 13.64] a | 12.98 [12.31; 13.64] a | 12.98 [12.39; 13.56] a |
| A | 10.11 [9.45; 10.78] b | 10.11 [9.45; 10.78] b | 10.11 [9.53; 10.70] b |
| B | 10.06 [9.39; 10.72] b | 10.06 [9.39; 10.72] b | 10.06 [9.47; 10.64] b |

![Example 4: mixed-model EMMs, Kenward-Roger](man/figures/README-ex4.png)

*Interpretation.* No tested node changed its accept/reject decision
across methods: C separates (planted +3), A and B stay together
(planted +0.3, estimated -0.06). The asymptotic intervals are narrower,
as expected, but here the narrowing does not flip any letter — that
agreement, not any single method, is the sensitivity result to report.
With few blocks this need not hold; `SK_sensitivity()` exists precisely
to show when it does not.

### Example 5 — Letters for external estimands with `SK_estimands()`

When another package (or a bootstrap) delivers estimand estimates with
their covariance matrix — for example germination fractions on the
logit scale from a time-to-event model — `SK_estimands()` partitions
them directly, using the full covariance, without refitting a model.

```r
## Estimands on the logit scale with bootstrap covariance (declared).
theta <- c(control = 0.90, scarified = 1.70, GA = 1.40)
vcov_theta <- matrix(c(.040, .010, .010,
                       .010, .030, .008,
                       .010, .008, .035), 3,
                     dimnames = list(names(theta), names(theta)))
est <- SK_estimands(theta, vcov_theta, labels = names(theta),
                    scale = "logit", seed = 1)
print(est)
```

**Table 5.** Estimands, Wald 95% intervals from `diag(vcov)`, and
Scott-Knott letters from the full covariance.

| Cell | theta (logit) | 95% CI | Group |
|---|---|---|---|
| scarified | 1.70 | [1.36; 2.04] | a |
| GA | 1.40 | [1.03; 1.77] | a |
| control | 0.90 | [0.51; 1.29] | b |

![Example 5: estimands with letters](man/figures/README-ex5.png)

*Interpretation.* Scarified and GA share group a and control is b: the
partition uses the off-diagonal covariance (shared blocks make the
estimates positively correlated), so it is not equivalent to comparing
the marginal intervals by eye — GA's and control's intervals overlap,
yet the covariance-aware split still separates control. Two cautions
travel with the letters: calibration assumes approximate multivariate
normality on the declared scale and can be optimistic with few
experimental units, and multiplicity across estimands (one call per
estimand) is the caller's responsibility. `direction = "increasing"`
gives letter a to the smallest value, for time estimands where faster
is better.

### Other model adapters

The same estimand + full-covariance engine backs adapters for GEE
(`vcov.method = "robust"`), beta regression (`target = "mean"`,
`"precision"` or `"link"`; `"quantile"` is refused for betareg since
0.3.0 because emmeans returns no standard errors for its quantile
EMMs), ordinal models (`target = "mean_class"`, `"probability"`,
`"exceedance_probability"`), and GAM factor effects adjusted for smooth
terms. `SK.gam()` partitions factor EMMs only; it does not interpret a
smooth function as a treatment level. For GEE, `SK_sensitivity()` can
compare sandwich, model-based, and jackknife covariance estimators.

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
