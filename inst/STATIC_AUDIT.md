# ScottKnottX 0.2.0.9000: final static audit

**Audit date:** 2026-08-16  
**Scope:** source-tree integrity, registration, documentation, citations, simulation protocol, and GitHub workflow syntax.  
**Important limitation:** R and Rscript are not installed in the execution environment. This report does **not** claim R parser validation, testthat execution, vignette knitting, `R CMD build`, `R CMD check`, or numerical Monte Carlo results.

## Source integrity

- Package version: `0.2.0.9000`.
- R source files: **33**.
- Top-level R functions detected: **115**.
- Duplicate top-level function definitions: **0**.
- `Collate` entries: **33/33** source files, with no missing or extra entries.
- Registered S3 methods: **39**; all have corresponding source implementations, including the internal `SK.functional.grid` methods.
- Explicit exports: **15**; all package-owned exports resolve to source implementations. The `xtable` export is an imported/re-exported generic.
- Lightweight lexical balance checks over package R code, test files, and simulation scripts found **0** unmatched parentheses, brackets, braces, or unterminated strings after comment/string masking.

These checks are useful static guards, but they are not a substitute for parsing the files with R.

## Phase A extension coverage

The source tree contains registered `SK()` methods for:

- `geeglm`;
- `betareg`;
- `clm`;
- `clmm`;
- `gam`.

The common generalized engine remains based on an estimand vector and its covariance matrix. GAM support is deliberately limited to factor effects adjusted by smooth terms; direct clustering of smooth curves is rejected.

## Tests

- `tests/testthat` files: **10**.
- `test_that()` blocks: **32**.
- Phase C adapter tests compare requested point estimands against direct `emmeans` calls.
- Phase C adapter tests also compare the covariance matrix passed to the generalized Scott-Knott engine against the covariance matrix of the corresponding `emmeans` grid after matching the engine's estimate ordering.
- A model-independent invariance test checks that equal estimand vectors and covariance matrices produce equal generalized partitions.
- Additional tests cover GEE interaction decomposition, GEE covariance sensitivity, beta mean/precision/variance/quantile targets, extended-support beta data at 0/1, CLM/CLMM targets, GAM factor effects, GAM smooth rejection, and extension-specific preflight diagnostics.

Execution of these tests remains pending in an R environment.

## Phase C Monte Carlo protocol

`inst/simulation/phaseC_validation.R` defines **38 frozen scenarios** with deterministic scenario and replicate seeds. They include:

- Gaussian GEE with exchangeable, AR(1), and independence working correlations;
- GEE covariance choices including sandwich (`robust`), naive, one-step jackknife, and fully iterated jackknife options exposed by the adapter;
- binomial GEE;
- beta mean models with constant and treatment-dependent precision;
- beta precision grouping;
- extended-support beta responses with observations censored at 0 and 1;
- ordinal responses with 3, 5, and 7 categories;
- CLMM scenarios with 12 and 36 clusters;
- GAM-adjusted factor effects at two sample sizes.

Structured alternatives use **exactly equal generating parameters inside each prespecified true group**. The driver reports:

- fit and analysis failure rates;
- complete-null false-split probability/FWER estimate and Monte Carlo SE;
- false separation of truly equal levels under structured partial-null alternatives and Monte Carlo SE;
- probability of at least one true separation and Monte Carlo SE;
- exact partition recovery and Monte Carlo SE;
- recovery of the true number of groups and Monte Carlo SE;
- mean recovered number of groups;
- adjusted Rand index;
- over- and under-segmentation;
- pairwise sensitivity and specificity;
- elapsed computation time.

The partial-null false-separation metric is an operating characteristic for the frozen scenarios. It is **not** presented as a general proof of strong FWER control.

## Vignettes and references

- Vignettes: **10**.
- Shared BibTeX entries: **31**.
- Citation keys used by the vignettes: **27**.
- Missing citation keys: **0**.
- RIS records: **31 `TY` records and 31 matching `ER` terminators**.
- `vignettes/references.bib` and `inst/references/ScottKnott-generalized.bib` are synchronized.
- All 10 Rmd files were processed with Pandoc + citeproc against the shared bibliography; no unresolved citations were detected. Pandoc emitted only TeX-to-HTML math-rendering warnings in documents containing advanced mathematical notation.

## GitHub automation

Two workflow files are present and parse as valid YAML:

1. `.github/workflows/R-CMD-check.yaml` for multi-platform package checks;
2. `.github/workflows/phase-C-validation.yaml` for manually triggered Monte Carlo validation with configurable `NREP`, `B`, and core count and archived result artifacts.

## Historical identifiers

Current package code/documentation no longer uses the previous `ScottKnott 1.5-0.9001` development identifier. `0.1.0.9000` occurs only where historically appropriate in `NEWS.md` and `inst/PROVENANCE.md`.

## Static audit conclusion

**PASS for the static checks listed above.**

Promotion from `0.2.0.9000` to a stable `0.2.0` should occur only after the dynamic gates in `inst/VALIDATION_LOCAL.md` pass, including package installation, `testthat`, vignette building, `R CMD check --as-cran`, legacy regression against `ScottKnott` 1.4-0, and staged/confirmatory Phase C simulation runs.
