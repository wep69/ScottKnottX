## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")

## ----family-scope, eval=FALSE-------------------------------------------------
# sk <- SK(
#   fit,
#   which = "treatment",
#   family.scope = "analysis",
#   multiplicity = "sidak"
# )

## ----global-list, eval=FALSE--------------------------------------------------
# z <- SK_interaction(
#   fit,
#   ~ treatment * dose | environment,
#   simple = list(treatment = "treatment",
#                 dose = "dose",
#                 cells = c("treatment", "dose")),
#   family.scope = "global",
#   multiplicity = "sidak"
# )

## ----adaptive-mc, eval=FALSE--------------------------------------------------
# sk <- SK(
#   fit,
#   which = "treatment",
#   engine = "mvnorm",
#   mc.control = list(
#     min.B = 999,
#     max.B = 99999,
#     batch = 1000,
#     target.mcse = 0.001
#   ),
#   seed = 2026
# )
# 
# SK_diagnostics(sk)$monte.carlo

## ----preflight, eval=FALSE----------------------------------------------------
# pf <- SK_preflight(fit, simulate = TRUE, nsim = 500)
# pf

## ----lmm-sens, eval=FALSE-----------------------------------------------------
# SK_sensitivity(
#   lmm,
#   which = "treatment",
#   methods = c("kenward-roger", "satterthwaite", "asymptotic")
# )

## ----glmm-sens, eval=FALSE----------------------------------------------------
# SK_sensitivity(
#   glmm,
#   which = "treatment",
#   methods = c("mvnorm", "bootstrap")
# )

