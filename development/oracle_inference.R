# ─────────────────────────────────────────────────────────────────────────────
# Oracle centering for the Stage 2-3 study.
#
# The oracle is MNLFAic's threshold-centered bootstrap with the TRUE set of
# DIF-free cells moved onto the fitted plane, instead of the set the threshold
# rule estimates. MNLFAic cannot be given a set, so oracle_inference() repeats
# the package's Stage 3 for a given set, using the package's own internal
# functions (MNLFAic:::...). With the same control$seed it uses exactly the
# same bootstrap draws as the package's own calls (common random numbers).
#
# Because it uses internals, two safeguards:
#   oracle_check_internals()  stops if a needed internal function is missing;
#   oracle_check(...)         stops unless oracle_inference(), given the set
#                             the package's threshold rule chose, reproduces
#                             the package's threshold-centered results.
# The study runs both before its first replication on each worker.
#
# Scope: what the study uses (model-based covariance, difficulty form, no
# 1PL items, no clustering or weights).
# ─────────────────────────────────────────────────────────────────────────────

ORACLE_INTERNALS <- c(".ml1_itemcov", ".cov_inverse", ".fit_T", ".phi_jacobian", ".phi_sqrt", ".phi_of",
                      ".stage2_on_phi", ".summarise_draws", ".structural_zero", ".full_category_effects",
                      ".with_seed")

oracle_check_internals <- function() {
  ns <- asNamespace("MNLFAic")
  miss <- ORACLE_INTERNALS[!vapply(ORACLE_INTERNALS, exists, logical(1), envir = ns, inherits = FALSE)]
  if (length(miss) > 0)
    stop("oracle_inference() needs MNLFAic internals that this version lacks: ", paste(miss, collapse = ", "),
         ". Install the MNLFAic version given in development/README.md.", call. = FALSE)
  invisible(TRUE)
}

.mn <- function(name) get(name, envir = asNamespace("MNLFAic"), inherits = FALSE)

# fit     : Stage-1 fit as the study builds it (gamma.mat, alpha.vec, beta, info,
#           anchor, N)
# W       : J x M item-covariate matrix; design: its coding (for category effects)
# control : mnlfa_control(); uses M, seed, level and fdr (form must be "difficulty")
# zero    : logical, length J * K (items within covariate): the cells whose
#           residual DIF is moved onto the fitted plane
# Returns the tables of MNLFAic's Stage 3 that the study scores: impact,
# category_effects, residual, total, p_difficulty and settings$nonunique_rate.
oracle_inference <- function(fit, W, design, control, zero) {
  if (!identical(control$form, "difficulty")) stop("oracle_inference() supports the difficulty form only.")
  metric <- "difficulty"
  J <- length(fit$alpha.vec); K <- ncol(fit$gamma.mat); M <- control$M; sig <- 1 - control$level
  cov_names <- colnames(fit$gamma.mat)
  anchor <- if (!is.null(fit$anchor)) fit$anchor else 1L
  est <- .mn(".ml1_itemcov")(fit$gamma.mat, fit$alpha.vec, fit$beta, W, metric)

  # the same draws as MNLFAic's Stage 3 (centered difficulty coordinates)
  varian <- .mn(".cov_inverse")(fit$info, .mn(".fit_T")(fit))
  if (anyNA(varian)) stop("singular Stage-1 information")
  A <- .mn(".phi_jacobian")(fit$alpha.vec, fit$gamma.mat, anchor, nrow(varian))
  Z <- .mn(".with_seed")(control$seed, {
    S <- .mn(".phi_sqrt")(A %*% varian %*% t(A), J, K)
    matrix(stats::rnorm(M * nrow(S)), M, nrow(S)) %*% S
  })

  # the center: the given residuals moved onto the fitted plane (a difficulty
  # residual e is -lambda * e in logits); Stage 2 at the center is written
  # down, as in the package
  eps_hat <- as.vector(est$eps)
  zero <- as.vector(zero)
  nu_c <- fit$gamma.mat - matrix(ifelse(zero, -rep(fit$alpha.vec, K) * eps_hat, 0), J, K)
  moved <- matrix(ifelse(zero, eps_hat, 0), J, K)
  g_center <- est
  g_center$eps <- est$eps - moved
  g_center$nu_total <- est$nu_total - moved
  d <- .mn(".stage2_on_phi")(Z, .mn(".phi_of")(fit$beta, fit$alpha.vec, nu_c), W, metric, J, K, fit$onepl)

  dev <- function(draws, at) draws - rep(1, M) %o% at
  e_eps <- dev(d$eps, as.vector(g_center$eps)); e_nu <- dev(d$nu_total, as.vector(g_center$nu_total))
  e_gamma <- dev(d$gamma, unlist(g_center$gamma)); e_alpha <- dev(d$alpha, g_center$alpha)
  summ <- function(est_v, e, shape) .mn(".summarise_draws")(est_v, e, sig, "paper", shape)

  # residual and total DIF: p-values on the logit scale, as in the package
  lam_cell <- rep(fit$alpha.vec, K)
  p_logit <- function(draws_logit, center_vals, est_vals)
    colMeans(abs(dev(draws_logit, -lam_cell * as.vector(center_vals))) >=
             rep(1, M) %o% (abs(-lam_cell * as.vector(est_vals)) * (1 - 1e-12)))
  p_d <- function(e, est_vals) colMeans(abs(e) >= rep(1, M) %o% (abs(as.vector(est_vals)) * (1 - 1e-12)))
  item_df <- function(est_mat, e, p) {
    s <- summ(as.vector(est_mat), e, control$ci_dif); s$p <- p
    cbind(data.frame(item = rep(seq_len(J), K), covariate = rep(cov_names, each = J)), s)
  }
  structural <- .mn(".structural_zero")(fit$alpha.vec, W, K, metric)
  residual <- item_df(est$eps, e_eps, p_logit(d$eps_logit, g_center$eps, est$eps))
  num <- setdiff(names(residual), c("item", "covariate"))
  residual[as.vector(structural), num] <- NA
  residual$p_bh <- stats::p.adjust(residual$p, "BH")
  residual$flag <- !is.na(residual$p_bh) & residual$p_bh < control$fdr
  total <- item_df(est$nu_total, e_nu, p_logit(d$total_logit, g_center$nu_total, est$nu_total))
  pr <- p_d(e_eps, est$eps); pr[as.vector(structural)] <- NA
  impact <- cbind(data.frame(covariate = cov_names), summ(est$alpha, e_alpha, control$ci_effects))

  # item-covariate effects, with the implied omitted categories
  cols <- colnames(W); g_est <- unlist(est$gamma)
  Tm <- do.call(cbind, lapply(cols, function(v)
    .mn(".full_category_effects")(stats::setNames(as.numeric(cols == v), cols), design)))
  ce <- do.call(rbind, lapply(seq_len(K), function(c) {
    idx <- (c - 1) * length(cols) + seq_along(cols)
    cbind(data.frame(covariate = cov_names[c], term = rownames(Tm)),
          summ(as.vector(Tm %*% g_est[idx]), e_gamma[, idx, drop = FALSE] %*% t(Tm), control$ci_effects))
  }))
  list(impact = impact, category_effects = ce, residual = residual, total = total,
       p_difficulty = list(residual = pr, total = p_d(e_nu, est$nu_total)),
       settings = list(nonunique_rate = d$nonunique_rate))
}

# Stops unless oracle_inference(), given the set of residuals MNLFAic's
# threshold rule moved onto the plane, reproduces the package's
# threshold-centered results (same seed, so the same draws).
oracle_check <- function(fit, W, design, control) {
  pkg <- MNLFAic::ml1_inference(fit, W = W, design = design, control = control)
  if (!identical(control$center, "threshold")) stop("oracle_check() needs center = \"threshold\".")
  or <- oracle_inference(fit, W, design, control, zero = !as.vector(pkg$off_plane))
  cols <- c("est", "se", "ci_eq_low", "ci_eq_high", "ci_sym_low", "ci_sym_high", "p")
  same <- function(a, b) isTRUE(all.equal(a[, intersect(cols, names(a))], b[, intersect(cols, names(b))],
                                          tolerance = 1e-10, check.attributes = FALSE))
  ok <- c(impact = same(pkg$impact, or$impact), effects = same(pkg$category_effects, or$category_effects),
          residual = same(pkg$residual, or$residual) && identical(pkg$residual$flag, or$residual$flag),
          total = same(pkg$total, or$total),
          p_difficulty = isTRUE(all.equal(pkg$p_difficulty, or$p_difficulty, tolerance = 1e-10)))
  if (!all(ok))
    stop("oracle_inference() does not reproduce MNLFAic's threshold centering (", paste(names(ok)[!ok], collapse = ", "),
         "). The package's internals have probably changed; see development/README.md.", call. = FALSE)
  invisible(TRUE)
}
