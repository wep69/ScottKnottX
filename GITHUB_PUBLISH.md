# Publishing ScottKnottX on GitHub

## Recommended identity

- Repository name: `ScottKnottX`
- Development package version: `0.2.0.9000`
- First stable GitHub release after the Phase C expansion and full validation: `0.2.0`
- Upstream base: CRAN `ScottKnott` 1.4-0, published 2026-05-24
- Upstream CRAN DOI: `10.32614/CRAN.package.ScottKnott`
- License: GPL (>= 2), with upstream attribution retained

Do **not** use `ScottKnott 1.5-0` for this independent repository. That version
number would look like an upstream continuation and could confuse users about
maintainership, provenance, and compatibility.

## Before the first push

1. Create a GitHub repository named `ScottKnottX`.
2. After the real account/organization name is known, add these fields to
   `DESCRIPTION`:

   ```text
   URL: https://github.com/ACCOUNT/ScottKnottX
   BugReports: https://github.com/ACCOUNT/ScottKnottX/issues
   ```

3. Add the same real repository address to the installation section of the
   README. Do not publish a placeholder URL.
4. Keep `inst/PROVENANCE.md`, `inst/COPYRIGHTS.md`, `inst/CITATION`, and
   `LICENSE` in the repository.
5. Do not remove the original ScottKnott authors from the derived-code
   attribution in `DESCRIPTION` without reviewing the provenance of every
   retained legacy source file.

## Initial Git commands

```bash
git init
git add .
git commit -m "Initial ScottKnottX 0.2.0.9000 development release"
git branch -M main
git remote add origin https://github.com/ACCOUNT/ScottKnottX.git
git push -u origin main
```

## Continuous integration

The repository already contains `.github/workflows/R-CMD-check.yaml`. After the
first push, verify that checks run for:

- R-release on Ubuntu;
- R-release on Windows;
- R-release on macOS;
- R-devel on Ubuntu.

Do not create a stable release while any required check is failing.

## Release gate for 0.2.0

Promote `0.2.0.9000` to `0.2.0` only after:

1. `R CMD build` succeeds;
2. `R CMD check --as-cran` succeeds locally;
3. GitHub Actions succeeds on all configured operating systems;
4. all `testthat` tests pass, including optional GLMM/GAMLSS tests;
5. all ten vignettes build with citations resolved;
6. backward-regression comparisons against CRAN ScottKnott 1.4-0 pass for
   supported legacy workflows;
7. Monte Carlo validation has been run for the model families and multiplicity
   claims intended for the release;
8. the GAMLSS block-diagonal covariance approximation remains explicitly
   labelled wherever derived distributional targets are reported;
9. software-version and bibliographic metadata are re-checked on the release
   date.

## Suggested GitHub topics

`r`, `statistics`, `scott-knott`, `glm`, `glmm`, `gamlss`, `emmeans`,
`mixed-models`, `multiple-comparisons`, `agricultural-statistics`,
`experimental-design`.
