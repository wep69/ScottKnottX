## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(collapse = TRUE, comment = "#>")

## ----simple-one, eval=FALSE---------------------------------------------------
# z <- SK_interaction(
#   fit,
#   ~ cultivar * salinity,
#   simple = "cultivar"
# )

## ----conditioned, eval=FALSE--------------------------------------------------
# z <- SK_interaction(
#   fit,
#   ~ cultivar * salinity | environment,
#   simple = "cultivar"
# )

## ----each, eval=FALSE---------------------------------------------------------
# z_each <- SK_interaction(
#   fit,
#   ~ cultivar * salinity * environment,
#   simple = "each"
# )

## ----simple-list, eval=FALSE--------------------------------------------------
# z_list <- SK_interaction(
#   fit,
#   ~ cultivar * salinity | environment,
#   simple = list(
#     cultivar = "cultivar",
#     salinity = "salinity",
#     cells = c("cultivar", "salinity")
#   )
# )

## ----global, eval=FALSE-------------------------------------------------------
# z_global <- SK_interaction(
#   fit,
#   ~ cultivar * salinity | environment,
#   simple = list(cultivar = "cultivar",
#                 salinity = "salinity",
#                 cells = c("cultivar", "salinity")),
#   family.scope = "global",
#   multiplicity = "sidak",
#   engine = "mvnorm",
#   seed = 2026
# )
# 
# z_global$global.family.size

## ----editable, eval=FALSE-----------------------------------------------------
# p <- SK_plot(z, analysis = 1, group.display = "letters")
# 
# p +
#   ggplot2::labs(x = "Salinity", y = "Expected response") +
#   ggplot2::theme(legend.position = "bottom")

## ----letters, eval=FALSE------------------------------------------------------
# SK_plot(sk, group.display = "letters")

## ----bands, eval=FALSE--------------------------------------------------------
# SK_plot(sk, group.display = "bands", group.legend = TRUE)

## ----brackets, eval=FALSE-----------------------------------------------------
# SK_plot(sk, group.display = "brackets")

## ----none, eval=FALSE---------------------------------------------------------
# SK_plot(sk, group.display = "none")

## ----save, eval=FALSE---------------------------------------------------------
# SK_save_plot(p, "figure.pdf", width = 7, height = 5)
# SK_save_plot(p, "figure.svg", width = 7, height = 5)
# SK_save_plot(p, "figure.tiff", width = 7, height = 5, dpi = 600)

