# Phase C simulation validation

`phaseC_validation.R` is the confirmatory Monte Carlo driver for the GEE, beta-regression, ordinal-model, and GAM-factor adapters introduced in ScottKnottX 0.2.0.9000.

The frozen scenarios include complete-null and structured-alternative partitions with exact equality inside each prespecified true group. They cover Gaussian and binomial GEE settings, several working-correlation and cluster-count settings, robust/naive/jackknife GEE covariance estimators, classical and boundary-support beta regression, beta precision targets, ordinal responses with 3, 5, and 7 categories, cumulative-link mixed models with few and moderate numbers of clusters, and factor effects adjusted by nonlinear GAM smooths. The script records complete-null FWER, false separation of truly equal levels under partial-null alternatives, power for at least one true separation, exact partition recovery, recovery of the true number of groups, mean recovered group count, adjusted Rand index, over-segmentation, under-segmentation, pairwise separation/same-group performance, computation time, failure rate, and Monte Carlo standard errors for the principal probability metrics.

Recommended staged execution:

```r
# Fast implementation smoke run
Sys.setenv(SKX_NREP = 20, SKX_B = 199, SKX_CORES = 4)
source(system.file("simulation", "phaseC_validation.R", package = "ScottKnottX"))

# Development validation run
Sys.setenv(SKX_NREP = 100, SKX_B = 499, SKX_CORES = 4)
source(system.file("simulation", "phaseC_validation.R", package = "ScottKnottX"))

# Pre-release run
Sys.setenv(SKX_NREP = 1000, SKX_B = 1999, SKX_CORES = 6)
source(system.file("simulation", "phaseC_validation.R", package = "ScottKnottX"))
```

Do not change scenario definitions, seeds, grouping truth, or inferential settings between candidate releases. If a scenario is modified, create a new scenario identifier rather than silently replacing the original definition.
