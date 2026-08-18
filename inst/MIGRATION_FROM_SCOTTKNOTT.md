# Migration guide: ScottKnott 1.4-0 to ScottKnottX

## Package identity

`ScottKnottX` is a separate package. Installing it does not replace the CRAN
package `ScottKnott` unless the user explicitly removes or masks packages in the
same R session.

Recommended GitHub repository name: `ScottKnottX`.

The README should retain the sentence:

> ScottKnottX is an independent extension derived from CRAN ScottKnott 1.4-0;
> it is not an official release of the upstream package.

## Historical analyses

For an existing Gaussian analysis that must reproduce the original workflow:

```r
library(ScottKnottX)
result <- SK(model, which = "treatment", engine = "legacy")
```

Do not replace historical reported values with generalized-engine values without
explaining that the inferential procedure changed.

## New generalized analyses

For GLM/GLMM/GAMLSS use the generalized API:

```r
result <- SK(
  model,
  which = "treatment",
  engine = "mvnorm",
  averaging.scale = "model",
  inference.scale = "model",
  display.scale = "response"
)
```

`glm` now has an explicit S3 method and does not fall through to `SK.lm`.

## Old interaction arguments

Legacy `fl1`, `fl2`, and `error` remain for historical pathways. New
model-based analyses should use `by` or `SK_interaction()`:

```r
SK(model, which = "treatment", by = "environment")

SK_interaction(model, ~ treatment * dose | environment,
               simple = "treatment")
```

## Scale migration

The earlier generalized prototype used `analysis.scale`. New code should use
`inference.scale`. More importantly, `averaging.scale` now controls whether
response transformation occurs before marginal averaging.

## Multiplicity

New analyses should explicitly decide whether a family adjustment is needed:

```r
family.scope = "analysis"
multiplicity = "sidak"
```

For multiple simple-effect analyses in one `SK_interaction()` call, use
`family.scope = "global"` when they belong to one reporting family.

## Plot migration

`SK_plot()` still returns an editable `ggplot`. New displays include:

```r
SK_plot(result, group.display = "letters")
SK_plot(result, group.display = "bands")
SK_plot(result, group.display = "brackets")
SK_plot(result, group.display = "none")
```

## Citation

For research using legacy code or the original Scott-Knott methodology, cite the
original package article in addition to `ScottKnottX`. Use:

```r
citation("ScottKnottX")
```
