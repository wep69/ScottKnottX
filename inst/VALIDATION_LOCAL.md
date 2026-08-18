# Local validation protocol — ScottKnottX 0.2.0.9000

## 1. Objective

This protocol is a release gate for the GitHub package. It checks package
integrity, backward compatibility with CRAN `ScottKnott` 1.4-0, the ten new
methodological extensions, optional-model adapters, graphics, references, and
Monte Carlo operating characteristics.

Do not treat the generalized procedure as confirmatory until the relevant model
class has passed both software tests and the simulation scenarios required for
the intended scientific use.

## 2. Use a clean local R environment

Recommended packages:

```r
install.packages(c(
  "devtools", "rcmdcheck", "testthat", "knitr", "rmarkdown", "pandoc",
  "emmeans", "ggplot2", "rlang", "xtable", "MASS",
  "lme4", "lmerTest", "pbkrtest", "glmmTMB",
  "gamlss", "gamlss.dist", "DHARMa", "svglite", "renv"
))
```

`pandoc` is normally supplied through RStudio or Quarto; omit it from
`install.packages()` if unavailable as an R package on your platform.

Record:

```r
R.version.string
sessionInfo()
sapply(c("emmeans", "lme4", "lmerTest", "pbkrtest", "glmmTMB",
         "gamlss", "gamlss.dist", "ggplot2"), packageVersion)
```

For a frozen development environment:

```r
renv::init()
renv::snapshot()
```

## 3. Directory and package-name audit

From the parent directory:

```r
pkg <- "ScottKnottX"
stopifnot(dir.exists(pkg))
stopifnot(read.dcf(file.path(pkg, "DESCRIPTION"), fields = "Package") == "ScottKnottX")
stopifnot(read.dcf(file.path(pkg, "DESCRIPTION"), fields = "Version") == "0.2.0.9000")
```

Search for stale development identity strings:

```r
ff <- list.files(pkg, recursive = TRUE, full.names = TRUE)
txt <- ff[grepl("[.](R|Rd|Rmd|md|dcf)$|DESCRIPTION$|NAMESPACE$", ff, ignore.case = TRUE)]
hits <- lapply(txt, function(f) {
  x <- readLines(f, warn = FALSE)
  grep("ScottKnott_1[.]5|library\\(ScottKnott\\)", x, value = TRUE)
})
stopifnot(!any(lengths(hits) > 0))
```

The phrase `ScottKnott 1.4-0` **should** occur in provenance/documentation,
because it identifies the upstream code base.

## 4. Parse every R file

```r
rfiles <- list.files(file.path(pkg, "R"), pattern = "[.]R$", full.names = TRUE)
for (f in rfiles) {
  message("Parsing ", f)
  parse(f)
}
```

Stop immediately on any parse error.

## 5. Load the development package

```r
devtools::load_all(pkg)
```

Confirm dispatch:

```r
getS3method("SK", "glm")
getS3method("SK", "glmerMod")
getS3method("SK", "glmmTMB")
getS3method("SK", "gamlss")
```

A `glm` must dispatch directly to `SK.glm`, not to `SK.lm` through class
inheritance.

## 6. Run all automated tests

```r
devtools::test(pkg)
```

Then run the directory directly to expose file-level failures:

```r
testthat::test_dir(file.path(pkg, "tests", "testthat"), reporter = "summary")
```

Required core tests include:

1. response-scale regridding agrees numerically with direct `emmeans` output;
2. reference-grid metadata is retained;
3. family size and effective alpha are correct;
4. constrained GLM bootstrap runs without collapsing original levels;
5. adaptive MC records `B.used` and MCSE;
6. `SK_preflight()` flags intentionally unstable fits;
7. `SK_sensitivity()` returns partition-agreement matrices;
8. `glmmTMB` component metadata are correct;
9. GAMLSS functionals are finite and bounded where appropriate;
10. global interaction-list family size is shared across analyses;
11. letters/bands/brackets/none all build successfully as ggplots.

## 7. Build and inspect all vignettes

```r
devtools::build_vignettes(pkg)
```

Inspect:

- `generalized-models`;
- `estimands-scales-reference-grids`;
- `interactions-and-publication-plots`;
- `distributional-zero-inflated-models`;
- `validation-and-simulation`;
- `state-of-the-art-and-roadmap`.

Confirm that every citation resolves, equations render, code chunks do not refer
to nonexistent objects, and no text claims proven strong global FWER control.

## 8. Build and check

```r
tarball <- devtools::build(pkg)
tarball

rcmdcheck::rcmdcheck(
  tarball,
  args = "--as-cran",
  error_on = "never",
  check_dir = "check-ScottKnottX"
)
```

Also run from a terminal:

```text
R CMD build ScottKnottX
R CMD check --as-cran ScottKnottX_0.2.0.9000.tar.gz
```

Target: 0 ERROR, 0 WARNING, and investigate every NOTE.

## 9. GitHub installation test

In a fresh library/session, install the local tarball first:

```r
install.packages("ScottKnottX_0.2.0.9000.tar.gz", repos = NULL, type = "source")
library(ScottKnottX)
packageVersion("ScottKnottX")
citation("ScottKnottX")
```

After the repository is published, test:

```r
remotes::install_github("<YOUR_GITHUB_USER>/ScottKnottX")
```

Replace the placeholder only in your local validation notes or README after the
real repository URL exists. Do not publish a fictitious URL.

## 10. Backward compatibility with CRAN ScottKnott 1.4-0

Use separate libraries and separate R sessions so the two packages do not mask
each other's `SK()` functions.

In session A:

```r
install.packages("ScottKnott")
library(ScottKnott)
packageVersion("ScottKnott")  # must be 1.4-0 for the frozen regression audit
```

Run and save reference objects for balanced/unbalanced CRD, RCBD, factorial,
split-plot, nested workflows, and an upstream-supported `lmerMod` example.

In session B:

```r
library(ScottKnottX)
new <- SK(model, which = "treatment", engine = "legacy")
old <- readRDS("upstream_reference.rds")
all.equal(new$out$Result, old$out$Result, check.attributes = FALSE)
all.equal(new$stat, old$stat, tolerance = 1e-12, check.attributes = FALSE)
all.equal(new$clus, old$clus, check.attributes = FALSE)
```

Any legacy difference must be explained or corrected.

## 11. Estimand audit

Fit an unbalanced binomial or Poisson factorial model and compare:

```r
e1 <- emmeans::emmeans(m, ~ trt, type = "response")
e2 <- emmeans::emmeans(m, ~ trt, regrid = "response")

s1 <- SK(m, which = "trt",
         averaging.scale = "model",
         inference.scale = "model",
         display.scale = "response")

s2 <- SK(m, which = "trt",
         averaging.scale = "response",
         inference.scale = "response",
         display.scale = "response")
```

Confirm that `s2` matches `e2`, not merely the printed back-transformation of
`e1`, and inspect:

```r
str(s2$estimand$reference.grid)
```

Verify `weights`, `at`, `emm.args`, grid variables/levels, transformation, and
`emmeans.version`.

## 12. Multiplicity audit

For `n = 4` levels, analysis scope with one stratum has candidate-node family
size `4*3/2 = 6`.

```r
z <- SK(m, which = "trt", family.scope = "analysis",
        multiplicity = "bonferroni")
stopifnot(z$family.size == 6)
stopifnot(all.equal(z$out$Effective.alpha, 0.05 / 6))
```

Repeat for multiple `by` strata and for an `SK_interaction()` list with
`family.scope = "global"`. Every constituent global analysis must use the same
family budget.

## 13. Constraint-bootstrap audit

For `lm`, `glm`, `glm.nb`, `lmerMod`, and `glmerMod`:

1. save the original factor levels;
2. run `engine = "bootstrap"`;
3. confirm the original model/data levels are unchanged;
4. confirm `stat$Engine == "bootstrap"`;
5. confirm bootstrap refits reproduce the original model formula/random
   structure;
6. compare MVN and bootstrap grouping under large and small samples.

Use deliberately conditioned (`by`) GLM/GLMM cases to verify node labels map to
the intended EMM rows.

Confirm that unsupported bootstrap requests for `glmmTMB` and GAMLSS stop with
an informative error.

## 14. Mixed-model finite-sample audit

For an LMM:

```r
z_kr <- SK(lmm, which = "trt", engine = "mvnorm", df.method = "kenward-roger")
z_sa <- SK(lmm, which = "trt", engine = "mvnorm", df.method = "satterthwaite")
z_as <- SK(lmm, which = "trt", engine = "mvnorm", df.method = "asymptotic")

SK_sensitivity(lmm, which = "trt")
```

Check that KR uses `pbkrtest` and Satterthwaite uses `lmerTest` when installed.
Record differences in EMM covariance, degrees of freedom, intervals, and final
partitions.

For a `glmerMod` with 5, 10, 20, and 50 clusters, compare:

```r
SK_sensitivity(glmm, which = "trt", methods = c("mvnorm", "bootstrap"))
```

The simulation study must quantify how often these calibrations disagree.

## 15. Pre-flight audit

Create intentionally problematic fits and verify the expected codes:

- complete/quasi-complete binomial separation;
- Poisson overdispersion;
- singular LMM/GLMM;
- few random-effect levels;
- `glmmTMB` non-positive-definite Hessian example;
- non-converged GAMLSS example if reproducible.

For GLMMs with DHARMa installed:

```r
SK_preflight(glmm, simulate = TRUE, nsim = 1000)
```

A preflight warning must remain visible in the `SK()` result when
`preflight = "warn"`.

## 16. glmmTMB component audit

Fit a zero-inflated count model and run:

```r
SK(tmb, which = "trt", component = "cond")
SK(tmb, which = "trt", component = "zi")
SK(tmb, which = "trt", component = "disp")   # where estimable
SK(tmb, which = "trt", component = "response")
SK(tmb, which = "trt", component = "cmean")  # especially a hurdle model
```

Cross-check each EMM grid against direct `emmeans` calls. For a hurdle model,
verify that `cmean` is not mislabeled as the same target as untruncated `cond`
response predictions.

## 17. GAMLSS functional audit

Start with families whose distribution functions are well behaved and whose
moments are known, e.g. NO, GA, LOGNO, selected beta/count families.

For each family, compare `ScottKnottX` derived values with direct analytical or
high-precision numerical calculations:

```r
SK(g, which = "trt", target = "mean")
SK(g, which = "trt", target = "median")
SK(g, which = "trt", target = "quantile", target.prob = 0.90)
SK(g, which = "trt", target = "variance")
SK(g, which = "trt", target = "exceedance", threshold = threshold)
```

Vary `functional.quadrature` and check numerical convergence of mean/variance.
The block-diagonal cross-parameter covariance approximation must remain visible
in `result$estimand` and in manuscripts using these targets.

## 18. Adaptive Monte Carlo audit

Use a fixed seed and compare increasingly strict precision targets:

```r
controls <- list(
  loose = list(min.B = 499, max.B = 4999, target.mcse = 0.01),
  medium = list(min.B = 999, max.B = 19999, target.mcse = 0.003),
  strict = list(min.B = 1999, max.B = 99999, target.mcse = 0.001)
)
```

Check `B.used`, MCSE, and grouping stability. Cases with p-values near the alpha
boundary should require more draws than clearly null or clearly separated cases.

## 19. Interaction and global-family audit

Cross-check every generated grid against direct `emmeans`:

```r
z <- SK_interaction(m3, ~ A * B | C,
  simple = list(A = "A", B = "B", AB = c("A", "B")),
  family.scope = "global", multiplicity = "sidak")
```

Verify:

- factor combinations are conditioned correctly;
- `simple = "each"` returns one analysis per primary factor;
- named lists retain deterministic names;
- all global results share `z$global.family.size`;
- letters are exclusive within each stratum.

## 20. Graphics audit

Build all displays:

```r
for (g in c("letters", "bands", "brackets", "none")) {
  p <- SK_plot(sk, group.display = g)
  stopifnot(inherits(p, "ggplot"))
  ggplot2::ggplot_build(p)
}
```

Check means, conditional facets, interaction traces, and large numbers of
levels. Confirm that brackets fall back safely in unsupported layouts.

Raw-data rules must be tested for:

- response-compatible GLM/overall-response targets;
- link-scale EMMs;
- `glmmTMB` zero-inflation/dispersion;
- GAMLSS `sigma`, `nu`, `tau`;
- GAMLSS variance/exceedance.

Export:

```r
SK_save_plot(p, "plot.pdf")
SK_save_plot(p, "plot.svg")
SK_save_plot(p, "plot.png", dpi = 600)
SK_save_plot(p, "plot.tiff", dpi = 600, compression = "lzw")
```

Open the files externally and verify vector/raster properties.

## 21. Monte Carlo operating-characteristic study

Execute `inst/simulation/phaseC_validation.R`. Use frozen master seeds
and save raw replicate-level results, not only summaries.

Required scenarios include complete null, partial null, weak/strong separation,
unbalance, many treatment levels, few/many clusters, overdispersion, zero
inflation, random slopes, interactions, and GAMLSS location/scale scenarios.

Required metrics include:

- complete-null false-split probability;
- false-split probability under structured partial-null scenarios;
- exact partition recovery;
- over- and under-segmentation;
- adjusted Rand index;
- pairwise co-membership accuracy;
- expected number of groups;
- model/EMM/bootstrap failure rates;
- computation time;
- Monte Carlo confidence intervals.

Compare at minimum:

- ScottKnottX MVN, node scope;
- ScottKnottX MVN with analysis/global Bonferroni and Sidak;
- ScottKnottX constrained bootstrap where supported;
- direct `emmeans` pairwise inference with established multiplicity adjustment;
- legacy Scott-Knott in Gaussian scenarios where meaningful.

## 22. Reference and provenance audit

Verify all DOI/ISBN records in:

- `vignettes/references.bib`;
- `inst/references/ScottKnott-generalized.bib`;
- `inst/references/ScottKnott-generalized.ris`;
- `inst/REFERENCES_VERIFIED.md`.

Confirm `citation("ScottKnottX")` returns both the new package citation and the
original ScottKnott package article.

## 23. Release decision

A GitHub development tag may be created after software checks pass. A stable
`0.2.0` tag should additionally require:

1. no unexplained legacy regressions;
2. successful optional-model tests on at least Windows and Linux;
3. validated GAMLSS functional examples for the families documented as
   supported;
4. completed Monte Carlo operating-characteristic report;
5. wording throughout the package consistent with the demonstrated error
   control, without stronger claims.

## 24. Phase A adapter validation

Install the optional packages before this section:

```r
install.packages(c("geepack", "betareg", "ordinal", "mgcv"))
```

For each adapter, compare the EMM vector, row ordering and covariance matrix
against a direct `emmeans` call before evaluating the Scott-KnottX partition.
At minimum test:

- `geeglm`: `robust`, `naive`, `vbeta.j1s` and `vbeta.fij` covariance methods;
- `betareg`: mean/response, precision, variance and at least two quantiles;
- `clm`: latent, class probability, cumulative probability, exceedance
  probability, mean class and scale where the fitted model has a scale part;
- `clmm`: latent, class probability, cumulative/exceedance probability and
  mean class;
- `gam`: factors adjusted by one or more smooth covariates. Verify that a
  request to partition a continuous smooth variable stops with an informative
  error.

Run the dedicated tests:

```r
testthat::test_file("tests/testthat/test-phaseC-model-extensions.R")
```

## 25. Phase C smoke test

Start with a low-cost run to detect coding or convergence failures:

```r
Sys.setenv(
  SKX_NREP = 20,
  SKX_B = 199,
  SKX_CORES = 1,
  SKX_OUTDIR = "phase-c-smoke"
)
source("inst/simulation/phaseC_validation.R")
```

Inspect every scenario with a nonzero failure rate before increasing the number
of replicates. The smoke run is a software check and must not be reported as a
scientific estimate of FWER or power.

## 26. Phase C development and confirmatory runs

A useful staged sequence is:

```r
# development
Sys.setenv(SKX_NREP = 100, SKX_B = 499,
           SKX_CORES = 4, SKX_OUTDIR = "phase-c-development")
source("inst/simulation/phaseC_validation.R")

# pre-release confirmatory run
Sys.setenv(SKX_NREP = 1000, SKX_B = 1999,
           SKX_CORES = 4, SKX_OUTDIR = "phase-c-confirmatory")
source("inst/simulation/phaseC_validation.R")
```

For final claims, choose `NREP` and `B` from the desired Monte Carlo precision,
not from the example numbers alone. Preserve the raw replicate-level file, the
summary, seeds and `sessionInfo()`.

The confirmatory report should separately summarize:

1. complete-null false-split probability;
2. partial-null false splitting where applicable;
3. power for at least one true split;
4. exact partition recovery;
5. recovery of the true number of groups;
6. adjusted Rand index;
7. over- and under-segmentation;
8. pairwise co-membership sensitivity/specificity;
9. model/adapter failure rate;
10. Monte Carlo standard error for every estimated probability.

## 27. Adapter invariance audit

The generalized engine must not depend on the name of the model class after the
adapter has supplied the same statistical target. Construct or extract two
identical target vectors and covariance matrices, pass them through the engine
with the same alpha, split criterion, Monte Carlo settings and seed, and verify
that split statistics and final groups are identical. Keep this test separate
from the direct-`emmeans` tests, which assess adapter correctness.

## 28. GitHub Phase C workflow

After publishing the repository, run **Actions > Phase-C-validation > Run
workflow**. Start with a smoke configuration, inspect the uploaded artifact,
then run the confirmatory configuration. The workflow inputs map directly to
`SKX_NREP`, `SKX_B`, and `SKX_CORES`.

A stable `0.2.0` GitHub release should not be tagged until the multiplatform
`R CMD check`, optional-model tests, Phase C confirmatory battery and vignette
build all pass without unexplained failures.
