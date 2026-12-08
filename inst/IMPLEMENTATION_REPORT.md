# ScottKnottX 0.2.0.9000 — implementation report

Date: 2026-08-16

## 1. Package identity and provenance

`ScottKnottX` is an independent GitHub-oriented derivative of the CRAN package
`ScottKnott` version 1.4-0. It is intentionally versioned as `0.2.0.9000`
rather than `1.5-x` so the repository cannot be mistaken for an upstream
continuation of `ScottKnott`.

The historical ANOVA/MSE code path remains available as `engine = "legacy"`
for compatible Gaussian workflows. The original authors are credited as
contributors to the derived code base in `DESCRIPTION`, and the original
package citation is included in `inst/CITATION` and `inst/PROVENANCE.md`.

## 2. Ten requested methodological improvements

| # | Improvement | Implementation status |
|---:|---|---|
| 1 | Explicit estimand: averaging, inference and display scales | Implemented. Results persist scales, weights, `at`, EMM arguments, reference-grid variables/levels/grid, transformation metadata, and `emmeans` version. |
| 2 | Explicit multiplicity family scope | Implemented as `family.scope = node/stratum/analysis/global` with `none`, `bonferroni`, or `sidak`. It is documented as conservative alpha allocation, not as a proven global maxT method. |
| 3 | Bootstrap null via explicit restrictions | Implemented for `lm`, `glm`, `glm.nb`, `lmerMod`, and `glmerMod` using linear equality constraints on node EMMs, projection of fixed effects to the null, simulation, refitting, reordering, and split reselection. |
| 4 | Small-sample mixed-model improvements | Implemented LMM `df.method` controls (`kenward-roger`, `satterthwaite`, `asymptotic`) plus cluster warnings and `SK_sensitivity()`; GLMM sensitivity compares MVN and constrained bootstrap. |
| 5 | GAMLSS functionals beyond raw parameters | Implemented `target = parameter/mean/median/quantile/variance/exceedance`, with family-specific distribution functions and deterministic quantile quadrature. Cross-parameter covariance is explicitly marked as block-diagonal approximation. |
| 6 | Deeper `glmmTMB` semantics | Implemented components `cond`, `zi`, `disp`, `response`, `cmean` with component descriptions stored in estimand metadata and propagated to tables/plots. |
| 7 | Pre-grouping diagnostics | Implemented `SK_preflight()` with convergence, boundary, separation indicators, Pearson dispersion, singularity, cluster counts, Hessian checks, GAMLSS convergence/residual checks, and optional DHARMa diagnostics. |
| 8 | Adaptive Monte Carlo | Implemented `mc.control = list(min.B, max.B, batch, target.mcse)`, with `B.used`, MCSE, decision-stability stopping, and fixed-`B` compatibility. |
| 9 | Global multiplicity across interaction lists | Implemented in `SK_interaction()`: `family.scope = "global"` computes one candidate-node budget across all requested simple-effect analyses and strata. |
| 10 | Publication group displays | Implemented `group.display = letters/bands/brackets/none`; `SK_plot()` returns editable `ggplot`, with raw-data compatibility guards and vector/high-resolution export. |

## 3. Generalized covariance-aware engine

For ordered model-based estimands `theta` and covariance matrix `V`, each
candidate contiguous split is represented by a contrast `c`. The inferential
statistic is

`W = (c' theta)^2 / (c' V c)`.

The `mvnorm` calibration generates centered multivariate-normal draws using the
full covariance matrix and repeats both ordering and best-split selection in
every draw. This directly addresses the data-dependent selection of the split
inside each node.

The `chisq` engine remains available only as a diagnostic approximation and
emits an explicit warning that it does not calibrate split selection.

## 4. Explicit estimands and reference grids

The generalized result now stores a structured `estimand` record. Important
fields include:

- `averaging.scale`;
- `inference.scale`;
- `display.scale`;
- `weights`;
- `at`;
- `reference.grid$grid.variables`;
- `reference.grid$grid`;
- `reference.grid$levels`;
- `reference.grid$transformation`;
- `reference.grid$emm.args`;
- `reference.grid$emmeans.version`;
- `component` / `component.metadata` for `glmmTMB`;
- `what`, `target`, probability/threshold, and covariance approximation for
  GAMLSS;
- multiplicity scope, family size, nominal alpha, and effective alpha.

`averaging.scale = "response"` requests response-scale re-gridding before EMM
averaging. A later request for model-scale inference or display is rejected
because it would no longer correspond to the constructed estimand.

## 5. Constraint-based parametric bootstrap

The restricted bootstrap does not collapse factor levels. It obtains the EMM
linear-function matrix for the current node, constructs equality restrictions,
and projects the fixed-effect estimate onto the null:

`beta0 = beta - V A' (A V A')^+ A beta`.

Data are simulated from the constrained fitted model; the original model
structure is refitted; EMMs are reconstructed; and the ordering/split search is
repeated. This implementation is enabled only when the EMM restrictions align
with a stable fixed-effect coefficient parameterization. `glmmTMB` and GAMLSS
bootstrap deliberately fail rather than performing an unsafe approximation.

## 6. Mixed-model finite-sample sensitivity

`lmerMod` generalized analyses expose:

- `df.method = "kenward-roger"`;
- `df.method = "satterthwaite"`;
- `df.method = "asymptotic"`;
- `df.method = "auto"`.

`SK_preflight()` records the number of random-effect grouping levels and warns
when any fall below `min.clusters`.

`SK_sensitivity()` operationalizes sensitivity analysis:

- for `lmerMod`, it compares requested finite-sample df/covariance methods;
- for `glmerMod`, it compares MVN calibration with constrained bootstrap;
- it reports exact partition agreement and pairwise co-membership agreement.

## 7. Distributional targets

### glmmTMB

Component metadata distinguishes conditional, zero-inflation, dispersion,
overall response mean, and conditional/truncated conditional mean targets.
Observed-response overlays are allowed only when the displayed estimand is
directly comparable with the response.

### GAMLSS

`target = "parameter"` retains parameter-specific EMM grouping. Derived
functionals evaluate median/quantile/exceedance through `gamlss.dist`
distribution functions and mean/variance through deterministic quantile
quadrature. A numerical delta method propagates parameter uncertainty.

Because the current adapter does not provide a stable joint cross-parameter EMM
covariance for all supported families, cross-parameter covariance is set to zero
and the result states `covariance.approximation = "block-diagonal across GAMLSS
parameters"`. This is an explicit research approximation and a release gate for
strong claims about derived GAMLSS targets.

## 8. Interaction decomposition and multiplicity

`SK_interaction()` supports:

```r
SK_interaction(model, ~ A * B * C, simple = "A")
SK_interaction(model, ~ A * B * C, simple = "each")
SK_interaction(model, ~ A * B | C,
               simple = list(A = "A", AB = c("A", "B")))
```

With `family.scope = "global"`, all requested analyses share the same
conservative candidate-node family budget. Letters remain mutually exclusive
Scott-Knott groups and are not pairwise compact-letter displays.

## 9. Graphics

`SK_plot()` returns a standard editable `ggplot` and supports:

- estimates and confidence intervals;
- compatible observed responses;
- interaction traces and facets;
- letters, bands, brackets, or no group annotation;
- estimand caption;
- vector PDF/SVG and 600-dpi raster export through `SK_save_plot()`.

Raw-response overlay is automatically disabled for incompatible targets such as
GAMLSS variance, GAMLSS scale/shape parameters, zero-inflation, dispersion, or
link-scale estimands.

## 10. Documentation and tests

Ten integrated vignettes document the generalized engine, estimands, interaction
unfolding, distributional models, GEE, beta regression, ordinal models, GAM-adjusted
factor effects, validation, and methodological positioning.
The bibliography is shared and distributed in BibTeX and RIS formats.

Automated tests now cover each of the ten improvements, including:

- exact target-estimate agreement with `emmeans` for the new Phase A adapters;
- direct covariance-matrix agreement with the corresponding `emmeans` grids;
- persisted reference-grid metadata;
- family size/effective-alpha calculations;
- constrained bootstrap;
- adaptive Monte Carlo metadata;
- preflight diagnostics;
- mixed-model sensitivity;
- `glmmTMB` component metadata;
- GAMLSS derived functionals;
- global interaction-list multiplicity;
- buildable ggplot objects for all four group displays.

## 11. Validation status

The source has been audited statically in this environment, but R is not
installed here. Therefore none of the following is claimed as completed:

1. R parser validation;
2. execution of `testthat`;
3. `devtools::build_vignettes()`;
4. `R CMD build`;
5. `R CMD check --as-cran`;
6. complete backward regression against an installed `ScottKnott` 1.4-0;
7. Monte Carlo confirmation of strong/weak familywise operating characteristics.

The package must remain a development release until the protocol in
`inst/VALIDATION_LOCAL.md` passes.
## 12. GitHub distribution engineering

The repository now includes an explicit `Collate` field for deterministic R
source loading, canonical descriptive R filenames, a GPL-2 license copy,
`inst/COPYRIGHTS.md`, `.Rbuildignore`, `.gitignore`, a multi-platform
`.github/workflows/R-CMD-check.yaml`, `GITHUB_PUBLISH.md`, and
`CONTRIBUTING.md`. Intermediate duplicate method definitions were removed; each
top-level R function now has one canonical implementation in the source tree.

The original ScottKnott example datasets and demos are not redistributed. The
upstream CRAN package remains their authoritative source, and the local
validation protocol uses a separate upstream installation for exact legacy
regression checks.


## Phase A-C expansion in 0.2.0.9000

Version 0.2.0.9000 adds model adapters without changing the covariance-aware
partition engine. The new adapters expose model-specific estimands and then
supply the resulting EMM vector and covariance matrix to the common engine.

### Phase A: model classes

- `SK.geeglm()`: GEE treatment EMMs with selectable covariance estimator
  (`robust`, `naive`, `vbeta`, `vbeta.naiv`, `vbeta.j1s`, `vbeta.fij`).
- `SK.betareg()`: mean, precision, variance, quantile and link targets.
- `SK.clm()` and `SK.clmm()`: latent, linear-predictor, cumulative,
  exceedance, category-probability, mean-class and, for compatible `clm`
  models, scale targets.
- `SK.gam()`: factor EMMs adjusted for smooth/nonlinear structure. Direct
  grouping of continuous smooth functions is intentionally rejected.
- `SK_interaction()` recognizes the same adapter-specific targets and preserves
  the `simple`/`by` semantics of the generalized interaction engine.
- `SK_sensitivity()` adds GEE covariance-estimator sensitivity.
- `SK_preflight()` adds class-specific checks for GEE, beta regression,
  ordinal models and GAMs.

### Phase B: vignettes

Four focused vignettes were added to the six existing generalized-method
vignettes:

1. `v05-gee-and-correlated-data`;
2. `v03-beta-regression`;
3. `v04-ordinal-models`;
4. `v06-gam-and-nonlinear-adjustment`.

The 10-vignette set uses one shared `references.bib`. The new documents explain
estimand semantics, covariance choices, interaction decomposition, plotting and
known limitations rather than presenting the adapters as validated merely
because the upstream model classes are established.

### Phase C: software and operating-characteristic validation

`tests/testthat/test-phaseC-model-extensions.R` separates adapter checks from
engine checks. Direct EMM comparisons verify the requested target for the new
classes, while a model-independent test verifies that identical target vectors
and covariance matrices yield identical generalized partitions.

`inst/simulation/phaseC_validation.R` provides a frozen-seed Monte Carlo driver
covering Gaussian and binomial GEE, standard and extended-support beta
regression, 3/5/7-category ordinal models, CLMMs with different cluster counts,
and factor EMMs adjusted by GAM smooths. True within-group parameters are equal
by construction so that exact partition recovery, false splits and FWER have an
unambiguous interpretation.

The simulation reports failure rates, false-split/FWER estimates, power, exact
partition and number-of-groups recovery, adjusted Rand index, over- and
under-segmentation, pairwise sensitivity/specificity, and Monte Carlo standard
errors. No numerical operating-characteristic results are bundled as facts
until this driver is executed in an R environment.

A separate GitHub Actions workflow, `.github/workflows/phase-C-validation.yaml`,
runs the Phase C battery on demand and uploads the raw and summary outputs.
