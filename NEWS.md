# ScottKnottX 0.2.0.9000 (development)

## Phase A: additional model adapters

* Added `SK.geeglm()` with selectable GEE covariance estimators supported by
  `emmeans`, including sandwich and model-based alternatives.
* Added `SK.betareg()` for response means, precision, variance, quantiles, and
  link-scale targets.
* Added `SK.clm()` and `SK.clmm()` for latent effects, category probabilities,
  cumulative/exceedance probabilities, mean class, and threshold-specific
  analyses.
* Added `SK.gam()` for factor EMM partitions adjusted for smooth terms. Direct
  clustering of smooth functions is deliberately rejected and remains outside
  the current scope.
* Extended `SK_preflight()` to GEE, beta regression, ordinal models, and GAMs.
* Extended `SK_sensitivity()` to compare GEE covariance estimators.
* Integrated the new classes with `SK_interaction()`, including ordinal
  pseudo-factors and GEE covariance settings.

## Phase B: new vignettes

* Added `gee-and-correlated-data`, `beta-regression`, `ordinal-models`, and
  `gam-and-nonlinear-adjustment`, bringing the integrated vignette set to ten.
* Added and verified primary methodological references for GEE, beta regression,
  ordinal regression, and GAMs.

## Phase C: validation infrastructure

* Added class-specific unit tests for all four new extension families.
* Added a common-engine invariance test separating adapter validation from
  partition-engine validation.
* Added `inst/simulation/phaseC_validation.R` with null and alternative scenarios
  for GEE, beta, ordinal, and GAM models, including FWER/false-split rate, power,
  exact partition recovery, K recovery, adjusted Rand index, and over/under-
  segmentation.
* Added a reproducible Phase C simulation protocol with configurable replication
  count, Monte Carlo size, cores, output directory, and saved session metadata.

# ScottKnottX 0.1.0.9000 (development)

## Package identity

* Renamed the independent development line to `ScottKnottX` to distinguish it
  from the CRAN package `ScottKnott` 1.4-0.
* Reset the independent development version to `0.1.0.9000`.
* Added explicit derivation, attribution, citation, migration, and GPL provenance
  documentation. The project is not presented as an upstream `ScottKnott` 1.5
  release.

## Generalized inference

* Added explicit `SK.glm()` dispatch so `glm` objects cannot fall through to the
  historical `lm` MSE-based method.
* Added covariance-aware partitioning from EMM estimates and their full
  variance-covariance matrix for `lm`, `glm`, `glm.nb`, `lmerMod`, `glmerMod`,
  `glmmTMB`, and `gamlss` models.
* Preserved the historical implementation as `engine = "legacy"` for compatible
  Gaussian workflows.
* Added adaptive MVN calibration that repeats ordering and best-split selection
  in every null draw and records `B.used` and Monte Carlo SE.
* Replaced level-collapsing bootstrap nulls with linear EMM constraints for
  supported `lm`, `glm`, `glm.nb`, `lmerMod`, and `glmerMod` models.
* Added practical-effect gates with `criterion`, `min.effect`, and
  `effect.scale`.

## Explicit estimands

* Added separate `averaging.scale`, `inference.scale`, and `display.scale`
  controls.
* `averaging.scale = "response"` requests response-scale re-gridding before
  EMM averaging.
* Results now persist weights, `at`, EMM arguments, grid variables/levels,
  compact reference-grid content, transformation metadata, and the runtime
  `emmeans` version.

## Multiplicity

* Added `family.scope = "node"`, `"stratum"`, `"analysis"`, or `"global"`.
* Added transparent `none`, Bonferroni, and Sidak family alpha allocation.
* `SK_interaction(..., family.scope = "global")` now computes one candidate-node
  budget across all requested simple-effect analyses and strata.
* Documentation explicitly distinguishes this conservative allocation from a
  dependence-aware step-down maxT procedure.

## Mixed models and diagnostics

* Added Gaussian LMM `df.method` choices for Kenward-Roger, Satterthwaite, and
  asymptotic EMM inference.
* Added `SK_preflight()` for convergence, boundary fits, GLM instability,
  Pearson overdispersion, mixed-model singularity/few clusters, `glmmTMB`
  Hessian/convergence, GAMLSS convergence/residual checks, and optional DHARMa
  diagnostics.
* Added `SK_sensitivity()` to compare LMM finite-sample methods or GLMM MVN
  versus constrained bootstrap partitions.

## Distributional models

* Added explicit `glmmTMB` component metadata for `cond`, `zi`, `disp`,
  `response`, and `cmean`.
* Added GAMLSS parameter grouping for `mu`, `sigma`, `nu`, and `tau` plus
  experimental `mean`, `median`, `quantile`, `variance`, and `exceedance`
  functionals.
* GAMLSS derived-target results explicitly record the current block-diagonal
  cross-parameter covariance approximation.

## Interactions and graphics

* Added `SK_interaction()` with `emmeans`-inspired simple-effect semantics,
  including `simple = "each"`, named lists, and explicit conditioning with `|`.
* Added editable publication-ready `ggplot2` figures with estimates, confidence
  intervals, compatible observed data, interaction traces, and facets.
* Added `group.display = "letters"`, `"bands"`, `"brackets"`, or `"none"`.
* PDF/SVG output remains vector; raster export defaults to 600 dpi.
* Raw-response overlays are automatically suppressed for incompatible
  distributional, dispersion, zero-inflation, or link-scale targets.

## Documentation and validation

* Rewrote six integrated vignettes to document the implemented extensions,
  estimand semantics, multiplicity, distributional targets, validation, and
  provenance.
* Expanded the verified BibTeX/RIS bibliography with Kenward-Roger,
  Satterthwaite, bootstrap, and resampling-based multiple-testing references.
* Added automated tests covering each of the ten major extensions.
* Added a detailed local validation protocol and migration guide.
* Added a GitHub Actions R-CMD-check matrix for R-release on Linux, Windows, macOS and R-devel on Linux.
