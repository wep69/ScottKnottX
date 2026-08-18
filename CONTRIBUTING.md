# Contributing to ScottKnottX

Contributions are welcome through GitHub issues and pull requests.

## Statistical changes

A pull request that changes partition decisions, covariance handling,
multiplicity, bootstrap calibration, GAMLSS functionals, or mixed-model
inference should include:

1. a precise statement of the estimand and null hypothesis affected;
2. automated tests with at least one null, one weak-separation, and one
   clear-separation example when applicable;
3. an explanation of covariance and degrees-of-freedom handling;
4. simulation evidence when the change makes or alters an error-control claim;
5. updated documentation/vignettes and references when methodology changes.

## Software changes

Before submission, run the protocol in `inst/VALIDATION_LOCAL.md` and ensure
that the GitHub Actions R-CMD-check matrix passes.

## Provenance

Do not remove attribution to CRAN `ScottKnott` 1.4-0 from retained legacy code.
New code should not imply that this project is an official release of the
upstream package.
