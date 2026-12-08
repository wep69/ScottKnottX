# Figures — Phase 6C (ScottKnottX 0.3.0)

Consolidated tables and figures, H/E analogues and justified 3D views.
Every figure was produced by executing the new Phase 6C code in R 4.6.2;
see `working/logs/62-figures.log` for the run and
`working/FASE6C-relatorio.md` for the report.

## Shared analysis (figures 1–5, 7)

The package's own Poisson example (the `SK_plot()` documentation
example): 5 treatments, 12 replicates, `glm(y ~ trt, poisson())`,
`SK(m, which = "trt", B = 199, seed = 1)`, partition {E, D, C} / {A, B}.

| File | Content | Seed / settings |
|---|---|---|
| `consolidated-table.csv` | `SK_consolidated_table()`: estimate, SE, mvnorm CI, bootstrap percentile CI, group letter, B.used | B = 499, seed 6201 |
| `forest-plot.png` | `SK_forest_plot()`: mvnorm vs bootstrap intervals per level | same table |
| `partition-stability.csv` | `SK_partition_stability()`: pairwise same-group proportions | B = 199, seed 6201, mc.B = 99 |
| `stability-heatmap.png` | `SK_stability_plot()`: heatmap of the stability matrix | same result |
| `emm-cov-heatmap.png` | `SK_emm_cov_heatmap()`: covariance matrix V of the EMMs (link scale) | — |
| `emm-cor-heatmap.png` | `SK_emm_cov_heatmap(type = "correlation")` | — |
| `split-tree.png` | `SK_split_tree()`: node W, p-value, B.used, MCSE | — |
| `group-contrasts.csv` | `SK_group_contrasts()`: group-mean differences on the link scale | level 0.95 |
| `group-contrasts.png` | `SK_contrast_plot()` | same table |

## 3D figures

The package ships no data set with a numeric dose, so the interaction
surface uses **simulated** data following the package's own example
pattern (Poisson GLM, as in the v00/v02 vignettes), with a fixed seed
(6201): 3 treatments × doses 0/25/50/75/100, 4 replicates, treatment-
specific dose slopes (`glm(y ~ trt * dose, poisson())`). It is
documented as simulated here and in the report; no result is claimed
for real data.

| File | Content | Question it answers (2D cannot) |
|---|---|---|
| `surface-3d.html` | `SK_interaction_surface_3d()`, interactive plotly | How the dose-response surfaces of the treatments compare jointly over the whole dose range: parallel, diverging, or crossing, and where the crossings happen |
| `surface-3d-static.png` | Same, static base-graphics fallback (`persp` + `trans3d` ribbons) | Same, fixed viewpoint |
| `bootstrap-3d.html` | `SK_bootstrap_3d()`, interactive plotly, B = 499, seed 6201 | Whether the bootstrap clouds of different levels move together across replicates (joint correlation from V), which marginal intervals hide |
| `bootstrap-3d-static.png` | Same, static base-graphics fallback | Same, fixed viewpoint |

`rgl` and `plot3D` are not installed in this environment, so the static
fallbacks use base `graphics::persp()` + `grDevices::trans3d()` (no new
dependency). `plotly` (4.12.1) provides the interactive widgets; when it
is absent the functions warn and draw the static fallback instead.
