# ScottKnottX knowledge update and roadmap

Audit date: 2026-08-16.

## Current methodological anchors

The package architecture is aligned with the current `emmeans` distinction
between back-transformation after EMM construction and response-scale
re-gridding before subsequent averaging. Gaussian `lmerMod` support exposes the
Kenward-Roger, Satterthwaite, and asymptotic modes available through `emmeans`.
`glmmTMB` targets are component-aware (`cond`, `zi`, `disp`, `response`,
`cmean`). GAMLSS derived targets are implemented as explicit distributional
functionals rather than assuming that `mu` universally equals the response mean.

## Implemented priorities

The ten priorities from the 0.1 development review are implemented, and the 0.2 development line adds the Phase A-C model-extension program:

1. explicit estimands and reference-grid metadata;
2. family-scope multiplicity;
3. constraint-based parametric bootstrap;
4. finite-sample LMM and GLMM sensitivity tools;
5. GAMLSS mean/median/quantile/variance/exceedance targets;
6. richer `glmmTMB` component semantics;
7. `SK_preflight()`;
8. adaptive Monte Carlo;
9. global interaction-list multiplicity;
10. letters/bands/brackets/none publication graphics.

Phase A now adds `geeglm`, `betareg`, `clm`, `clmm`, and factor-only `mgcv::gam`
adapters. Phase B expands the documentation to ten integrated vignettes. Phase C
adds direct adapter-versus-`emmeans` tests, a model-independent engine-invariance
test, and a frozen-seed Monte Carlo driver with complete-null and partial-null
operating characteristics.

## Highest-priority remaining research work

1. complete null and partial-null Monte Carlo validation for every model family
   intended for scientific claims;
2. investigate dependence-aware global max-statistic/step-down control and
   compare its power with the current conservative alpha allocation;
3. develop a defensible joint cross-parameter covariance adapter for GAMLSS
   functionals;
4. implement component-aware constrained bootstrap for `glmmTMB` only after a
   stable coefficient/parameter map is established;
5. execute and report the Phase C battery for GEE covariance choices, beta mean
   and precision targets, ordinal/CLMM settings, and GAM-adjusted factor EMMs;
6. benchmark GLMM behavior over independent-cluster counts and random-slope
   complexity;
7. only after these validation gates, consider additional classes or functional
   smooth clustering.

## Release-language rule

Until the Monte Carlo study demonstrates the corresponding property, describe
`family.scope` as conservative family alpha allocation, not proven strong global
FWER control. Describe derived GAMLSS covariance as a block-diagonal research
approximation whenever those targets are reported.
