## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")

## ----model-average, eval=FALSE------------------------------------------------
# sk_model <- SK(
#   fit,
#   which = "cultivar",
#   averaging.scale = "model",
#   inference.scale = "model",
#   display.scale = "response"
# )

## ----response-average, eval=FALSE---------------------------------------------
# sk_response <- SK(
#   fit,
#   which = "cultivar",
#   averaging.scale = "response",
#   inference.scale = "response",
#   display.scale = "response"
# )

## ----weights, eval=FALSE------------------------------------------------------
# sk_equal <- SK(fit, which = "treatment", weights = "equal")
# sk_prop  <- SK(fit, which = "treatment", weights = "proportional")

## ----conditioning, eval=FALSE-------------------------------------------------
# sk_env <- SK(fit, which = "treatment", by = "environment")
# 
# sk_25 <- SK(
#   fit,
#   which = "treatment",
#   at = list(temperature = 25, soil_water = 0.70)
# )

## ----estimand-record, eval=FALSE----------------------------------------------
# sk$estimand$averaging.scale
# sk$estimand$inference.scale
# sk$estimand$display.scale
# sk$estimand$weights
# sk$estimand$at
# sk$estimand$reference.grid$grid.variables
# sk$estimand$reference.grid$grid
# sk$estimand$reference.grid$levels
# sk$estimand$reference.grid$transformation
# sk$estimand$reference.grid$emmeans.version

## ----effect-threshold, eval=FALSE---------------------------------------------
# sk <- SK(
#   fit,
#   which = "treatment",
#   averaging.scale = "response",
#   inference.scale = "response",
#   criterion = "both",
#   min.effect = 0.05,
#   effect.scale = "absolute"
# )

