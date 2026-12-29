## Regenerates the five executed README examples (tables + figures).
## Run from the package root with ScottKnottX installed.
.libPaths(c("/tmp/skx-lib", .libPaths()))
library(ScottKnottX)
out <- "man/figures"; dir.create(out, showWarnings = FALSE, recursive = TRUE)
fmt <- function(x, d = 2) formatC(x, format = "f", digits = d)
md <- function(df) {
  cat(paste0("| ", paste(names(df), collapse = " | "), " |\n"))
  cat(paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|\n"))
  for (i in seq_len(nrow(df))) cat(paste0("| ", paste(df[i, ], collapse = " | "), " |\n"))
}
save_fig <- function(p, name, w = 7, h = 4.2) {
  ggplot2::ggsave(file.path(out, name), p, width = w, height = h, dpi = 300, bg = "white")
  alt <- tryCatch(SK_plot_alt_text(p), error = function(e) "")
  if (length(alt)==1 && nzchar(alt)) writeLines(alt, file.path(out, sub("\\.png$", ".alt.txt", name)))
}

## Example 1
set.seed(1)
d <- expand.grid(trt = factor(LETTERS[1:5]), rep = 1:15)
d$y <- rpois(nrow(d), c(4, 4.2, 7, 7.3, 12)[d$trt])
m <- glm(y ~ trt, poisson(), data = d)
pf <- SK_preflight(m); print(pf)
sk <- SK(m, which = "trt", engine = "mvnorm", averaging.scale = "model",
         inference.scale = "model", display.scale = "response",
         family.scope = "analysis", multiplicity = "sidak", seed = 100)
t1 <- SK_table(sk); print(t1)
cat("\nTABLE1\n"); md(data.frame(Treatment = as.character(t1$trt), Rate = fmt(t1$rate),
  `95% CI` = paste0("[", fmt(t1$asymp.LCL), "; ", fmt(t1$asymp.UCL), "]"),
  Group = trimws(t1$Group), check.names = FALSE))
save_fig(SK_plot(sk, group.display = "letters"), "README-ex1.png")
ci <- SK_bootstrap_ci(m, which = "trt", B = 199, seed = 1); print(ci)

## Example 2
set.seed(2026)
d <- expand.grid(treatment = factor(c("A","B","C")), dose = factor(c("low","high")),
                 environment = factor(c("E1","E2")), rep = 1:12)
d$y <- 10 + c(A=0,B=2,C=5)[d$treatment] + 1.5*(d$dose=="high") +
  2*(d$treatment=="C" & d$dose=="high") + 0.5*(d$environment=="E2") + rnorm(nrow(d), sd=1.5)
fitted_model <- lm(y ~ treatment*dose*environment, data=d)
z <- SK_interaction(fitted_model, ~ treatment*dose | environment,
  simple=list(treatment="treatment",dose="dose",cells=c("treatment","dose")),
  family.scope="global", multiplicity="sidak", engine="mvnorm", seed=2026)
t2 <- SK_table(z)[["treatment | environment:dose"]]; print(t2); str(t2)
save_fig(SK_plot(z, group.display="letters"), "README-ex2.png", 7.5, 4.6)

## Example 3
set.seed(2026)
d <- expand.grid(treatment=factor(c("A","B","C")), rep=1:25)
d$y <- rgamma(nrow(d), shape=5, scale=c(10,14,20)[d$treatment])
gamlss_fit <- gamlss::gamlss(y~treatment, sigma.formula=~treatment,
                             family=gamlss.dist::GA, data=d, trace=FALSE)
sk_q <- SK(gamlss_fit, which="treatment", target="quantile", target.prob=0.90)
sk_exc <- SK(gamlss_fit, which="treatment", target="exceedance", threshold=100)
print(SK_table(sk_q)); print(SK_table(sk_exc))
save_fig(SK_plot(sk_q, group.display="letters"), "README-ex3.png")

## Example 4
set.seed(3)
dd <- expand.grid(block=factor(1:8), treatment=factor(c("A","B","C")), rep=1:4)
dd$y <- 10 + c(A=0,B=0.3,C=3)[dd$treatment] + rnorm(8,0,1)[dd$block] + rnorm(nrow(dd),0,1)
lmm <- lme4::lmer(y ~ treatment + (1|block), data=dd)
sens <- SK_sensitivity(lmm, which="treatment", seed=2026); print(sens)
for (nm in names(sens$analyses)) { cat(nm,"\n"); print(SK_table(sens$analyses[[nm]])) }
save_fig(SK_plot(sens$analyses[["kenward-roger"]], group.display="letters"), "README-ex4.png")

## Example 5
theta <- c(control=0.90, scarified=1.70, GA=1.40)
vcov_theta <- matrix(c(.040,.010,.010, .010,.030,.008, .010,.008,.035), 3,
                     dimnames=list(names(theta), names(theta)))
est <- SK_estimands(theta, vcov_theta, labels=names(theta), scale="logit", seed=1)
print(est); print(est$table)
se <- sqrt(diag(vcov_theta))
df5 <- data.frame(cell=factor(names(theta), levels=names(theta)[order(theta)]),
  theta=theta, lo=theta-1.96*se, hi=theta+1.96*se,
  letter=est$table$letter[match(names(theta), est$table$label)])
print(df5)
p5 <- ggplot2::ggplot(df5, ggplot2::aes(theta, cell)) +
  ggplot2::geom_errorbar(ggplot2::aes(xmin=lo,xmax=hi), orientation="y", width=.18, colour="#2E7D32") +
  ggplot2::geom_point(size=3, colour="#17351F") +
  ggplot2::geom_text(ggplot2::aes(label=letter, x=hi+.08), colour="#17351F", fontface="bold") +
  ggplot2::labs(x="Estimand theta (logit scale) [95% CI]", y=NULL,
    title="Scott-Knott letters for external estimands",
    caption="Letters from SK_estimands(); intervals are Wald intervals from diag(vcov).") +
  theme_sk_publication()
save_fig(p5, "README-ex5.png")
cat("\nDONE\n")
