# ─────────────────────────────────────────────────────────────────────────────
# Stage 2-3 study: one replicate of the simulation of Stage-2 estimation and
# Stage-3 inference, and the accumulation of results over replicates.
#
# A replicate:
#   1. draws the "Stage-1 estimates" theta~ = theta* + z, z ~ N(0, Sigma_N),
#      in the anchored parameterization Sigma refers to (anchor: item 1), and
#      wraps them as a Stage-1 fit whose information is Sigma_N^{-1};
#   2. runs MNLFAic's Stage 2 and Stage 3 (ml1_inference()) with each
#      centering: null, estimate, and threshold with four rules; and the
#      oracle (threshold centering at the true DIF-free set,
#      oracle_inference.R). All use the same bootstrap seed, so the same draws
#      (common random numbers);
#   3. scores every method against the identified truth: impact (K),
#      item-covariate effects incl. implied omitted categories, residual DIF
#      (J x K), total DIF (J x K); both interval shapes; residual and total
#      DIF p-values on the logit scale (the package's) and on the difficulty
#      scale (for comparison).
# Results are summed over the replicates of a chunk (small output).
# Requires MNLFAic (see development/README.md for the version) and
# development/oracle_inference.R.
# ─────────────────────────────────────────────────────────────────────────────

METHODS <- c("null", "estimate", "thr_sqrt2loglogN", "thr_sqrtlogN", "thr_fixed3", "thr_bonferroni", "oracle")
# threshold rules, as mnlfa_control(threshold = )
THRESHOLDS <- list(thr_sqrt2loglogN = "sqrt2loglogN", thr_sqrtlogN = "sqrtlogN", thr_fixed3 = 3,
                   thr_bonferroni = "bonferroni")

# Per-condition setup (done once per condition per worker).
stage23_setup <- function(cond, inputs, N_ref) {
  inp <- inputs[[cond$input]]
  J <- inp$J; K <- inp$K
  tr <- cond$truth
  R <- inp$R_ref * sqrt(N_ref / cond$N)
  cov_names <- colnames(tr$nuA)
  n_terms <- length(tr$full_effects) / K
  list(cond = cond, J = J, K = K, W = inp$W, design = inp$design, lambda = inp$lambda,
       R = R, D = nrow(R), info = solve(crossprod(R)), cov_names = cov_names,
       nuA = tr$nuA, alphaA = tr$alphaA,
       effects_key = paste(rep(cov_names, each = n_terms), names(tr$full_effects)),
       truth = list(alpha = unname(tr$alpha), effects = unname(tr$full_effects), eps = as.vector(tr$eps),
                    total = as.vector(inp$W %*% tr$gamma + tr$eps)),
       true_zero = abs(as.vector(tr$eps)) < 1e-10)
}

# The replicate's "Stage-1 fit": anchored estimates and the information.
.stage23_fit <- function(S, z) {
  J <- S$J; K <- S$K
  nu <- S$nuA
  nu[2:J, ] <- nu[2:J, ] + matrix(z[2 * K + 2 * J + seq_len((J - 1) * K)], J - 1, K, byrow = TRUE)
  dimnames(nu) <- list(NULL, S$cov_names)
  list(gamma.mat = nu, alpha.vec = S$lambda + z[2 * K + seq_len(J)],
       beta = stats::setNames(S$alphaA + z[seq_len(K)], S$cov_names),
       info = S$info, anchor = 1L, N = S$cond$N)
}

# Score one method's inference tables against the truth.
.score <- function(S, inf, fdr = 0.05) {
  ce <- inf$category_effects
  tabs <- list(alpha = inf$impact, effects = ce[match(S$effects_key, paste(ce$covariate, ce$term)), ],
               eps = inf$residual, total = inf$total)
  out <- list()
  for (q in names(tabs)) {
    s <- tabs[[q]]; tru <- S$truth[[q]]
    out[[q]] <- list(
      n = rep(1, length(tru)), sum_est = s$est, sum_est2 = s$est^2, sum_se = s$se,
      cov_eq  = as.numeric(s$ci_eq_low  <= tru & tru <= s$ci_eq_high),
      cov_sym = as.numeric(s$ci_sym_low <= tru & tru <= s$ci_sym_high),
      w_eq = s$ci_eq_high - s$ci_eq_low, w_sym = s$ci_sym_high - s$ci_sym_low,
      rej = as.numeric(s$p < 0.05))
    # residual/total DIF: the package's p-values are on the logit scale; the
    # difficulty-scale ones are recorded for comparison (same null hypothesis)
    if (q %in% c("eps", "total"))
      out[[q]]$rej_diff <- as.numeric(inf$p_difficulty[[if (q == "eps") "residual" else "total"]] < 0.05)
    if (q == "eps") {
      flag <- p.adjust(s$p, "BH") < fdr
      flag_d <- p.adjust(inf$p_difficulty$residual, "BH") < fdr
      out[[q]]$flag <- as.numeric(flag)
      out[[q]]$flag_diff <- as.numeric(flag_d)
      out$per_rep <- c(fdp = sum(flag & S$true_zero) / max(1, sum(flag)), n_flag = sum(flag),
                       power_bh = mean(flag[!S$true_zero]),
                       fdp_diff = sum(flag_d & S$true_zero) / max(1, sum(flag_d)), n_flag_diff = sum(flag_d),
                       power_bh_diff = mean(flag_d[!S$true_zero]))
    }
  }
  out
}

# One replicate. Returns list(method -> scored list) plus per-rep extras.
stage23_replicate <- function(S, rep) {
  cond <- S$cond
  set.seed(1e6 * cond$id + rep)
  t0 <- proc.time()[3]
  z <- drop(rnorm(S$D) %*% S$R)
  boot_seed <- sample.int(.Machine$integer.max, 1)          # the bootstrap seed, shared by all methods
  fit <- .stage23_fit(S, z)
  ctl <- function(...) MNLFAic::mnlfa_control(M = cond$M, n_pilot = cond$M, seed = boot_seed, level = 0.95,
                                              fdr = 0.05, form = "difficulty", ...)
  run <- function(control) MNLFAic::ml1_inference(fit, W = S$W, design = S$design, control = control)
  res <- list(); extra <- list()
  for (m in c("null", "estimate")) {
    inf <- run(ctl(center = m))
    res[[m]] <- .score(S, inf); extra[[m]] <- c(nonunique = inf$settings$nonunique_rate)
  }
  for (m in names(THRESHOLDS)) {
    inf <- run(ctl(center = "threshold", threshold = THRESHOLDS[[m]]))
    zero <- !as.vector(inf$off_plane)
    res[[m]] <- .score(S, inf)
    extra[[m]] <- c(nonunique = inf$settings$nonunique_rate, zero_set_correct = as.numeric(all(zero == S$true_zero)),
                    false_zero = sum(zero & !S$true_zero), false_nonzero = sum(!zero & S$true_zero))
  }
  inf <- oracle_inference(fit, S$W, S$design, ctl(center = "threshold"), zero = S$true_zero)
  res$oracle <- .score(S, inf); extra$oracle <- c(nonunique = inf$settings$nonunique_rate)
  list(res = res, extra = extra, seconds = unname(proc.time()[3] - t0))
}

# Before a worker's first replicate: the oracle helper must reproduce the
# package's threshold centering (see oracle_inference.R).
stage23_check_oracle <- function(S) {
  oracle_check_internals()
  set.seed(1)
  fit <- .stage23_fit(S, drop(rnorm(S$D) %*% S$R))
  oracle_check(fit, S$W, S$design,
               MNLFAic::mnlfa_control(M = 200, n_pilot = 200, seed = 2, form = "difficulty", center = "threshold"))
}

# Element-wise sum of two scored results (same structure).
.add <- function(a, b) {
  if (is.null(a)) return(b)
  if (is.list(b)) return(mapply(.add, a, b, SIMPLIFY = FALSE))
  a + b
}

# Run reps `reps` of condition S; returns summed results + per-rep table.
PER_REP_FIELDS <- c("fdp", "n_flag", "power_bh", "fdp_diff", "n_flag_diff", "power_bh_diff", "nonunique",
                    "zero_set_correct", "false_zero", "false_nonzero")

stage23_chunk <- function(S, reps) {
  sums <- NULL; per <- list()
  for (r in reps) {
    x <- stage23_replicate(S, r)
    sums <- .add(sums, lapply(x$res, function(m) m[c("alpha", "effects", "eps", "total")]))
    rows <- t(sapply(METHODS, function(m) {
      row <- setNames(rep(NA_real_, length(PER_REP_FIELDS)), PER_REP_FIELDS)
      v <- c(x$res[[m]]$per_rep, x$extra[[m]])
      row[names(v)] <- v
      row
    }))
    per[[length(per) + 1]] <- data.frame(rep = r, method = METHODS, rows, seconds = x$seconds,
                                         row.names = NULL)
  }
  d <- utils::packageDescription("MNLFAic")
  list(cond_id = S$cond$id, reps = reps, sums = sums, per_rep = do.call(rbind, per),
       version = list(MNLFAic = as.character(utils::packageVersion("MNLFAic")),
                      MNLFAic_commit = if (!is.null(d$RemoteSha)) substr(d$RemoteSha, 1, 7) else NA_character_))
}
