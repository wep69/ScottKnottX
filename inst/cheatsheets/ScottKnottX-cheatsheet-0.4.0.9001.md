# ScottKnottX 0.4.0.9001 cheatsheet

Palette A. 23 main functions; 29 exports incl. methods/re-export.

- `SK(x, ...)`
- `SK_interaction(model, specs, simple='each', sig.level=0.05, engine=c('mvnorm','bootstrap','chisq'))`
- `SK_estimands(theta, vcov, labels=NULL, scale='identity', sig.level=0.05, engine=c('mvnorm','chisq'), seed=NULL, direction=c('decreasing','increasing'), B=NULL)`
- `SK_table(x, ...)`
- `SK_diagnostics(x, ...)`
- `SK_preflight(model, simulate=FALSE, nsim=250L, min.clusters=10L, separation.coef=20, ...)`
- `SK_sensitivity(model, which, by=NULL, methods=NULL, B=NULL, seed=2026L, ...)`
- `SK_bootstrap_ci(model, which, by=NULL, B=999, level=0.95, seed=NULL, bca=TRUE)`
- `SK_plot(x, analysis=1L, type=c('auto','means','interaction'), letters=TRUE, interval=TRUE)`
- `SK_plot_alt_text(plot)`
- `SK_save_plot(plot, filename, width=7, height=5, dpi=600, alt.text=TRUE, ...)`
- `SK_consolidated_table(x, B=999, level=0.95, seed=NULL, ci.type=c('percentile','normal','bca'), bca=TRUE)`
- `SK_forest_plot(x, B=999, level=0.95, seed=NULL, ci.type=c('percentile','normal','bca'), bca=TRUE, base_size=11)`
- `SK_partition_stability(x, B=199, seed=NULL, mc.B=99, split.criterion=c('wald','between'))`
- `SK_stability_plot(stab, base_size=11)`
- `SK_emm_cov_heatmap(x, type=c('covariance','correlation'), base_size=11, digits=3)`
- `SK_split_tree(x, base_size=11)`
- `SK_group_contrasts(x, level=0.95)`
- `SK_contrast_plot(x, level=0.95, base_size=11)`
- `SK_interaction_surface_3d(model, trt, dose, n.grid=25, type=c('response','link'), interactive=TRUE, seed=1)`
- `SK_bootstrap_3d(x, B=499, level=0.95, seed=NULL, interactive=TRUE)`
- `SK_report_bundle(x, boot=NULL, B=499, level=0.95, seed=NULL, ci.type=c('percentile','normal','bca'), bca=TRUE, file=NULL, dir=NULL, title=NULL, include.raw=FALSE, raw.data=NULL, overwrite=FALSE, width=7, height=5, dpi=150)`
- `theme_sk_publication(base_size=11, base_family='', legend.position='top')`

Limits: mvnorm approx normality, optimistic few units; multiplicity across estimands caller's; letters summarise, intervals govern.
