## Fase 4 (frente B): group displays x paineis, tema/paleta, exportacao,
## alt text e consistencia com SK_table(). Testes estaveis: sementes fixas,
## sem comparacao pixel a pixel e sem depender de antialiasing.
## Metadados de arquivo (PNG/TIFF/JPEG/PDF/SVG) sao lidos em R puro, sem
## depender de ferramentas externas (ImageMagick, poppler).

## ---- fixtures (uma vez por arquivo) --------------------------------------
set.seed(101)
d_means <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:12)
d_means$y <- rpois(nrow(d_means), c(3, 3.2, 6, 9, 9.2)[d_means$trt])
d_means$ylm <- rnorm(nrow(d_means), c(10, 11, 15, 20, 21)[d_means$trt], 2)

set.seed(102)
d_int <- expand.grid(A = factor(c("a1", "a2", "a3")), B = factor(c("b1", "b2")),
                     rep = 1:12)
d_int$y <- rpois(nrow(d_int), exp(0.3 + 0.5 * (d_int$A == "a2") + 0.9 * (d_int$A == "a3") +
                                    0.4 * (d_int$B == "b2") +
                                    0.5 * (d_int$A == "a3" & d_int$B == "b2")))
set.seed(103)
d_fac <- expand.grid(A = factor(c("a1", "a2", "a3")), B = factor(c("b1", "b2")),
                     C = factor(c("c1", "c2")), rep = 1:12)
d_fac$y <- rpois(nrow(d_fac), exp(0.3 + 0.5 * (d_fac$A == "a2") + 0.9 * (d_fac$A == "a3") +
                                    0.4 * (d_fac$B == "b2") + 0.3 * (d_fac$C == "c2")))

sk_means <- SK(glm(y ~ trt, poisson(), data = d_means), which = "trt",
               engine = "mvnorm", B = 199, preflight = "none", seed = 11)
sk_legacy <- SK(lm(ylm ~ trt, data = d_means), which = "trt")
sk_trace <- SK(glm(y ~ A * B, poisson(), data = d_int), which = "A*B",
               engine = "mvnorm", B = 199, preflight = "none", seed = 11)
m_fac <- glm(y ~ A * B * C, poisson(), data = d_fac)
sk_facet <- SK_interaction(m_fac, ~ A * B | C,
                           simple = list(A = "A", B = "B", AB = c("A", "B")),
                           engine = "mvnorm", B = 199, preflight = "none", seed = 11)

## ---- helpers ---------------------------------------------------------------
.sk_geoms <- function(p) vapply(p$layers, function(l) class(l$geom)[1], character(1))
.sk_layer_data <- function(p, geom) {
  gb <- ggplot2::ggplot_build(p)
  idx <- which(.sk_geoms(p) == geom)
  if (!length(idx)) return(NULL)
  gb$data[[idx[1L]]]
}
.sk_has_geom <- function(p, geom) geom %in% .sk_geoms(p)

## PNG: IHDR (dimensoes) e pHYs (dpi). Leitura em R puro.
.sk_png_info <- function(f) {
  con <- file(f, "rb"); on.exit(close(con))
  sig <- readBin(con, "raw", 8)
  if (!identical(as.integer(sig), c(137L, 80L, 78L, 71L, 13L, 10L, 26L, 10L)))
    stop("not a PNG file")
  w <- h <- dpi <- NA
  repeat {
    len <- readBin(con, "integer", 1, size = 4, endian = "big")
    typ <- rawToChar(readBin(con, "raw", 4))
    if (typ == "IHDR") {
      w <- readBin(con, "integer", 1, size = 4, endian = "big")
      h <- readBin(con, "integer", 1, size = 4, endian = "big")
      seek(con, len - 8L + 4L, origin = "current")
    } else if (typ == "pHYs") {
      x <- readBin(con, "integer", 1, size = 4, endian = "big")
      readBin(con, "integer", 1, size = 4, endian = "big")
      unit <- readBin(con, "integer", 1, size = 1)
      dpi <- if (unit == 1L) round(x / 39.3701) else NA_real_
      seek(con, 4L, origin = "current")
    } else if (typ == "IEND" || len <= 0) break
    else seek(con, len + 4L, origin = "current")
  }
  c(width = w, height = h, dpi = dpi)
}

## TIFF: tags ImageWidth(256), ImageLength(257), XResolution(282).
.sk_tiff_info <- function(f) {
  con <- file(f, "rb"); on.exit(close(con))
  bom <- rawToChar(readBin(con, "raw", 2))
  endian <- if (bom == "II") "little" else "big"
  readBin(con, "integer", 1, size = 2, endian = endian)
  off <- readBin(con, "integer", 1, size = 4, endian = endian)
  seek(con, off, origin = "start")
  n <- readBin(con, "integer", 1, size = 2, endian = endian)
  out <- list(width = NA, height = NA, dpi = NA)
  for (i in seq_len(n)) {
    tag <- readBin(con, "integer", 1, size = 2, endian = endian)
    typ <- readBin(con, "integer", 1, size = 2, endian = endian)
    cnt <- readBin(con, "integer", 1, size = 4, endian = endian)
    valb <- readBin(con, "raw", 4)
    sz <- c(`1` = 1, `2` = 1, `3` = 2, `4` = 4, `5` = 8, `11` = 4, `12` = 8)[as.character(typ)]
    if (is.na(sz)) sz <- 1
    if (sz * cnt <= 4) {
      vals <- readBin(valb, if (typ %in% c(3L, 4L)) "integer" else "numeric",
                      cnt, size = if (typ == 3L) 2L else if (typ == 4L) 4L else 1L,
                      endian = endian)
    } else {
      at <- readBin(valb, "integer", 1, size = 4, endian = endian)
      cur <- seek(con); seek(con, at, origin = "start")
      if (typ == 5L) {
        num <- readBin(con, "integer", 1, size = 4, endian = endian)
        den <- readBin(con, "integer", 1, size = 4, endian = endian)
        vals <- num / den
      } else vals <- readBin(con, "integer", cnt, size = if (typ == 3L) 2L else 4L, endian = endian)
      seek(con, cur, origin = "start")
    }
    if (tag == 256L) out$width <- vals[1]
    if (tag == 257L) out$height <- vals[1]
    if (tag == 282L) out$dpi <- vals[1]
  }
  out
}

## JPEG: dimensoes no marcador SOF. O device jpeg do R nao grava dpi
## (sem segmento JFIF), por isso aqui so se verificam as dimensoes.
.sk_jpeg_dims <- function(f) {
  con <- file(f, "rb"); on.exit(close(con))
  b <- readBin(con, "raw", 2)
  if (!identical(as.integer(b), c(255L, 216L))) stop("not a JPEG file")
  repeat {
    m0 <- readBin(con, "integer", 1, size = 1, signed = FALSE)
    if (length(m0) == 0 || m0 != 255L) break
    m <- readBin(con, "integer", 1, size = 1, signed = FALSE)
    if (m == 217L) break
    len <- readBin(con, "integer", 1, size = 2, endian = "big")
    if (m >= 192L && m <= 207L && !(m %in% c(196L, 200L, 204L))) {
      readBin(con, "integer", 1, size = 1)
      h <- readBin(con, "integer", 1, size = 2, endian = "big")
      w <- readBin(con, "integer", 1, size = 2, endian = "big")
      return(c(width = w, height = h))
    }
    seek(con, len - 2, origin = "current")
  }
  c(width = NA, height = NA)
}

## Byte-level substring search in a raw file (PDF streams contain nul
## bytes, so rawToChar() on the whole file fails).
.sk_raw_contains <- function(f, pattern) {
  raw <- readBin(f, "raw", file.info(f)$size)
  pat <- charToRaw(pattern)
  n <- length(raw); m <- length(pat)
  if (m > n) return(FALSE)
  for (i in seq_len(n - m + 1L))
    if (identical(raw[i:(i + m - 1L)], pat)) return(TRUE)
  FALSE
}

.sk_pdf_ok <- function(f) {
  raw <- readBin(f, "raw", min(file.info(f)$size, 8))
  identical(rawToChar(raw[1:5]), "%PDF-") && .sk_raw_contains(f, "/MediaBox [0 0 504 360]")
}

## ---- group.display x painel -------------------------------------------------
test_that("means panel: every group.display builds without warning and with the expected layers", {
  skip_if_not_installed("ggplot2")
  for (gd in c("letters", "bands", "brackets", "none")) {
    p <- expect_no_warning(SK_plot(sk_means, group.display = gd, show.data = "no"))
    expect_s3_class(p, "ggplot")
    expect_true(.sk_has_geom(p, "GeomErrorbar"), info = gd)
    expect_true(.sk_has_geom(p, "GeomPoint"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomText"), gd %in% c("letters", "brackets"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomTile"), gd == "bands", info = gd)
    expect_identical(.sk_has_geom(p, "GeomSegment"), gd == "brackets", info = gd)
    if (gd == "brackets") {
      seg <- .sk_layer_data(p, "GeomSegment")
      expect_equal(nrow(seg), 3L) # 3 grupos -> 3 colchetes horizontais
      expect_true(all(c("x", "xend", "y", "yend") %in% names(seg)))
    }
    if (gd == "bands") {
      tile <- .sk_layer_data(p, "GeomTile")
      expect_true(all(tile$fill %in% c("#0072B2", "#E69F00", "#009E73")))
    }
  }
})

test_that("interaction trace panel: every group.display builds without warning and with the expected layers", {
  skip_if_not_installed("ggplot2")
  for (gd in c("letters", "bands", "brackets", "none")) {
    p <- expect_no_warning(SK_plot(sk_trace, group.display = gd, show.data = "no"))
    expect_s3_class(p, "ggplot")
    expect_true(.sk_has_geom(p, "GeomPoint"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomText"), gd %in% c("letters", "brackets"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomTile"), gd == "bands", info = gd)
    expect_identical(.sk_has_geom(p, "GeomSegment"), gd == "brackets", info = gd)
    if (gd == "bands") {
      tile <- .sk_layer_data(p, "GeomTile")
      expect_equal(nrow(tile), 6L) # 3 niveis de A x 2 tracos
    }
    if (gd == "brackets") {
      seg <- .sk_layer_data(p, "GeomSegment")
      # b1: grupos a, b (2 colchetes); b2: grupos a, b, c (3 colchetes)
      expect_equal(nrow(seg), 5L)
    }
  }
})

test_that("faceted panel: every group.display builds without warning and with the expected layers", {
  skip_if_not_installed("ggplot2")
  for (gd in c("letters", "bands", "brackets", "none")) {
    p <- expect_no_warning(SK_plot(sk_facet, analysis = 1, group.display = gd, show.data = "no"))
    expect_s3_class(p, "ggplot")
    expect_true(inherits(p$facet, "FacetWrap"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomText"), gd %in% c("letters", "brackets"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomTile"), gd == "bands", info = gd)
    expect_identical(.sk_has_geom(p, "GeomSegment"), gd == "brackets", info = gd)
    if (gd == "brackets") {
      seg <- .sk_layer_data(p, "GeomSegment")
      # 4 paineis (C x B): 3 + 2 + 3 + 3 colchetes (um por grupo x painel)
      expect_equal(nrow(seg), 11L)
    }
  }
})

test_that("legacy SK object: every group.display builds without warning", {
  skip_if_not_installed("ggplot2")
  for (gd in c("letters", "bands", "brackets", "none")) {
    p <- expect_no_warning(SK_plot(sk_legacy, group.display = gd, show.data = "no"))
    expect_s3_class(p, "ggplot")
    expect_identical(.sk_has_geom(p, "GeomText"), gd %in% c("letters", "brackets"), info = gd)
    expect_identical(.sk_has_geom(p, "GeomTile"), gd == "bands", info = gd)
    expect_identical(.sk_has_geom(p, "GeomSegment"), gd == "brackets", info = gd)
  }
})

test_that("raw overlay adds a jitter/point layer on the means panel", {
  skip_if_not_installed("ggplot2")
  p <- SK_plot(sk_means, group.display = "letters", show.data = "yes")
  expect_true(sum(.sk_geoms(p) == "GeomPoint") >= 2L)
})

## ---- tema e paleta -----------------------------------------------------------
test_that("theme_sk_publication: base size, bold titles, y-only grid", {
  skip_if_not_installed("ggplot2")
  th <- theme_sk_publication()
  expect_equal(th$text$size, 11)
  expect_equal(th$axis.title$face, "bold")
  expect_true(inherits(th$panel.grid.major.x, "element_blank"))
  expect_false(inherits(th$panel.grid.major.y, "element_blank"))
  p <- SK_plot(sk_means, group.display = "letters", show.data = "no")
  expect_equal(p$theme$axis.title$face, "bold")
})

test_that("Okabe-Ito palette is used for traces and bands", {
  skip_if_not_installed("ggplot2")
  p <- SK_plot(sk_trace, group.display = "letters", show.data = "no")
  pt <- .sk_layer_data(p, "GeomPoint")
  expect_true("#0072B2" %in% unique(pt$colour))
  expect_true("#E69F00" %in% unique(pt$colour))
  pb <- SK_plot(sk_means, group.display = "bands", show.data = "no")
  tile <- .sk_layer_data(pb, "GeomTile")
  expect_true("#0072B2" %in% unique(tile$fill))
  expect_true(all(unique(tile$fill) %in%
    c("#0072B2", "#E69F00", "#009E73", "#D55E00", "#CC79A7", "#56B4E9", "#F0E442", "#000000")))
})

## ---- exportacao --------------------------------------------------------------
test_that("SK_save_plot writes raster formats with exact dimensions and dpi", {
  skip_if_not_installed("ggplot2")
  p <- SK_plot(sk_means, group.display = "letters", show.data = "no")
  d <- tempdir()
  f300 <- file.path(d, "b300.png"); f600 <- file.path(d, "b600.png")
  expect_invisible(SK_save_plot(p, f300, dpi = 300))
  expect_invisible(SK_save_plot(p, f600, dpi = 600))
  expect_true(file.exists(f300) && file.info(f300)$size > 0)
  expect_equal(unname(.sk_png_info(f300)), c(2100, 1500, 300))
  expect_equal(unname(.sk_png_info(f600)), c(4200, 3000, 600))
  t600 <- file.path(d, "b600.tiff")
  SK_save_plot(p, t600, dpi = 600, compression = "lzw")
  ti <- .sk_tiff_info(t600)
  expect_equal(unname(c(ti$width, ti$height)), c(4200, 3000))
  expect_equal(ti$dpi, 600)
  t300 <- file.path(d, "b300.tiff")
  SK_save_plot(p, t300, dpi = 300)
  expect_equal(.sk_tiff_info(t300)$dpi, 300)
  j300 <- file.path(d, "b300.jpg")
  SK_save_plot(p, j300, dpi = 300)
  expect_equal(unname(.sk_jpeg_dims(j300)), c(2100, 1500))
  ## 7 x 5 pol a 600 dpi: 4200 x 3000 px sem estourar (completa e confere)
  big <- file.path(d, "b600-7x5.png")
  SK_save_plot(p, big, width = 7, height = 5, dpi = 600)
  expect_equal(unname(.sk_png_info(big)[1:2]), c(4200, 3000))
  ## coluna unica 3.5 x 2.5 pol a 600 dpi
  col <- file.path(d, "b-col.png")
  SK_save_plot(p, col, width = 3.5, height = 2.5, dpi = 600)
  expect_equal(unname(.sk_png_info(col)[1:2]), c(2100, 1500))
  expect_equal(unname(.sk_png_info(col)[3]), 600)
})

test_that("SK_save_plot writes vector PDF/SVG at the requested size", {
  skip_if_not_installed("ggplot2")
  p <- SK_plot(sk_means, group.display = "letters", show.data = "no")
  d <- tempdir()
  fpdf <- file.path(d, "b.pdf"); fsvg <- file.path(d, "b.svg")
  SK_save_plot(p, fpdf)
  SK_save_plot(p, fsvg)
  expect_true(file.exists(fpdf) && file.info(fpdf)$size > 0)
  expect_true(.sk_pdf_ok(fpdf)) # %PDF- e MediaBox 504 x 360 pt = 7 x 5 pol
  svg <- paste(readLines(fsvg, warn = FALSE), collapse = "\n")
  expect_true(grepl("<svg", svg, fixed = TRUE))
  expect_true(grepl("504.00pt", svg, fixed = TRUE))
  expect_true(grepl("360.00pt", svg, fixed = TRUE))
})

test_that("SK_save_plot rejects a non-ggplot object", {
  expect_error(SK_save_plot(list(), tempfile(fileext = ".png")),
               "'plot' must be a ggplot object")
})

## ---- alt text -----------------------------------------------------------------
test_that("alt text is non-empty, mentions groups and estimates, and survives '+'", {
  skip_if_not_installed("ggplot2")
  p <- SK_plot(sk_means, group.display = "letters", show.data = "no")
  alt <- SK_plot_alt_text(p)
  expect_true(is.character(alt) && nzchar(alt))
  expect_true(grepl("Scott-Knott", alt))
  expect_true(grepl("3 Scott-Knott groups", alt))
  expect_true(grepl("95% CI", alt))
  expect_true(grepl("D: 9.08", alt, fixed = TRUE))
  expect_true(grepl("group a", alt))
  expect_identical(p$labels$alt, alt)
  expect_identical(attr(p, "sk_alt_text"), alt)
  p2 <- p + ggplot2::labs(title = "Extra title")
  expect_identical(SK_plot_alt_text(p2), alt)
})

test_that("alt text spells out trace levels and facet panels", {
  skip_if_not_installed("ggplot2")
  p_tr <- SK_plot(sk_trace, group.display = "brackets", show.data = "no")
  expect_true(grepl("Within B = b1", SK_plot_alt_text(p_tr), fixed = TRUE))
  expect_true(grepl("Within B = b2", SK_plot_alt_text(p_tr), fixed = TRUE))
  p_fa <- SK_plot(sk_facet, analysis = 1, group.display = "bands", show.data = "no")
  expect_true(grepl("Within C = c1, B = b1", SK_plot_alt_text(p_fa), fixed = TRUE))
  expect_true(grepl("Within C = c2, B = b2", SK_plot_alt_text(p_fa), fixed = TRUE))
  p_leg <- SK_plot(sk_legacy, group.display = "letters", show.data = "no")
  expect_true(grepl("group a", SK_plot_alt_text(p_leg)))
  expect_true(grepl("E: 20.6", SK_plot_alt_text(p_leg), fixed = TRUE))
})

test_that("alt text for analysis='all' returns one string per analysis", {
  skip_if_not_installed("ggplot2")
  ps <- SK_plot(sk_facet, analysis = "all", group.display = "letters", show.data = "no")
  expect_true(is.list(ps) && length(ps) == 3L)
  alts <- SK_plot_alt_text(ps)
  expect_true(is.list(alts) && length(alts) == length(ps))
  expect_true(all(vapply(alts, function(a) is.character(a) && nzchar(a), logical(1))))
})

test_that("SK_plot_alt_text returns NULL for a plot without alt text", {
  skip_if_not_installed("ggplot2")
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg, wt)) + ggplot2::geom_point()
  expect_null(SK_plot_alt_text(p))
  expect_error(SK_plot_alt_text(42), "'plot' must be a ggplot object")
})

test_that("SK_save_plot writes the .alt.txt sidecar with the same text", {
  skip_if_not_installed("ggplot2")
  p <- SK_plot(sk_means, group.display = "letters", show.data = "no")
  d <- tempdir()
  f <- file.path(d, "b-alt.png")
  SK_save_plot(p, f, dpi = 300)
  side <- file.path(d, "b-alt.alt.txt")
  expect_true(file.exists(side))
  expect_identical(readLines(side, warn = FALSE), SK_plot_alt_text(p))
  f2 <- file.path(d, "b-noalt.png")
  SK_save_plot(p, f2, dpi = 300, alt.text = FALSE)
  expect_false(file.exists(file.path(d, "b-noalt.alt.txt")))
  ## ggplot sem alt text: nao cria sidecar nem quebra
  pp <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg, wt)) + ggplot2::geom_point()
  f3 <- file.path(d, "b-plain.png")
  SK_save_plot(pp, f3, dpi = 300)
  expect_false(file.exists(file.path(d, "b-plain.alt.txt")))
})

## ---- SK_table como versao textual ----------------------------------------------
test_that("SK_table is consistent with the means plot", {
  skip_if_not_installed("ggplot2")
  tab <- SK_table(sk_means)
  expect_true(all(c("trt", "rate", "SE", "Group") %in% names(tab)))
  expect_equal(nrow(tab), 5L)
  p <- SK_plot(sk_means, group.display = "letters", show.data = "no")
  pt <- .sk_layer_data(p, "GeomPoint")
  expect_equal(sort(pt$y, decreasing = TRUE), sort(tab$rate, decreasing = TRUE),
               tolerance = 1e-6)
  tx <- .sk_layer_data(p, "GeomText")
  expect_equal(tx$label, as.character(tab$Group))
})

test_that("SK_table covers interaction and faceted analyses", {
  tab_int <- SK_table(sk_trace)
  expect_true(is.data.frame(tab_int))
  expect_true(all(c("A", "B", "rate", "Group") %in% names(tab_int)))
  expect_equal(nrow(tab_int), 6L)
  tab_fac <- SK_table(sk_facet$analyses[[1]])
  expect_true(all(c("A", "C", "B", "rate", "Group") %in% names(tab_fac)))
  expect_equal(nrow(tab_fac), 12L)
  tab_list <- SK_table(sk_facet)
  expect_true(is.list(tab_list) && length(tab_list) == 3L)
  expect_true(all(vapply(tab_list, is.data.frame, logical(1))))
})

test_that("legacy SK_table gives means and letters but no intervals (documented gap)", {
  tab <- SK_table(sk_legacy)
  expect_true("Means" %in% names(tab))
  expect_true(any(grepl("^G[0-9]+$", names(tab)))) # colunas de letras
  expect_false("SE" %in% names(tab))
  expect_false(any(grepl("LCL|UCL|lower|upper", names(tab), ignore.case = TRUE)))
  p <- SK_plot(sk_legacy, group.display = "letters", show.data = "no")
  tx <- .sk_layer_data(p, "GeomText")
  expect_equal(sort(unique(tx$label)), c("a", "b", "c"))
})
