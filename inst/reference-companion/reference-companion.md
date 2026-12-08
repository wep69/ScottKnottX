# ScottKnottX 0.3.0 — Reference Companion

Verified references, organized by theme. Version 0.3.0 — Fase 6E, 2026-12-08.

## About this companion

This companion lists every reference in the ScottKnottX bibliography (`vignettes/references.bib`, 31 entries, byte-identical to `inst/references/ScottKnott-generalized.bib` and mirrored in `inst/references/ScottKnott-generalized.ris`), organized by theme. For each entry it gives the full citation with DOI or ISBN, where the reference is cited in the package (vignette numbers `v00`–`v14`), what it underpins in the package, and its verification status.

**Verification.** Every DOI was checked on 2026-12-08 against Crossref (https://api.crossref.org) and, for the nine CRAN package entries, against the CRAN Archive / crandb records for the cited version and publication date. 29 of the 30 DOIs were confirmed as recorded; one entry was corrected (see “Corrections made in Fase 6E”). One book (Westfall & Young 1993) has no DOI; its ISBN was verified and no DOI was invented for it. Four entries are background references, never cited in a vignette; they are kept deliberately and marked as such.

**Version snapshots.** The nine `@manual` entries cite specific CRAN versions as they stood at the August 2026 audit (`inst/REFERENCES_VERIFIED.md`). Newer releases exist for six of them (emmeans 2.0.5, lme4 2.1-0, glmmTMB 1.1.15.2, gamlss 5.5-5, betareg 3.2-6, mgcv 1.9-5, all confirmed on CRAN on 2026-12-08); the companion records the newer release next to the cited snapshot and does not silently update the snapshot, because the vignettes cite that version.

## 1. The Scott-Knott method and its R implementations

### **Thiago V. Conrado, Daniel F. Ferreira, Carlos A. Scapim, Wilson R. Maluf (2017).** *Adjusting the Scott-Knott Cluster Analyses for Unbalanced Designs*. *Crop Breeding and Applied Biotechnology* 17(1) 1–9. DOI: [10.1590/1984-70332017v17n1a1](https://doi.org/10.1590/1984-70332017v17n1a1)

- **Key:** `Conrado2017` — **Cited in:** v00
- **Underpins:** Adjustment of the Scott-Knott cluster analysis for unbalanced designs.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 17(1), pages 1-9 match.

### **Enio G. Jelihovschi, José Cláudio Faria, Ivan Bezerra Allaman (2014).** *ScottKnott: A Package for Performing the Scott-Knott Clustering Algorithm in R*. *Trends in Computational and Applied Mathematics* 15(1) 3–17. DOI: [10.5540/tema.2014.015.01.0003](https://doi.org/10.5540/tema.2014.015.01.0003)

- **Key:** `Jelihovschi2014` — **Cited in:** v00, v09
- **Underpins:** The ScottKnott R package: the implementation ScottKnottX derives from (legacy API, aov/aovlist methods) and the reference for the classical workflow.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref and on the journal site (tema.sbmac.org.br); authors, 15(1), pages 003-017 match.

### **A. J. Scott, M. Knott (1974).** *A Cluster Analysis Method for Grouping Means in the Analysis of Variance*. *Biometrics* 30(3) 507–512. DOI: [10.2307/2529204](https://doi.org/10.2307/2529204)

- **Key:** `ScottKnott1974` — **Cited in:** v00, v09, v10
- **Underpins:** The original Scott-Knott clustering algorithm: the split criterion and the letter-grouped partition that both the legacy engine and the generalized method implement.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, volume 30(3), pages 507-512 all match.

### **J. C. Faria, E. G. Jelihovschi, I. B. Allaman (2026).** *ScottKnott: The ScottKnott Clustering Algorithm*. R package. R package version 1.4-0; CRAN release 2026-05-24. DOI: [10.32614/CRAN.package.ScottKnott](https://doi.org/10.32614/CRAN.package.ScottKnott)

- **Key:** `ScottKnottCRAN2026` — **Cited in:** v09
- **Underpins:** Provenance: the upstream ScottKnott package, version 1.4-0 (CRAN 2026-05-24), from which ScottKnottX 0.3.0 derives. Cited in the state-of-the-art vignette.
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.ScottKnott resolves in Crossref; version 1.4-0 and publication date 2026-05-24 confirmed on CRAN (crandb, current release).

## 2. Estimated marginal means and the generalized engine

### **Russell V. Lenth, Julia Piaskowski (2026).** *emmeans: Estimated Marginal Means, aka Least-Squares Means*. R package. R package version 2.0.4; CRAN release 2026-07-15. DOI: [10.32614/CRAN.package.emmeans](https://doi.org/10.32614/CRAN.package.emmeans)

- **Key:** `emmeans2026` — **Cited in:** v00, v01, v02, v03, v04, v05, v06, v07, v09, v10
- **Underpins:** The emmeans engine behind SK(): estimated marginal means, reference grids, weights, conditioning (at), and the covariance matrix the partition is computed from. Version snapshot cited by the vignettes: 2.0.4 (CRAN 2026-07-15).
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.emmeans resolves in Crossref; version 2.0.4 and date 2026-07-15 confirmed in the CRAN Archive. A newer release (2.0.5, 2026-11-23) exists on CRAN; the vignettes deliberately cite the 2.0.4 snapshot.

### **S. R. Searle, F. M. Speed, G. A. Milliken (1980).** *Population Marginal Means in the Linear Model: An Alternative to Least Squares Means*. *The American Statistician* 34(4) 216–221. DOI: [10.1080/00031305.1980.10483031](https://doi.org/10.1080/00031305.1980.10483031)

- **Key:** `Searle1980` — **Cited in:** v00, v01, v09, v10
- **Underpins:** Population marginal means in the linear model: the estimand that the generalized engine partitions (SK() on glm/glmm and related methods).
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 34(4), pages 216-221 match.

## 3. Generalized linear and mixed models

### **J. A. Nelder, R. W. M. Wedderburn (1972).** *Generalized Linear Models*. *Journal of the Royal Statistical Society. Series A (General)* 135(3) 370–384. DOI: [10.2307/2344614](https://doi.org/10.2307/2344614)

- **Key:** `NelderWedderburn1972` — **Cited in:** not cited in any vignette (background reference)
- **Underpins:** Generalized linear models: the theory behind SK.glm() and SK.negbin(). Kept as a background reference for the GLM engine.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 135(3), pages 370-384 match.

### **Douglas Bates, Martin Mächler, Ben Bolker, Steve Walker (2015).** *Fitting Linear Mixed-Effects Models Using lme4*. *Journal of Statistical Software* 67(1) 1–48. DOI: [10.18637/jss.v067.i01](https://doi.org/10.18637/jss.v067.i01)

- **Key:** `Bates2015` — **Cited in:** not cited in any vignette (background reference)
- **Underpins:** Fitting linear mixed-effects models with lme4: the fitting engine behind SK.lmerMod() and SK.glmerMod(). Kept as a background reference.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 67(1), pages 1-48 match.

### **Douglas Bates, Martin Mächler, Ben Bolker, Steve Walker, et al. (2026).** *lme4: Linear Mixed-Effects Models using Eigen and S4*. R package. R package version 2.0-6; CRAN release 2026-07-16. DOI: [10.32614/CRAN.package.lme4](https://doi.org/10.32614/CRAN.package.lme4)

- **Key:** `lme4CRAN2026` — **Cited in:** not cited in any vignette (background reference)
- **Underpins:** The lme4 package snapshot (version 2.0-6, CRAN 2026-07-16) used by the linear and generalized linear mixed-model methods. Kept as a background reference.
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.lme4 resolves in Crossref; version 2.0-6 and date 2026-07-16 confirmed in the CRAN Archive. A newer release (2.1-0, 2026-10-23) exists on CRAN.

### **Mollie E. Brooks, Ben Bolker, Kasper Kristensen, et al. (2026).** *glmmTMB: Generalized Linear Mixed Models using Template Model Builder*. R package. R package version 1.1.14; CRAN release 2026-01-15. DOI: [10.32614/CRAN.package.glmmTMB](https://doi.org/10.32614/CRAN.package.glmmTMB)

- **Key:** `glmmTMBCRAN2026` — **Cited in:** v07
- **Underpins:** The glmmTMB package snapshot (version 1.1.14, CRAN 2026-01-15) used by SK.glmmTMB().
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.glmmTMB resolves in Crossref; version 1.1.14 and date 2026-01-15 confirmed in the CRAN Archive. A newer release (1.1.15.2, 2026-09-29) exists on CRAN.

### **Mollie E. Brooks, Kasper Kristensen, Koen J. van Benthem, Arni Magnusson, Casper W. Berg, Anders Nielsen, Hans J. Skaug, Martin Mächler, Benjamin M. Bolker (2017).** *glmmTMB Balances Speed and Flexibility Among Packages for Zero-inflated Generalized Linear Mixed Modeling*. *The R Journal* 9(2) 378–400. DOI: [10.32614/RJ-2017-066](https://doi.org/10.32614/RJ-2017-066)

- **Key:** `Brooks2017` — **Cited in:** v07, v09
- **Underpins:** glmmTMB: zero-inflated generalized linear mixed modeling. Underpins SK.glmmTMB() and its component-aware targets (cond, zi, disp, response, cmean).
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 9(2), pages 378-400 match.

## 4. GAMLSS and distributional models

### **Mikis Stasinopoulos, Robert Rigby, et al. (2025).** *gamlss: Generalized Additive Models for Location Scale and Shape*. R package. R package version 5.5-0; CRAN release 2025-08-19. DOI: [10.32614/CRAN.package.gamlss](https://doi.org/10.32614/CRAN.package.gamlss)

- **Key:** `gamlssCRAN2025` — **Cited in:** not cited in any vignette (background reference)
- **Underpins:** The gamlss package snapshot (version 5.5-0, CRAN 2025-08-19) used by SK.gamlss(). Kept as a background reference.
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.gamlss resolves in Crossref; version 5.5-0 and date 2025-08-19 confirmed in the CRAN Archive. A newer release (5.5-5, 2026-10-06) exists on CRAN.

### **R. A. Rigby, D. M. Stasinopoulos (2005).** *Generalized Additive Models for Location, Scale and Shape*. *Journal of the Royal Statistical Society: Series C (Applied Statistics)* 54(3) 507–554. DOI: [10.1111/j.1467-9876.2005.00510.x](https://doi.org/10.1111/j.1467-9876.2005.00510.x)

- **Key:** `RigbyStasinopoulos2005` — **Cited in:** v07, v09
- **Underpins:** Generalized additive models for location, scale and shape (GAMLSS): the framework behind SK.gamlss() and its parameter targets (mu, sigma, nu, tau).
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 54(3), pages 507-554 match. (Crossref records the journal name without the parentheses used in the .bib; same journal.)

### **D. Mikis Stasinopoulos, Robert A. Rigby (2007).** *Generalized Additive Models for Location Scale and Shape (GAMLSS) in R*. *Journal of Statistical Software* 23(7) 1–46. DOI: [10.18637/jss.v023.i07](https://doi.org/10.18637/jss.v023.i07)

- **Key:** `StasinopoulosRigby2007` — **Cited in:** v07, v09
- **Underpins:** GAMLSS in R: the gamlss implementation behind SK.gamlss(), including the derived functionals (mean, median, quantile, variance, exceedance).
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 23(7), pages 1-46 match.

## 5. Small-sample inference

### **Michael G. Kenward, James H. Roger (1997).** *Small Sample Inference for Fixed Effects from Restricted Maximum Likelihood*. *Biometrics* 53(3) 983–997. DOI: [10.2307/2533558](https://doi.org/10.2307/2533558)

- **Key:** `KenwardRoger1997` — **Cited in:** v00, v08, v09
- **Underpins:** Small-sample inference for fixed effects from REML: the Kenward-Roger degrees-of-freedom adjustment used for linear mixed models.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 53(3), pages 983-997 match.

### **Franklin E. Satterthwaite (1946).** *An Approximate Distribution of Estimates of Variance Components*. *Biometrics Bulletin* 2(6) 110–114. DOI: [10.2307/3002019](https://doi.org/10.2307/3002019)

- **Key:** `Satterthwaite1946` — **Cited in:** v00, v08, v09
- **Underpins:** Approximate distribution of variance-component estimates: the Satterthwaite degrees-of-freedom approximation used alongside Kenward-Roger.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, author, journal, 2(6), pages 110-114 match.

## 6. Simultaneous inference, multiplicity and letters

### **Torsten Hothorn, Frank Bretz, Peter Westfall (2008).** *Simultaneous Inference in General Parametric Models*. *Biometrical Journal* 50(3) 346–363. DOI: [10.1002/bimj.200810425](https://doi.org/10.1002/bimj.200810425)

- **Key:** `Hothorn2008` — **Cited in:** v02, v08, v09, v10
- **Underpins:** Simultaneous inference in general parametric models: the framework for the multiplicity discussion (family.scope, multiplicity, alpha.method) in SK() and SK_interaction().
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 50(3), pages 346-363 match.

### **Peter H. Westfall, S. Stanley Young (1993).** *Resampling-Based Multiple Testing: Examples and Methods for p-Value Adjustment*. John Wiley & Sons. New York. ISBN: 9780471557616

- **Key:** `WestfallYoung1993` — **Cited in:** v02, v08, v09, v10
- **Underpins:** Resampling-based multiple testing: the bootstrap/permutation background for multiplicity control and for the bootstrap engine. No DOI is recorded for this book; it is cited by ISBN.
- **Verification:** Verified 2026-12-08 (no DOI): ISBN 9780471557616, authors, title, publisher (John Wiley & Sons, New York) and year 1993 confirmed via Google Books. No DOI for this edition was located in Crossref (the candidate 10.1002/9780470316672 belongs to Hochberg & Tamhane 1987, not to this book), so none was added.

### **Hans-Peter Piepho (2004).** *An Algorithm for a Letter-Based Representation of All-Pairwise Comparisons*. *Journal of Computational and Graphical Statistics* 13(2) 456–466. DOI: [10.1198/1061860043515](https://doi.org/10.1198/1061860043515)

- **Key:** `Piepho2004` — **Cited in:** v02, v14
- **Underpins:** Letter-based representation of all-pairwise comparisons: the algorithm behind the group letters drawn by SK_plot() and listed by SK_table().
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, author, journal, 13(2), pages 456-466 match.

## 7. Bootstrap and resampling

### **Anthony C. Davison, David V. Hinkley (1997).** *Bootstrap Methods and Their Application*. Cambridge University Press. Cambridge. DOI: [10.1017/CBO9780511802843](https://doi.org/10.1017/CBO9780511802843)

- **Key:** `DavisonHinkley1997` — **Cited in:** v00, v08, v09, v10, v11
- **Underpins:** Bootstrap methods and their application: the theory behind the constrained parametric bootstrap engine (SK(engine = "bootstrap")) and the percentile, normal and BCa intervals of SK_bootstrap_ci().
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, publisher (Cambridge University Press) and year 1997 match.

## 8. GEE and correlated data

### **Kung-Yee Liang, Scott L. Zeger (1986).** *Longitudinal Data Analysis Using Generalized Linear Models*. *Biometrika* 73(1) 13–22. DOI: [10.1093/biomet/73.1.13](https://doi.org/10.1093/biomet/73.1.13)

- **Key:** `LiangZeger1986` — **Cited in:** v05
- **Underpins:** Longitudinal data analysis using generalized linear models: the GEE theory behind SK.geeglm() and its population-averaged (marginal) estimand.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 73(1), pages 13-22 match.

### **Ulrich Halekoh, Søren Højsgaard, Jun Yan (2006).** *The R Package geepack for Generalized Estimating Equations*. *Journal of Statistical Software* 15(2) 1–11. DOI: [10.18637/jss.v015.i02](https://doi.org/10.18637/jss.v015.i02)

- **Key:** `HojsgardHalekohYan2005` — **Cited in:** v05
- **Underpins:** The R package geepack for generalized estimating equations: the geepack implementation behind SK.geeglm(), including the covariance estimators (robust sandwich, model-based, jackknife) selectable through emmeans.
- **Verification:** CORRECTED 2026-12-08 (Fase 6E): the .bib listed year 2005 and author order Højsgaard, Halekoh, Yan. The article was published in January 2006 (Journal of Statistical Software 15(2)) with author order Halekoh, Højsgaard, Yan, confirmed in Crossref, on the JSS article page and on the CRAN geepack citation page. Year and author order were corrected in both .bib files and in the .ris; the citation key is unchanged because v05 cites it.

### **Søren Højsgaard, Ulrich Halekoh, Jun Yan, Claus Thorn Ekstrøm (2025).** *geepack: Generalized Estimating Equation Package*. R package. R package version 1.3.13; CRAN release 2025-10-14. DOI: [10.32614/CRAN.package.geepack](https://doi.org/10.32614/CRAN.package.geepack)

- **Key:** `geepackCRAN2025` — **Cited in:** v05
- **Underpins:** The geepack package snapshot (version 1.3.13, CRAN 2025-10-14) used by SK.geeglm().
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.geepack resolves in Crossref; version 1.3.13 and date 2025-10-14 confirmed on CRAN (crandb, current release).

## 9. Beta regression

### **Francisco Cribari-Neto, Achim Zeileis (2010).** *Beta Regression in R*. *Journal of Statistical Software* 34(2) 1–24. DOI: [10.18637/jss.v034.i02](https://doi.org/10.18637/jss.v034.i02)

- **Key:** `CribariNetoZeileis2010` — **Cited in:** v03
- **Underpins:** Beta regression in R: the beta-regression theory behind SK.betareg() and its mean/precision/variance/link targets.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 34(2), pages 1-24 match.

### **Ioannis Kosmidis, Achim Zeileis (2026).** *Extended-Support Beta Regression for [0, 1] Responses*. *Journal of the Royal Statistical Society Series C: Applied Statistics* 75(1) 139–157. DOI: [10.1093/jrsssc/qlaf039](https://doi.org/10.1093/jrsssc/qlaf039)

- **Key:** `KosmidisZeileis2026` — **Cited in:** v03
- **Underpins:** Extended-support beta regression for [0, 1] responses: the theory behind the extended-support beta models SK.betareg() accepts.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, authors, journal, 75(1), pages 139-157 match. Crossref records publication in 2025 (online first); the .bib cites the issue year 2026, which is the standard citation year for this article.

### **Achim Zeileis, Francisco Cribari-Neto, Bettina Grün, Ioannis Kosmidis (2026).** *betareg: Beta Regression*. R package. R package version 3.2-5; CRAN release 2026-07-12. DOI: [10.32614/CRAN.package.betareg](https://doi.org/10.32614/CRAN.package.betareg)

- **Key:** `betaregCRAN2026` — **Cited in:** v03
- **Underpins:** The betareg package snapshot (version 3.2-5, CRAN 2026-07-12) used by SK.betareg().
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.betareg resolves in Crossref; version 3.2-5 and date 2026-07-12 confirmed in the CRAN Archive. A newer release (3.2-6, 2026-08-26) exists on CRAN.

## 10. Ordinal models

### **Peter McCullagh (1980).** *Regression Models for Ordinal Data*. *Journal of the Royal Statistical Society: Series B (Methodological)* 42(2) 109–127. DOI: [10.1111/j.2517-6161.1980.tb01109.x](https://doi.org/10.1111/j.2517-6161.1980.tb01109.x)

- **Key:** `McCullagh1980` — **Cited in:** v04
- **Underpins:** Regression models for ordinal data: the cumulative-link theory behind SK.clm() and SK.clmm() and their probability/latent targets.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, author, journal, 42(2), pages 109-127 match. (The .bib uses the historical journal name "Series B (Methodological)"; Crossref uses the current name "Series B: Statistical Methodology"; same journal.)

### **Rune Haubo Bojesen Christensen (2026).** *ordinal: Regression Models for Ordinal Data*. R package. R package version 2026.7-26; CRAN release 2026-07-27. DOI: [10.32614/CRAN.package.ordinal](https://doi.org/10.32614/CRAN.package.ordinal)

- **Key:** `ordinalCRAN2026` — **Cited in:** v04
- **Underpins:** The ordinal package snapshot (version 2026.7-26, CRAN 2026-07-27) used by SK.clm() and SK.clmm().
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.ordinal resolves in Crossref; version 2026.7-26 and date 2026-07-27 confirmed on CRAN (crandb, current release).

## 11. GAMs

### **Simon N. Wood (2017).** *Generalized Additive Models: An Introduction with R*. Chapman and Hall/CRC. 2 ed. DOI: [10.1201/9781315370279](https://doi.org/10.1201/9781315370279)

- **Key:** `Wood2017` — **Cited in:** v06
- **Underpins:** Generalized Additive Models: An Introduction with R (2nd ed.): the GAM theory behind SK.gam(), which partitions factor levels adjusted for smooth terms.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, author, publisher (Chapman and Hall/CRC), edition and year 2017 match.

### **Simon N. Wood (2020).** *Inference and Computation with Generalized Additive Models and Their Extensions*. *TEST* 29(2) 307–339. DOI: [10.1007/s11749-020-00711-5](https://doi.org/10.1007/s11749-020-00711-5)

- **Key:** `Wood2020` — **Cited in:** v06
- **Underpins:** Inference and computation with generalized additive models and their extensions: the covariance treatment (Bayesian/frequentist, unconditional) behind the SK.gam() arguments freq and unconditional.
- **Verification:** Verified 2026-12-08: DOI resolves in Crossref; title, author, journal TEST, 29(2), pages 307-339 match.

### **Simon N. Wood (2025).** *mgcv: Mixed GAM Computation Vehicle with Automatic Smoothness Estimation*. R package. R package version 1.9-4; CRAN release 2025-11-07. DOI: [10.32614/CRAN.package.mgcv](https://doi.org/10.32614/CRAN.package.mgcv)

- **Key:** `mgcvCRAN2025` — **Cited in:** v06
- **Underpins:** The mgcv package snapshot (version 1.9-4, CRAN 2025-11-07) used by SK.gam().
- **Verification:** Verified 2026-12-08: DOI 10.32614/CRAN.package.mgcv resolves in Crossref; version 1.9-4 and date 2025-11-07 confirmed in the CRAN Archive. A newer release (1.9-5, 2026-11-02) exists on CRAN.

## Corrections made in Fase 6E

One entry was wrong in the .bib files as shipped in Fase 5 and was corrected in both `.bib` files and in the `.ris` on 2026-12-08:

- `HojsgardHalekohYan2005`: year 2005 → **2006**; author order Højsgaard, Halekoh, Yan → **Halekoh, Højsgaard, Yan**. Evidence: the article was published in January 2006 (Journal of Statistical Software 15(2)), confirmed in Crossref, on the JSS article page and on the CRAN geepack citation page. The citation key is unchanged because vignette v05 cites it; the rendered reference in v05 updates automatically at the next build.

One further alignment was made in the `.ris` only: `Brooks2017` listed the third author as “Benthem, Koen J.”; the `.bib` (and the article) give “van Benthem, Koen J.”. The `.ris` now reads “van Benthem, Koen J.”.

No DOI, year, author or title was invented. Differences that are *not* errors and were left as recorded: Crossref returns only the first page of an article (the .bib keeps the full range); journal-name variants (Rigby & Stasinopoulos 2005 punctuation; McCullagh 1980 historical vs. current series name); Crossref's year for a CRAN package DOI is the year the DOI was registered, not the year of the cited package version (the .bib year is the version's CRAN release year); Kosmidis & Zeileis 2026 was published online in 2025 and in issue 75(1) in 2026 (the .bib cites the issue year).

## Verification table

| Key | DOI / identifier | Status (2026-12-08) |
| --- | --- | --- |
| `Bates2015` | [10.18637/jss.v067.i01](https://doi.org/10.18637/jss.v067.i01) | Verified (background reference, not cited in a vignette) |
| `Brooks2017` | [10.32614/RJ-2017-066](https://doi.org/10.32614/RJ-2017-066) | Verified |
| `Conrado2017` | [10.1590/1984-70332017v17n1a1](https://doi.org/10.1590/1984-70332017v17n1a1) | Verified |
| `CribariNetoZeileis2010` | [10.18637/jss.v034.i02](https://doi.org/10.18637/jss.v034.i02) | Verified |
| `DavisonHinkley1997` | [10.1017/CBO9780511802843](https://doi.org/10.1017/CBO9780511802843) | Verified |
| `HojsgardHalekohYan2005` | [10.18637/jss.v015.i02](https://doi.org/10.18637/jss.v015.i02) | CORRECTED (year 2006; author order Halekoh, Højsgaard, Yan) |
| `Hothorn2008` | [10.1002/bimj.200810425](https://doi.org/10.1002/bimj.200810425) | Verified |
| `Jelihovschi2014` | [10.5540/tema.2014.015.01.0003](https://doi.org/10.5540/tema.2014.015.01.0003) | Verified |
| `KenwardRoger1997` | [10.2307/2533558](https://doi.org/10.2307/2533558) | Verified |
| `KosmidisZeileis2026` | [10.1093/jrsssc/qlaf039](https://doi.org/10.1093/jrsssc/qlaf039) | Verified |
| `LiangZeger1986` | [10.1093/biomet/73.1.13](https://doi.org/10.1093/biomet/73.1.13) | Verified |
| `McCullagh1980` | [10.1111/j.2517-6161.1980.tb01109.x](https://doi.org/10.1111/j.2517-6161.1980.tb01109.x) | Verified |
| `NelderWedderburn1972` | [10.2307/2344614](https://doi.org/10.2307/2344614) | Verified (background reference, not cited in a vignette) |
| `Piepho2004` | [10.1198/1061860043515](https://doi.org/10.1198/1061860043515) | Verified |
| `RigbyStasinopoulos2005` | [10.1111/j.1467-9876.2005.00510.x](https://doi.org/10.1111/j.1467-9876.2005.00510.x) | Verified |
| `Satterthwaite1946` | [10.2307/3002019](https://doi.org/10.2307/3002019) | Verified |
| `ScottKnott1974` | [10.2307/2529204](https://doi.org/10.2307/2529204) | Verified |
| `ScottKnottCRAN2026` | [10.32614/CRAN.package.ScottKnott](https://doi.org/10.32614/CRAN.package.ScottKnott) | Verified |
| `Searle1980` | [10.1080/00031305.1980.10483031](https://doi.org/10.1080/00031305.1980.10483031) | Verified |
| `StasinopoulosRigby2007` | [10.18637/jss.v023.i07](https://doi.org/10.18637/jss.v023.i07) | Verified |
| `WestfallYoung1993` | 9780471557616 | Verified (ISBN); no DOI located, none added |
| `Wood2017` | [10.1201/9781315370279](https://doi.org/10.1201/9781315370279) | Verified |
| `Wood2020` | [10.1007/s11749-020-00711-5](https://doi.org/10.1007/s11749-020-00711-5) | Verified |
| `betaregCRAN2026` | [10.32614/CRAN.package.betareg](https://doi.org/10.32614/CRAN.package.betareg) | Verified |
| `emmeans2026` | [10.32614/CRAN.package.emmeans](https://doi.org/10.32614/CRAN.package.emmeans) | Verified |
| `gamlssCRAN2025` | [10.32614/CRAN.package.gamlss](https://doi.org/10.32614/CRAN.package.gamlss) | Verified (background reference, not cited in a vignette) |
| `geepackCRAN2025` | [10.32614/CRAN.package.geepack](https://doi.org/10.32614/CRAN.package.geepack) | Verified |
| `glmmTMBCRAN2026` | [10.32614/CRAN.package.glmmTMB](https://doi.org/10.32614/CRAN.package.glmmTMB) | Verified |
| `lme4CRAN2026` | [10.32614/CRAN.package.lme4](https://doi.org/10.32614/CRAN.package.lme4) | Verified (background reference, not cited in a vignette) |
| `mgcvCRAN2025` | [10.32614/CRAN.package.mgcv](https://doi.org/10.32614/CRAN.package.mgcv) | Verified |
| `ordinalCRAN2026` | [10.32614/CRAN.package.ordinal](https://doi.org/10.32614/CRAN.package.ordinal) | Verified |

## Files

- `vignettes/references.bib` — 31 entries (source of record).
- `inst/references/ScottKnott-generalized.bib` — byte-identical copy.
- `inst/references/ScottKnott-generalized.ris` — same 31 records in RIS.
- `inst/reference-companion/reference-companion.tex` — LaTeX source of the PDF (generated).
- `inst/reference-companion/reference-companion.md` — this accessible Markdown version.
- `working/FASE6E-relatorio.md` — Fase 6E report, with the full DOI verification table and evidence for the correction.
