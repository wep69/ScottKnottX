## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")

## ----glmmTMB-components, eval=FALSE-------------------------------------------
# library(glmmTMB)
# 
# fit <- glmmTMB(
#   insects ~ treatment + (1 | block),
#   ziformula = ~ treatment,
#   family = nbinom2,
#   data = trial
# )
# 
# sk_cond <- SK(fit, which = "treatment", component = "cond")
# sk_zi   <- SK(fit, which = "treatment", component = "zi")
# sk_resp <- SK(fit, which = "treatment", component = "response")

## ----gamlss-parameters, eval=FALSE--------------------------------------------
# library(gamlss)
# 
# fit_ga <- gamlss(
#   yield ~ treatment,
#   sigma.formula = ~ treatment,
#   family = GA,
#   data = trial,
#   trace = FALSE
# )
# 
# sk_mu <- SK(fit_ga, which = "treatment", what = "mu", target = "parameter")
# sk_sigma <- SK(fit_ga, which = "treatment", what = "sigma", target = "parameter")

## ----gamlss-targets, eval=FALSE-----------------------------------------------
# sk_mean <- SK(fit_ga, which = "treatment", target = "mean")
# sk_med  <- SK(fit_ga, which = "treatment", target = "median")
# sk_q90  <- SK(fit_ga, which = "treatment", target = "quantile",
#                target.prob = 0.90)
# sk_var  <- SK(fit_ga, which = "treatment", target = "variance")
# sk_exc  <- SK(fit_ga, which = "treatment", target = "exceedance",
#                threshold = 100)

## ----gamlss-metadata, eval=FALSE----------------------------------------------
# sk_q90$estimand$functional.definition
# sk_q90$estimand$covariance.approximation
# sk_q90$estimand$gamlss.family
# sk_q90$estimand$target.prob

## ----dist-preflight, eval=FALSE-----------------------------------------------
# SK_preflight(fit)
# SK_preflight(fit_ga)

## ----target-plots, eval=FALSE-------------------------------------------------
# SK_plot(sk_resp, group.display = "letters",
#         ylab = "Expected insect count")
# SK_plot(sk_zi, group.display = "bands",
#         ylab = "Zero-inflation component")
# SK_plot(sk_q90, group.display = "brackets",
#         ylab = "Estimated 90th percentile")

