# ScottKnottX 0.4.0.9001 cheatsheet

Palette A. 23 main functions; 29 exports incl. methods/re-export.

- `SK(x, ...)`
- `SK_interaction(model, specs, simple='each', sig.level=0.05, round=2, engine=c('mvnorm','bootstrap','chisq'), B=NULL, mc.control=list(), averaging.scale=c('model','response'), inference.scale=c('model','response'), analysis.scale=NULL, display.scale=c('response','model','link'), split.criterion=c('wald','between'), criterion=c('significance','both','effect_size'), min.effect=0, effect.scale=c('absolute','relative'), alpha.method=c('inherit','spend'), family.scope=c('node','stratum','analysis','global'), multiplicity=c('none','bonferroni','sidak'), component=NULL, what=NULL, target=c('parameter','mean','median','quantile','variance','exceedance','precision','latent','linear_predictor','cumulative_probability','exceedance_probability','probability','mean_class','factor_emm'), target.prob=0.5, threshold=NULL, category=NULL, cut=NULL, vcov.method='robust', freq=FALSE, use.unconditional=FALSE, functional.quadrature=2048L, df.method=c('auto','kenward-roger','satterthwaite','asymptotic'), preflight=c('warn','stop','none'), preflight.args=list(), at=NULL, weights='equal', emm.args=list(), seed=NULL, ...)`
- `SK_estimands(theta, vcov, labels=NULL, scale='identity', sig.level=0.05, engine=c('mvnorm','chisq'), seed=NULL, direction=c('decreasing','increasing'), B=NULL)`
- `SK_table(x, ...)`
- `SK_diagnostics(x, ...)`
- `SK_preflight(model, simulate=FALSE, nsim=250L, min.clusters=10L, separation.coef=20, ...)`
- `SK_sensitivity(model, which, by=NULL, methods=NULL, B=NULL, mc.control=list(min.B=499L, max.B=9999L, batch=250L, target.mcse=0.003), seed=2026L, ...)`
- `SK_bootstrap_ci(model, which, by=NULL, B=999, level=0.95, seed=NULL, averaging.scale=c('model','response'), display.scale=c('response','model','link'), weights='equal', at=NULL, emm.args=list(), component=NULL, what=NULL, bca=TRUE)`
- `SK_plot(x, analysis=1L, type=c('auto','means','interaction'), x.var=NULL, trace=NULL, facet=NULL, show.data=c('auto','yes','no'), raw.alpha=0.22, raw.size=1.15, letters=TRUE, group.display=c('letters','bands','brackets','none'), group.legend=FALSE, interval=TRUE, connect=TRUE, dodge=0.35, letter.offset=0.04, xlab=NULL, ylab=NULL, title=NULL, subtitle=NULL, caption=NULL, base_size=11, base_family='', legend.position='top')`
- `SK_plot_alt_text(plot)`
- `SK_save_plot(plot, filename, width=7, height=5, units='in', dpi=600, alt.text=TRUE, ...)`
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
