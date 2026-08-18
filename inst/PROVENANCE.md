# Provenance, attribution, and scope

`ScottKnottX` is an independent GitHub-oriented derivative of the public
`ScottKnott` package version **1.4-0** distributed by CRAN. The official CRAN
package remains `ScottKnott`; this project does not claim to be an upstream
release or replacement issued by its maintainers.

The legacy ANOVA/MSE engine and associated compatibility code were derived from
`ScottKnott` 1.4-0. The original package authors are credited in `DESCRIPTION`
and the original package article is retained in `inst/CITATION`. New
covariance-aware model adapters, estimand controls, interaction decomposition,
multiplicity controls, diagnostics, simulation calibration, GAMLSS functionals,
and `ggplot2` graphics are developed under the independent package name
`ScottKnottX`.

The package version begins at `0.1.0.9000` because this is a separate software
line rather than a continuation of the CRAN package version sequence.

## Redistribution and citation

The source remains under GPL (>= 2), consistent with the upstream code base.
Redistributions must retain applicable copyright, license, attribution, and
provenance notices. Scientific work that uses the legacy Scott-Knott
implementation or relies on its package methodology should cite the original
`ScottKnott` publication in addition to `ScottKnottX`.

## Validation status

The generalized method is a research extension. Node-wise adaptive calibration,
conservative family-scope alpha allocation, and constraint-based bootstrap are
implemented, but operating characteristics must still be established by the
simulation protocol distributed with the package before claims of strong global
error control are made.

## Upstream example materials

The CRAN 1.4-0 distribution also contains upstream example datasets and demos.
They are **not duplicated in this GitHub derivative**. This keeps the derivative
focused on the compatibility engine and the new model-based extensions, avoids
creating two independently evolving copies of the same teaching datasets, and
makes provenance clearer. The local validation protocol installs CRAN
`ScottKnott` 1.4-0 in a separate library/session when exact upstream regression
comparisons or its original datasets/demos are required.
