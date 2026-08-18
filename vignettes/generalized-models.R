## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")

## ----glm-example, eval=FALSE--------------------------------------------------
# library(ScottKnottX)
# 
# set.seed(101)
# d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:20)
# d$y <- rpois(nrow(d), c(3, 3.2, 6.5, 9, 13)[d$trt])
# m <- glm(y ~ trt, family = poisson(), data = d)
# 
# sk <- SK(
#   m,
#   which = "trt",
#   engine = "mvnorm",
#   averaging.scale = "model",
#   inference.scale = "model",
#   display.scale = "response",
#   family.scope = "analysis",
#   multiplicity = "sidak",
#   mc.control = list(min.B = 999, max.B = 19999,
#                     batch = 1000, target.mcse = 0.002),
#   seed = 101
# )
# 
# SK_table(sk)
# SK_diagnostics(sk)

## ----bootstrap-example, eval=FALSE--------------------------------------------
# sk_boot <- SK(
#   m,
#   which = "trt",
#   engine = "bootstrap",
#   averaging.scale = "model",
#   inference.scale = "model",
#   mc.control = list(min.B = 499, max.B = 9999,
#                     batch = 250, target.mcse = 0.003),
#   seed = 2026
# )

## ----lmer-example, eval=FALSE-------------------------------------------------
# library(lme4)
# m_lmm <- lmer(yield ~ cultivar + (1 | block), data = trial)
# 
# sk_kr <- SK(m_lmm, which = "cultivar", engine = "mvnorm",
#             df.method = "kenward-roger")
# sk_sa <- SK(m_lmm, which = "cultivar", engine = "mvnorm",
#             df.method = "satterthwaite")

## ----sensitivity-lmm, eval=FALSE----------------------------------------------
# sens_lmm <- SK_sensitivity(
#   m_lmm,
#   which = "cultivar",
#   methods = c("kenward-roger", "satterthwaite", "asymptotic")
# )
# sens_lmm

## ----sensitivity-glmm, eval=FALSE---------------------------------------------
# m_glmm <- glmer(count ~ treatment + (1 | block), poisson(), data = insects)
# 
# sens_glmm <- SK_sensitivity(
#   m_glmm,
#   which = "treatment",
#   methods = c("mvnorm", "bootstrap"),
#   mc.control = list(min.B = 999, max.B = 19999,
#                     target.mcse = 0.002)
# )

## ----practical-effect, eval=FALSE---------------------------------------------
# sk_practical <- SK(
#   m,
#   which = "trt",
#   criterion = "both",
#   min.effect = 0.10,
#   effect.scale = "relative",
#   inference.scale = "response",
#   averaging.scale = "response"
# )

## ----preflight, eval=FALSE----------------------------------------------------
# pf <- SK_preflight(m_glmm, simulate = TRUE, nsim = 500)
# pf

## ----legacy, eval=FALSE-------------------------------------------------------
# m_lm <- lm(yield ~ treatment + block, data = trial)
# sk_old <- SK(m_lm, which = "treatment", engine = "legacy")

