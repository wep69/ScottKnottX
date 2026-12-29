# ScottKnottX 0.4.0.9001 (development)

* Added `SK_estimands(theta, vcov, labels, scale, sig.level, engine,
  seed, direction, B)`: a public estimands-plus-covariance entry point
  wrapping the internal generalized partition engine, for estimands that
  do not come from a fitted model object (for example bootstrap
  estimands from another package, as requested by germinaFlow's
  `GF_compare()` grouping letters). `theta` must already be on the
  inference scale named by `scale`; the covariance matrix is symmetrised
  and, when not positive semidefinite beyond numerical tolerance,
  negative eigenvalues are clipped with a warning and recorded.
  `direction = "increasing"` gives letter "a" to the smallest estimand
  (for example median germination time). No existing function changed.

# ScottKnottX 0.4.0

Release 2026-12-08. This release consolidates Phase 6: eleven new
exported functions, five new vignettes, 24 infographics, eight
thematic cheatsheets, a Reference Companion, an Example Cookbook,
and a validation executor. The version number is `0.4.0`, not
`0.3.1`, because the public API grew (see below); no existing
exported function changed its signature or default behaviour,
except for the two legacy defect repairs listed under "Defect
repairs", which only widen what already worked or replace a
cryptic error with a clear one.

## New API

* Added `SK_consolidated_table()`: one table per analysis with
  estimate, SE, mvnorm interval, bootstrap interval from
  `SK_bootstrap_ci()`, group letter, and `B.used` side by side.
  Classes without bootstrap support return the bootstrap columns
  as `NA` with a warning and a `boot.note` instead of an error.
* Added `SK_partition_stability()`: the proportion of parametric
  bootstrap replicates of the EMMs in which each pair of levels
  falls in the same group, with internal recalibration (`mc.B`),
  `exact.match`, and the full matrix as an attribute.
* Added `SK_stability_plot()`, `SK_emm_cov_heatmap()`,
  `SK_split_tree()` (reconstructed from `x$stat`: split statistic,
  p-value, `B.used`, and MCSE per node), `SK_group_contrasts()`
  (between-group differences with `c'Vc` standard errors), and
  `SK_contrast_plot()`.
* Added `SK_forest_plot()`: a forest plot of the consolidated
  table (estimates with mvnorm and bootstrap intervals).
* Added `SK_interaction_surface_3d()` and `SK_bootstrap_3d()`:
  interactive `plotly` widgets when `plotly` is installed, with a
  static base-graphics fallback (`persp()`) otherwise. `plotly`
  and `htmlwidgets` are now declared in `Suggests`.
* Added `SK_report_bundle()`: a self-contained HTML report for
  one or more analyses (partition and group letters, consolidated
  table, figures, node-test table, diagnostics and pre-flight,
  computational failures, raw data only on explicit opt-in, and
  `sessionInfo()` for reproducibility). It never exports raw data
  by default, refuses to overwrite an existing file unless
  `overwrite = TRUE`, and restores the user's `.Random.seed`.
  The report embeds PNGs with a dependency-free base64 encoder
  (verified identical to `base64enc::base64encode`); `base64enc`
  is now declared in `Suggests` because the tests compare
  against it.

## Documentation

* Added five integrative vignettes (`v10-foundations-to-advanced`,
  `v11-bootstrap-uncertainty`, `v12-agricultural-case-study`,
  `v13-validation-simulation`,
  `v14-state-of-the-art-software-comparison`), bringing the set to
  15; the ten earlier vignettes gained interpretation, common
  mistakes, and reporting-checklist sections.
* Added 24 SVG infographics with an A4 atlas (24 pages),
  navigable index, and catalogue in `inst/infographics/`.
  Only four are quantitative, and every number in them comes from
  results already recorded in Phases 3 and C (bootstrap coverage
  0.931–0.935; GEE FWER 0.24–0.33 with 12 clusters).
* Added eight thematic cheatsheets (10 pages) in
  `working/cheatsheets/` and a 9-page Reference Companion
  (`inst/reference-companion/`). All 31 bibliography entries were
  verified against Crossref/CRAN; one entry was corrected
  (`HojsgardHalekohYan2005`: year 2005 to 2006, author order
  Halekoh, Højsgaard, Yan).
* Added an Example Cookbook (`working/cookbook/`, 29 topics)
  generated from the manual pages. Example coverage is now
  43 of 46 public-API entries with three contrasting examples
  each (simple, realistic/advanced, limit/diagnostic); the
  remaining gaps are `SK.glmmTMB`/`SK.gamlss` (simple example
  only in `\dontrun`) and `SK.nest.aovlist`/`SK.nest.lmerMod`
  (no dedicated example).
* Added the validation executor `inst/validation/run_validation.R`
  (profiles `static`, `smoke`, `full`), 20 release criteria, and a
  Windows 11 validation guide. Note: the executor's
  `static-version` check still expects `0.3.0` (hard-coded in
  `run_validation.R`); it reports FAIL for `0.4.0` until that
  one line is updated — see "Validation" below.

## Defect repairs

* Fixed `boxplot.SK()` on legacy `lm` and formula objects
  (E-01): it used to fail with `subscript out of bounds` /
  `object of type 'closure' is not subsettable`, because the
  stored call only holds the symbols `x`/`which`/`formula`/
  `data` and the data could not be recovered from it. Legacy
  `lm` results now store the model frame and the grouping and
  response names in the object, so `boxplot()` works on them —
  including with data that only exists locally. Nested
  (`fl1`/`fl2`) results, `lmerMod` legacy results, and objects
  created by older versions still cannot be drawn and now fail
  with a clear message saying so instead of a cryptic eval
  error. `boxplot()` on `aovlist` objects is unchanged.
* Fixed `SK.nest.lm()` level selectors (E-02): `fl1`/`fl2` used
  to be bare numeric indices, and a level name failed with the
  cryptic `only 0's may be mixed with negative subscripts`
  (the same error as an out-of-range index). They now accept a
  level name (matched against the factor levels) or a 1-based
  index, and anything else fails with a message naming the
  factor and its levels. The same fix was applied to
  `SK.nest.aovlist()` and `SK.nest.lmerMod()`.
* Declared `plotly`, `htmlwidgets`, and `base64enc` in
  `Suggests`: the `R CMD check --as-cran` warnings for
  undeclared dependencies in R code (`plotly`) and in tests
  (`base64enc`) are gone.

## Known limitations

* The limitations listed under `0.3.0` still apply (GEE with few
  clusters is anti-conservative; constrained bootstrap remains
  unavailable for `glmmTMB`, GAMLSS derived functionals, `geeglm`,
  and ordinal models; confirmatory Phase C run NREP = 1000 not
  executed; `SK_bootstrap_ci()` coverage for `glm`/`glmerMod`
  validated only at unit-test level; legacy tables carry no
  intervals).
* `boxplot()` remains unavailable for nested legacy results, for
  `lmerMod` legacy results, and for legacy objects created by
  versions before `0.4.0`; it now says so clearly.
* The `\note` on the legacy manual page about `boxplot.SK()`
  still describes the old failure; it was not updated in this
  release because the manual pages were out of scope for the
  consolidation.
* The validation executor (`inst/validation/run_validation.R`)
  hard-codes the expected version `0.3.0` in its
  `static-version` check, so the `full` profile reports that
  one check as FAIL for `0.4.0`; every other executor check
  passes (see "Validation"). The executor needs its expected
  version updated to `0.4.0` (one line).
* The vignettes `v09` and `v14` still name version `0.3.0` in
  prose; vignettes were out of scope for the consolidation.

## Validation

Final validation of this release (R 4.6.2, pandoc 3.7.0.2,
TinyTeX, locale `en_US.UTF-8`, `TMPDIR` under the home
directory): `R CMD build` passed (tarball
`ScottKnottX_0.4.0.tar.gz`; the SHA-256 is in
`release/ScottKnottX_0.4.0.tar.gz.sha256` and in
`working/FASE6-consolidacao.md`); `R CMD check --as-cran`
**0 ERROR, 0 WARNING, 2 NOTEs**; testthat
`[ FAIL 0 | WARN 2 | SKIP 0 | PASS 614 ]` inside the check and in
a separate `devtools::test` run; all 15 vignettes built and
rebuilt in the check; manual PDF OK.
The two warnings are the expected `SK_preflight()` status
`review` for `glmerMod` (`test-optional-models.R:7`) and the
environmental `timedatectl` warning (no systemd in the
container). The two NOTEs are the slow-example NOTE
(`SK_stability_plot`, about 6.7 s > 5 s) and the skipped HTML manual
validation (no `tidy`, no `V8` in this environment). The
validation executor (`--profile full`) was run as part of this
consolidation; its result is recorded in
`working/FASE6-consolidacao.md` and `working/logs/69-executor-*`.
See `working/FASE6-consolidacao.md` and `working/logs/69b-*` for
the full evidence. Nothing was published to CRAN or GitHub.

# ScottKnottX 0.3.0

Release 2026-12-08. This release consolidates the development line
`0.2.0.9000` (Phases 2–4: defect repairs, bootstrap uncertainty, and
publication graphics) into a stable version. The version number is
`0.3.0`, not `0.2.0`, because the public API changed (see below).

## New API

* Added `SK_bootstrap_ci()`, parametric bootstrap intervals
  (percentile, normal, and BCa when feasible) for estimated marginal
  means, for `lm`, `glm`, `negbin`, `lmerMod`, and `glmerMod` fits.
  It resamples under the fitted model (not under the node null), so
  it is an estimation interval, distinct from
  `SK(engine = "bootstrap")`, which resamples under the node null.
  Coverage was verified by simulation in a simple Gaussian `lm`
  case (level 0.95, NREP = 400: percentile 0.931, MCSE 0.013;
  normal 0.935, MCSE 0.012). BCa coverage for `glm`/`glmerMod`
  was validated only at unit-test level.
* Added `SK_plot_alt_text()`, which retrieves the alternative text
  that `SK_plot()` generates from the plotted means table (levels,
  estimates, 95% intervals and Scott-Knott group letters, spelled
  out per trace level and facet panel), stored in the ggplot labels
  (`labs(alt = ...)`) and as the `sk_alt_text` attribute.
  `SK_save_plot()` writes it to a sidecar `.alt.txt` file next to
  the figure by default (disable with `alt.text = FALSE`).
* Extended `SK_sensitivity()` to compare `mvnorm` versus bootstrap
  calibration for `lm`/`glm` fits, and to report the nodes where
  the two engines disagree (`divergent.nodes`).

## Behaviour changes

* `SK.betareg()` now refuses `target = "quantile"`: `emmeans`
  returns no standard errors for betareg quantile EMMs, so no
  covariance exists to calibrate the partition. The
  beta-regression vignette (`v03-beta-regression`) documents this instead of running the
  example. (Quantile targets remain available for GAMLSS fits.)
* The default trace and band colours in `SK_plot()` changed from
  the ggplot2 hue palette to the colourblind-safe Okabe-Ito palette
  (`#0072B2`, `#E69F00`, `#009E73`, `#D55E00`, `#CC79A7`, `#56B4E9`,
  `#F0E442`, `#000000`, in that order); more than eight trace levels
  or groups fall back to evenly spaced hues with a warning.
* `group.display = "brackets"` no longer warns and silently falls
  back to letters for interaction or faceted plots: it now draws
  one bracket set per trace level (at the dodged positions) and one
  per facet panel (at that panel's own height), with one bracket
  per contiguous run of a group.
* `SK()` now stops with an informative error instead of
  partitioning when the EMM covariance matrix is zero or
  non-finite (degenerate-covariance guard).

## Publication graphics

* Consolidated `theme_sk_publication()` for 300/600 dpi raster and
  vector PDF/SVG export (11 pt base size at the 7 x 5 in default,
  bold axis titles and strip text, y-only grid lines, enlarged plot
  margin so letters and brackets are not clipped).
* `group.display = "bands"` now draws the strip below the data
  (intervals and observed responses) instead of on top of low raw
  points, and labels the legend with the group letters instead of
  numeric codes. Interaction bands are real strips at the dodged
  positions instead of small squares.
* The raw-response overlay now explains itself: with
  `show.data = "yes"` the warning names the exact reason for
  suppression (link-scale display, distributional target such as
  variance/exceedance/precision/probability/latent/linear predictor/
  expected class, non-response component, or a legacy `SK` object,
  which does not store the fitted model). Targets that are not
  observed responses no longer attempt the overlay. Binomial
  `cbind(success, failure)` responses are now overlaid as per-row
  success proportions. Long or numerous x-axis labels are angled at
  45 degrees instead of running together.
* Fixed `SK_plot()` on legacy `SK` objects with
  `group.display = "bands"` or `"brackets"`, which previously
  errored (`SK.numeric.group`/`Group` not found). The default y
  label now reads `"Estimated ... (link scale)"` on link-scale
  displays. The spurious `"Ignoring unknown labels: fill"` message
  on plots without a fill aesthetic is gone.
* `SK_save_plot()` documents the verified export formats: PDF/SVG
  as vector graphics; PNG and TIFF at 300/600 dpi with the
  resolution written into the file metadata (PNG `pHYs`, TIFF
  resolution tags). JPEG files from the R jpeg device carry no dpi
  metadata, so PNG or TIFF are preferred when the journal checks
  dpi from the file. The default PDF device uses the standard PDF
  base-14 fonts (not embedded); `device = grDevices::cairo_pdf`
  embeds the fonts. `SK_table()` is documented as the reproducible
  text version of a figure (one table per analysis for `SK.list`);
  legacy `SK` tables give means and letters but no intervals.

## Bootstrap uncertainty

* Made the constrained bootstrap auditable: every tested node
  records `Engine`, `B.used`, `MCSE`, and `MC.stopped.early`; the
  bootstrap is now validated before partitioning (scale and
  class), with errors that name the reason and the engine to use
  instead; the user seed is reproducible end to end and restored
  afterwards.
* Added the degenerate-covariance guard described above. It was
  exposed by the Phase C pilot, where GEE jackknife estimators
  (`vbeta.j1s`/`vbeta.fij`) returned identically zero covariance
  because the `geeglm` fit had not computed them; the correct
  fit-time settings are `std.err = "j1s"` / `"fij"`
  (`std.err = "jack"` does not populate the slots `emmeans` reads).
* Extended the constrained bootstrap to `mgcv::gam` fits and to
  `betareg` with `target = "link"`. It remains unavailable for
  `glmmTMB` (no stable component-aware coefficient map, and
  `simulate()` ignores constrained values), GAMLSS derived
  functionals (block-diagonal covariance approximation retained
  and now shown by `print()`), `geeglm` (cluster resampling does
  not impose the node null), and ordinal `clm`/`clmm` (no
  `simulate()` method); each refusal now names the reason.
* Ran the Phase C Monte Carlo battery (development run: NREP =
  100, B = 499, 38 scenarios). See `inst/simulation/` results for
  the operating characteristics with Monte Carlo SEs.
  `family.scope` is still described as conservative alpha
  allocation, not proven strong FWER control.

## Defect repairs

* Fixed the legacy engine helpers, renamed from `SK.*_legacy()` to
  internal `.sk_legacy_*()` helpers, so they are no longer mistaken
  for unregistered S3 methods.
* Removed the assignment of the GAMLSS model frame to the global
  environment. The frame is now passed explicitly to `emmeans` on
  a local copy of the model whose call no longer names the data
  symbol; nothing is assigned to any environment and nothing is
  attached to the search path.
* Fixed `SK.clm()`/`SK.clmm()` with a single `category` or `cut`:
  the selection used to be passed via `at`, which `emmeans`
  silently ignores for the response pseudo-factor, so every
  treatment returned the same marginal probability with a
  near-zero or `NaN` standard error. The single-category analysis
  now agrees with the corresponding stratum of the
  all-categories analysis. The same fix was applied in
  `SK_interaction()` for ordinal models.
* Reconciled the package metadata: the `LICENSE` file was removed
  in Phase 2 because `R CMD check` flags any `+ file LICENSE` license
  pointer with "License components with restrictions not
  permitted" (verified with minimal test packages). The license
  itself is unchanged (GPL-2 or later). The file was restored in
  the repository (standard GPL-2 text, byte-identical to the
  original) but is excluded from the built tarball via
  `.Rbuildignore`, which keeps `R CMD check --as-cran` clean
  (verified: every license file shipped in the tarball adds a
  NOTE, while the excluded file leaves the check identical to the
  no-file baseline) and still lets GitHub detect the license.
  The repository address is confirmed as `wep69/ScottKnottX`:
  `DESCRIPTION` now carries `URL` and `BugReports`.
* Shortened the `SK-generalized` and `SK_interaction` manual
  examples so each runs in under 5 seconds during `R CMD check`
  (`SK-generalized` 8.3 s to 1.7 s; `SK_interaction` 5.2 s to
  2.9 s).

## Known limitations

* **GEE with few clusters is anti-conservative.** In the Phase C
  development run, FWER was 0.24–0.33 with 12 clusters, 0.16 with
  24 clusters, and 0.10 with 48 clusters (MCSE about 0.03–0.05).
  Do not claim FWER control for GEE with few clusters; use more
  clusters, small-sample methods, or a validated null-centred
  cluster bootstrap (not yet available).
* **Constrained bootstrap remains unavailable** for `glmmTMB`,
  GAMLSS derived functionals, `geeglm`, and ordinal `clm`/`clmm`
  (reasons above).
* **Low power, not excess false positives,** for beta precision
  (exact recovery 0.38 at n = 50), CLMM with 12 clusters (exact
  recovery 0.06), binomial GEE with 40 clusters (0.24), and
  ordinal models with n = 40 (0.18): the procedure does not
  invent groups, but it may fail to detect the true ones at those
  sample sizes.
* **Confirmatory Phase C run (NREP = 1000, B = 1999) not
  executed**; the protocol and seeds are frozen in
  `inst/simulation/PHASE_C_PROTOCOL.md`.
* **Coverage of `SK_bootstrap_ci()` for `glm`/`glmerMod` and of
  BCa intervals** was validated only at unit-test level, not by
  simulation.
* **Legacy `SK` tables carry no intervals** (`SK_table()` on
  legacy objects gives means and letters only); the raw-data
  overlay is unavailable for legacy objects.
* **JPEG files carry no dpi metadata** (R jpeg device limitation);
  prefer PNG/TIFF when the journal reads dpi from the file.
  Vector formats do not embed alt text; the `.alt.txt` sidecar
  is the accessible copy.
* **`LICENSE` file restored in the repository** (standard GPL-2
  text) but excluded from the built tarball via `.Rbuildignore`,
  so `R CMD check --as-cran` stays clean and GitHub still detects
  the license. Repository `URL`/`BugReports` confirmed:
  `https://github.com/wep69/ScottKnottX`.

## Validation

Final validation of the consolidated code (version `0.2.0.9000`,
identical code to this release apart from the version number and
this documentation): `R CMD build` passed;
`R CMD check --as-cran` 0 ERROR, 0 WARNING, 2 NOTEs;
testthat 405 passed, 0 failed, 1 expected warning;
all 10 vignettes built and rebuilt in the check. The two NOTEs
were the development-version note ("Version contains large
components (0.2.0.9000)", which disappears at `0.3.0`) and the
environmental HTML-manual note (`tidy`/`V8` unavailable in the
validation environment). Re-run the full protocol in
`inst/VALIDATION_LOCAL.md` against the `0.3.0` tarball before
release; see that file for the ordered commands and the results
log template.

# ScottKnottX 0.2.0.9000 (development)

The Phase 2 defect repairs, Phase 3 bootstrap work, and Phase 4
publication graphics listed above were developed and validated on
this line and are consolidated in the `0.3.0` release. The
sections below preserve the earlier development history of the
line (model adapters, vignettes, and simulation infrastructure).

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

* Added `v05-gee-and-correlated-data`, `v03-beta-regression`, `v04-ordinal-models`, and
  `v06-gam-and-nonlinear-adjustment`, bringing the integrated vignette set to ten.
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
