# Verified references and software metadata

Verification date: **2026-08-16**.

This file records the metadata audit used for the generalized Scott-Knott
vignettes. Journal metadata were checked against at least two independent
records whenever a second authoritative/curated source was available. Software
versions were checked against the CRAN package pages on the verification date.

## Scholarly references

| Reference | DOI | Verification A | Verification B | Status |
|---|---|---|---|---|
| Scott & Knott (1974), *Biometrics* 30(3):507-512 | 10.2307/2529204 | DOI/JSTOR metadata | ScottKnott package article/reference list | Verified |
| Jelihovschi, Faria & Allaman (2014), *Trends in Computational and Applied Mathematics* 15(1):3-17 | 10.5540/tema.2014.015.01.0003 | Journal article page | Journal CSL citation metadata | Verified |
| Conrado et al. (2017), *Crop Breeding and Applied Biotechnology* 17(1):1-9 | 10.1590/1984-70332017v17n1a1 | Article/DOI metadata | SciELO-indexed citation metadata | Verified |
| Searle, Speed & Milliken (1980), *The American Statistician* 34(4):216-221 | 10.1080/00031305.1980.10483031 | Taylor & Francis article metadata | CiNii/Crossref-derived metadata | Verified |
| Nelder & Wedderburn (1972), JRSS A 135(3):370-384 | 10.2307/2344614 | Oxford Academic article page | Oxford Academic issue metadata | Verified |
| Bates et al. (2015), *Journal of Statistical Software* 67(1):1-48 | 10.18637/jss.v067.i01 | JSS article page | JSS citation metadata | Verified |
| Brooks et al. (2017), *The R Journal* 9(2):378-400 | 10.32614/RJ-2017-066 | R Journal article page | R Journal issue/BibTeX metadata | Verified |
| Rigby & Stasinopoulos (2005), JRSS C 54(3):507-554 | 10.1111/j.1467-9876.2005.00510.x | Oxford Academic article page | Oxford Academic issue metadata | Verified |
| Stasinopoulos & Rigby (2007), *Journal of Statistical Software* 23(7):1-46 | 10.18637/jss.v023.i07 | JSS article page | JSS CSL citation metadata | Verified |
| Hothorn, Bretz & Westfall (2008), *Biometrical Journal* 50(3):346-363 | 10.1002/bimj.200810425 | Wiley article page | PubMed metadata | Verified |
| Piepho (2004), *Journal of Computational and Graphical Statistics* 13(2):456-466 | 10.1198/1061860043515 | Publisher DOI metadata | Indexed bibliographic metadata | Verified |
| Kenward & Roger (1997), *Biometrics* 53(3):983-997 | 10.2307/2533558 | PubMed journal record | JSTOR/DOI record | Verified |
| Satterthwaite (1946), *Biometrics Bulletin* 2(6):110-114 | 10.2307/3002019 | PubMed journal record | JSTOR/DOI record | Verified |
| Davison & Hinkley (1997), *Bootstrap Methods and Their Application* | 10.1017/CBO9780511802843 | Cambridge University Press book record | OpenAIRE bibliographic record | Verified |
| Westfall & Young (1993), *Resampling-Based Multiple Testing* | ISBN 9780471557616 | Wiley book record | independent bibliographic review record | Verified |

## Software snapshot used by the documentation

| Package | CRAN version | CRAN publication date | CRAN DOI | Relevance |
|---|---:|---|---|---|
| ScottKnott | 1.4-0 | 2026-05-24 | 10.32614/CRAN.package.ScottKnott | Official upstream base |
| emmeans | 2.0.4 | 2026-07-15 | 10.32614/CRAN.package.emmeans | EMM/reference-grid and model adapters |
| lme4 | 2.0-6 | 2026-07-16 | 10.32614/CRAN.package.lme4 | LMM/GLMM classes |
| glmmTMB | 1.1.14 | 2026-01-15 | 10.32614/CRAN.package.glmmTMB | Multi-component GLMMs, zero inflation |
| gamlss | 5.5-0 | 2025-08-19 | 10.32614/CRAN.package.gamlss | Distributional regression |

The `emmeans` documentation website displayed development documentation labelled
2.0.5 during this audit. The vignettes deliberately cite **CRAN 2.0.4** as the
installed-release snapshot and use the website only to interpret current model,
transformation and interaction semantics.

## Metadata files

The same verified scholarly records, including the small-sample and resampling references used by ScottKnottX, are distributed as:

- `vignettes/references.bib`
- `inst/references/ScottKnott-generalized.bib`
- `inst/references/ScottKnott-generalized.ris`

Before any public release, run a fresh DOI/CRAN metadata audit because software
versions and online metadata can change.

## Phase A-C references added for 0.2.0.9000

The following records were added for the GEE, beta-regression, ordinal and GAM
extensions. The publication metadata were cross-checked against publisher or
journal records and an independent bibliographic/indexed record where available.

| Reference | DOI | Verification A | Verification B | Status |
|---|---|---|---|---|
| Liang & Zeger (1986), *Biometrika* 73(1):13-22 | 10.1093/biomet/73.1.13 | Oxford Academic article/issue metadata | CiNii/Crossref-derived metadata | Verified |
| Højsgaard, Halekoh & Yan (2005), *Journal of Statistical Software* 15(2):1-11 | 10.18637/jss.v015.i02 | JSS article page | JSS CSL citation record | Verified |
| Cribari-Neto & Zeileis (2010), *Journal of Statistical Software* 34(2):1-24 | 10.18637/jss.v034.i02 | JSS citation metadata | RePEc/JSS record | Verified |
| Kosmidis & Zeileis (2026), *JRSS Series C* 75(1):139-157 | 10.1093/jrsssc/qlaf039 | Oxford Academic volume/issue metadata | Author publication/BibTeX record | Verified |
| McCullagh (1980), *JRSS Series B* 42(2):109-127 | 10.1111/j.2517-6161.1980.tb01109.x | Oxford Academic article metadata | Oxford Academic issue metadata | Verified |
| Wood (2017), *Generalized Additive Models: An Introduction with R*, 2nd ed. | 10.1201/9781315370279 | Taylor & Francis DOI record | Crossref-derived/CiNii metadata | Verified |
| Wood (2020), *TEST* 29:307-339 | 10.1007/s11749-020-00711-5 | Springer DOI metadata | University of Edinburgh research record | Verified |

### Additional software snapshot

| Package | CRAN version | CRAN publication date | CRAN DOI | Extension role |
|---|---:|---|---|---|
| geepack | 1.3.13 | 2025-10-14 | 10.32614/CRAN.package.geepack | `geeglm` GEE adapter |
| betareg | 3.2-5 | 2026-07-12 | 10.32614/CRAN.package.betareg | Classical and extended-support beta regression |
| ordinal | 2026.7-26 | 2026-07-27 | 10.32614/CRAN.package.ordinal | `clm` and `clmm` ordinal adapters |
| mgcv | 1.9-4 | 2025-11-07 | 10.32614/CRAN.package.mgcv | Factor EMMs adjusted by GAM smooths |

The current `emmeans` model-support documentation was also checked during this
phase. It documents `geeglm` covariance-selection methods, `betareg` modes,
`clm`/`clmm` ordinal modes, and `mgcv::gam` covariance/component arguments used
by the adapters. Website development documentation was labelled 2.0.5 during
the audit; the package bibliography retains the separately verified CRAN
release snapshot where appropriate.
