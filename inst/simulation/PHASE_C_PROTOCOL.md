# ScottKnottX 0.2.0.9000: Phase C validation protocol

## Purpose

Phase C separates three questions that must not be conflated:

1. **Adapter correctness:** does each model adapter reproduce the intended `emmeans` estimand and covariance matrix?
2. **Engine invariance:** given the same estimand vector and covariance matrix, does the generalized Scott-Knott engine return the same partition regardless of the source model class?
3. **Operating characteristics:** under known data-generating mechanisms, how often does the full adapter + partition pipeline falsely split equal levels, recover real separations, and recover the true partition?

## Software validation

Run the full test suite after installing all optional Phase A packages:

```r
install.packages(c("geepack", "betareg", "ordinal", "mgcv"))
devtools::test()
```

The dedicated Phase C adapter tests are in:

```r
testthat::test_file("tests/testthat/test-phaseC-model-extensions.R")
```

They compare both point estimands and covariance matrices against direct `emmeans` grids and include a model-independent engine-invariance test.

## Frozen Monte Carlo battery

`inst/simulation/phaseC_validation.R` contains 38 scenarios. True groups use exact equality of generating parameters inside each group. The battery covers:

- Gaussian GEE: 12-cluster exchangeable, 24-cluster AR(1), and 48-cluster independence settings;
- GEE covariance choices: sandwich (`robust`), naive, one-step jackknife (`vbeta.j1s`), and fully iterated jackknife (`vbeta.fij`) in the 12-cluster exchangeable setting;
- binomial GEE with 40 clusters;
- beta-regression mean targets with constant and treatment-dependent precision;
- beta-regression precision targets;
- extended-support beta responses with values at 0 and 1;
- ordinal CLM responses with 3, 5, and 7 categories and multiple sample sizes;
- CLMM responses with 12 and 36 clusters;
- factor effects adjusted by GAM smooths at two sample sizes.

Every family contains complete-null and structured-alternative scenarios.

## Primary metrics

For every scenario, retain the raw replicate-level output. Report:

- model-fit and adapter-analysis failure rates;
- complete-null false-split probability (FWER for the complete-null scenario) with Monte Carlo SE;
- false separation of truly equal treatment levels under structured partial-null alternatives with Monte Carlo SE;
- probability of at least one correct separation with Monte Carlo SE;
- exact partition recovery with Monte Carlo SE;
- recovery of the true number of groups with Monte Carlo SE;
- mean recovered group count;
- adjusted Rand index;
- over-segmentation and under-segmentation;
- pairwise sensitivity and specificity;
- elapsed computation time.

The partial-null false-separation probability is a scenario-specific operating characteristic. It must not be presented as a general proof of strong familywise error control.

## Staged execution

```r
# Smoke run: software validation only
Sys.setenv(SKX_NREP = 20, SKX_B = 199, SKX_CORES = 4,
           SKX_OUTDIR = "phase-c-smoke")
source("inst/simulation/phaseC_validation.R")

# Development run
Sys.setenv(SKX_NREP = 100, SKX_B = 499, SKX_CORES = 4,
           SKX_OUTDIR = "phase-c-development")
source("inst/simulation/phaseC_validation.R")

# Pre-release confirmatory run
Sys.setenv(SKX_NREP = 1000, SKX_B = 1999, SKX_CORES = 6,
           SKX_OUTDIR = "phase-c-confirmatory")
source("inst/simulation/phaseC_validation.R")
```

For a final methodological paper or stable release, choose `NREP` and `B` based on the required Monte Carlo precision rather than treating the example values as universal defaults.

## Reproducibility rules

- Do not alter an existing scenario's seed, generating parameters, true grouping, or inferential settings after results have been archived.
- If a scenario needs modification, create a new scenario identifier.
- The analysis seed differs deterministically across replicates and from the data-generation seed.
- Preserve `phaseC_raw.csv`, `phaseC_summary.csv`, `phaseC_results.rds`, `sessionInfo.txt`, package version, and git commit hash with every confirmatory run.
- Investigate all nonzero failure rates before interpreting operating-characteristic summaries.

## Release gate

`ScottKnottX 0.2.0.9000` should remain a development version until all of the following pass:

1. package installation from source;
2. full `testthat` suite with optional adapters installed;
3. successful build of all 10 vignettes;
4. `R CMD check --as-cran` without unexplained errors/warnings/notes;
5. legacy-regression checks against CRAN `ScottKnott` 1.4-0 where applicable;
6. Phase C smoke and development runs without unresolved software failures;
7. confirmatory Phase C runs with archived raw results and Monte Carlo uncertainty;
8. conclusions and documentation restricted to error-control properties actually demonstrated by those simulations.
