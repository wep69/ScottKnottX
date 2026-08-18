# Generalized Scott-Knott validation scaffold
# Legacy generalized-core scenarios retained for GLM/GLMM/GAMLSS validation.
# Phase C adapter validation for GEE/beta/ordinal/GAM is in
# inst/simulation/phaseC_validation.R.
# Run only after installing the development package and its optional dependencies.
# This script does not fabricate benchmark results; it produces them from frozen seeds.

ari <- function(truth, estimate) {
  tab <- table(truth, estimate)
  choose2 <- function(x) x * (x - 1) / 2
  a <- sum(choose2(tab))
  b <- sum(choose2(rowSums(tab)))
  c <- sum(choose2(colSums(tab)))
  n2 <- choose2(sum(tab))
  expected <- if (n2 > 0) b * c / n2 else 0
  maximum <- (b + c) / 2
  den <- maximum - expected
  if (abs(den) < .Machine$double.eps) return(1)
  (a - expected) / den
}

same_partition <- function(a, b) {
  if (length(a) != length(b)) return(FALSE)
  identical(outer(a, a, `==`), outer(b, b, `==`))
}

extract_partition <- function(sk, level_var) {
  z <- SK_table(sk)
  if (!all(c(level_var, "SK.numeric.group") %in% names(z))) {
    stop("The requested level variable was not found in SK_table().")
  }
  out <- z[, c(level_var, "SK.numeric.group")]
  names(out) <- c("level", "group")
  out
}

simulate_poisson_once <- function(seed, means, n_rep = 12,
                                  engine = "mvnorm", B = 1999) {
  set.seed(seed)
  k <- length(means)
  d <- expand.grid(trt = factor(seq_len(k)), rep = seq_len(n_rep))
  d$y <- rpois(nrow(d), means[as.integer(d$trt)])
  fit <- glm(y ~ trt, family = poisson(), data = d)
  sk <- ScottKnott::SK(fit, which = "trt", engine = engine, B = B, seed = seed + 100000L)
  part <- extract_partition(sk, "trt")
  list(sk = sk, partition = part)
}

run_poisson_scenario <- function(master_seed, means, true_groups,
                                 n_rep = 12, nsim = 2000,
                                 engine = "mvnorm", B = 1999) {
  stopifnot(length(means) == length(true_groups))
  seeds <- master_seed + seq_len(nsim)
  out <- vector("list", nsim)
  for (i in seq_len(nsim)) {
    ans <- simulate_poisson_once(seeds[i], means, n_rep, engine, B)
    est <- ans$partition$group[match(seq_along(means), as.integer(as.character(ans$partition$level)))]
    out[[i]] <- data.frame(
      replicate = i,
      n_groups = length(unique(est)),
      exact_k = length(unique(est)) == length(unique(true_groups)),
      exact_partition = same_partition(est, true_groups),
      ari = ari(true_groups, est),
      any_false_split = length(unique(true_groups)) == 1L && length(unique(est)) > 1L,
      stringsAsFactors = FALSE
    )
  }
  do.call(rbind, out)
}

summarize_scenario <- function(x) {
  p <- function(z) mean(z, na.rm = TRUE)
  se <- function(z) sqrt(p(z) * (1 - p(z)) / sum(!is.na(z)))
  data.frame(
    nsim = nrow(x),
    mean_groups = mean(x$n_groups),
    exact_k = p(x$exact_k),
    exact_k_mcse = se(x$exact_k),
    exact_partition = p(x$exact_partition),
    exact_partition_mcse = se(x$exact_partition),
    mean_ari = mean(x$ari, na.rm = TRUE),
    false_split = p(x$any_false_split),
    false_split_mcse = se(x$any_false_split)
  )
}

# Example development run (increase nsim and B for final validation):
# null <- run_poisson_scenario(10000, rep(5, 6), rep(1, 6), nsim = 200, B = 999)
# summarize_scenario(null)
# alt  <- run_poisson_scenario(20000, c(3,3,6,6,10,10), c(1,1,2,2,3,3), nsim = 200, B = 999)
# summarize_scenario(alt)
