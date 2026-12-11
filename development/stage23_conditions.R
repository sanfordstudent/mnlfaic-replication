# ─────────────────────────────────────────────────────────────────────────────
# Stage 2-3 study: build the inputs and the 72 conditions.
#
# FOR DOCUMENTATION. This script cannot be run from the replication package:
# it starts from the research code's Stage-1 fit of PREVIC and uses the
# research code (Stage-1 estimation, data simulation, the item-covariate
# design, Stages 2 and 3, and the identification condition), which is not
# included. Its output, results/development/conditions.rds, is provided and
# is the fixed input of stage23_run.R.
#
# Inputs:
#   J = 267: the REAL PREVIC fit (research code)
#   J = 40 : SIMULATED data resembling PREVIC: 40 items (20 nouns / 10 verbs /
#            10 adjectives) whose slopes, intercepts, AoA, part of speech and
#            residual DIF are taken from the real fit; the real impact,
#            variance impact and item-covariate effects; the real children's
#            covariates (N = 1190). Responses are simulated and then fitted.
# From each fit: slopes, item design W, impact alpha, item-covariate effects
# gamma, and the Stage-1 covariance Sigma = inverse information (at N = 1190;
# other N use Sigma * 1190 / N).
#
# Conditions: J {267, 40} x N {600, 1190, 2400} x residual-DIF share {10%, 30%}
#   x size {large 0.6 logits, near-boundary 2.5 SE, mixed U[0.5, 6] SE}
#   x sign balance {balanced 50%, lopsided 75% positive}  = 72.
#
# The TRUE target of each condition is the identified (minimal-L1) truth
# G(theta*): Stage 2 applied to the noise-free anchored parameters. For
# exactly sparse patterns that satisfy the identification condition this
# equals the designed residual DIF; patterns are redrawn until it holds.
#
# Difficulty metric: item-covariate effects, residual and total DIF are
# difficulty shifts in latent-SD units (+ = harder), nu = -lambda (W gamma + eps).
#   - "large" is 0.6 logits item by item, i.e. 0.6 / lambda_j in difficulty
#     units; "near-boundary" and "mixed" are multiples of each cell's SE of
#     the residual-DIF estimate.
#   - Patterns are redrawn until the identification margin is rho <= 0.75
#     for both person covariates.
#
# Output: results/development/conditions.rds.
# ─────────────────────────────────────────────────────────────────────────────

suppressMessages({
  library(MASS)
  source("R/stage1_em.R"); source("R/stage1_fit.R"); source("R/stage1_fast.R"); source("R/stage1_aq.R")
  source("R/item_design.R"); source("R/stage2_ml1_itemcov.R"); source("R/diagnostics.R")
  source("R/stage3_inference.R"); source("R/simulate.R")
})
N_REF <- 1190
METRIC <- "difficulty"
RHO_MAX <- 0.75
T0 <- proc.time()[3]
say <- function(...) { cat(sprintf("[%5.0f s] ", proc.time()[3] - T0), sprintf(...), "\n", sep = ""); flush.console() }

pv  <- readRDS("empirical/previc_prepared.rds")
res <- readRDS("empirical/previc_results.rds")

make_input <- function(fit, design, items) {
  J <- length(fit$alpha.vec); K <- ncol(fit$gamma.mat)
  pt <- ml1_itemcov(fit$gamma.mat, fit$alpha.vec, fit$beta, design$W, metric = METRIC)
  info <- (fit$info + t(fit$info)) / 2
  list(J = J, K = K, lambda = fit$alpha.vec, W = design$W, design = design, items = items,
       alpha = pt$alpha, gamma = sapply(pt$gamma, identity),
       R_ref = chol(solve(info)))                    # Sigma_ref = t(R) %*% R, at N = 1190
}

# J = 267: the real PREVIC fit
fit267 <- res$fit; colnames(fit267$gamma.mat) <- colnames(pv$x)
inputs <- list(J267 = make_input(fit267, pv$design, pv$items))
say("J = 267 input ready (real PREVIC fit)")

# J = 40: simulated data resembling PREVIC (see header)
set.seed(40)
sub <- sort(c(sample(which(pv$items$pos == "noun"), 20), sample(which(pv$items$pos == "verb"), 10),
              sample(which(pv$items$pos == "adjective"), 10)))
items40 <- pv$items[sub, ]
des40 <- build_item_design(items40, continuous = "aoa", categorical = "pos",
                           omit = list(pos = "noun"), standardize = TRUE)
r267 <- res$inference$threshold
eps_real <- matrix(ifelse(r267$residual$flag, r267$residual$est, 0), 267, 2)[sub, ]
sim40 <- simulate_itemcov_data(pv$x, fit267$alpha.vec[sub], fit267$beta.vec[sub], des40$W,
                               inputs$J267$gamma, eps_real, inputs$J267$alpha, fit267$eta, metric = METRIC,
                               seed = 4040)
fit40 <- fit_stage1(sim40$dat, pv$x, list(a = rep(1, 40), b = qlogis(colMeans(sim40$dat)),
                                          g = matrix(0, 40, 2), beta = c(0, 0), eta = c(0, 0)))
colnames(fit40$gamma.mat) <- colnames(pv$x)
say("J = 40 simulated-data fit: converged %s (%.0f s)", fit40$convergence$converged, fit40$convergence$seconds)
inputs$J40 <- make_input(fit40, des40, items40)
inputs$J40$generating <- list(items = sub, lambda = fit267$alpha.vec[sub], nu0 = fit267$beta.vec[sub],
                              eps = eps_real, seed = 4040)

# per-cell SE of the residual-DIF estimate at N = 1190 (used to set
# near-boundary and mixed sizes): SD over 2000 Stage-2 draws around a truth
# with no residual DIF
cell_se <- function(inp, n = 2000) {
  set.seed(7)
  Z <- matrix(rnorm(n * nrow(inp$R_ref)), n) %*% inp$R_ref
  nu0 <- -inp$lambda * (inp$W %*% inp$gamma)                 # logit DIF of the no-residual truth
  nuA <- nu0 - outer(inp$lambda, nu0[1, ] / inp$lambda[1])
  d <- .stage2_on_draws(Z, nuA, inp$lambda, inp$alpha + nu0[1, ] / inp$lambda[1], inp$W, METRIC, inp$J, inp$K)
  matrix(apply(d$eps, 2, sd), inp$J, inp$K)
}
for (nm in names(inputs)) { inputs[[nm]]$se_ref <- cell_se(inputs[[nm]]); say("cell SEs for %s done", nm) }

# identified truth G(theta*) for a residual-DIF matrix eps
identified_truth <- function(inp, eps) {
  nu <- -inp$lambda * (inp$W %*% inp$gamma + eps)     # logit DIF (difficulty metric)
  shift <- nu[1, ] / inp$lambda[1]                    # anchor item 1 at zero
  nuA <- nu - outer(inp$lambda, shift); alphaA <- inp$alpha + shift
  g <- ml1_itemcov(nuA, inp$lambda, alphaA, inp$W, metric = METRIC)
  list(nu = nu, nuA = nuA, alphaA = alphaA, eps = g$eps, gamma = sapply(g$gamma, identity),
       alpha = g$alpha, full_effects = unlist(lapply(seq_len(inp$K), function(c)
         full_category_effects(g$gamma[[c]], inp$design))))
}

draw_pattern <- function(inp, N, share, size, balance, seed) {
  set.seed(seed)
  J <- inp$J; K <- inp$K
  se <- inp$se_ref * sqrt(N_REF / N)
  for (attempt in 1:200) {
    eps <- matrix(0, J, K)
    for (c in seq_len(K)) {
      S <- sample(J, round(share * J))
      n_pos <- round(balance * length(S))
      sg <- sample(c(rep(1, n_pos), rep(-1, length(S) - n_pos)))
      mag <- switch(size, large = 0.6 / inp$lambda[S],          # 0.6 logits, item by item
                    boundary = 2.5 * se[S, c], mixed = runif(length(S), 0.5, 6) * se[S, c])
      eps[S, c] <- sg * mag
    }
    rho <- sapply(seq_len(K), function(c) {
      S <- which(eps[, c] != 0); ml1_condition_check(inp$lambda, inp$W, S, sign(eps[S, c]), metric = METRIC)$rho })
    if (all(rho <= RHO_MAX)) break                                # identified, with margin to spare
  }
  if (!all(rho <= RHO_MAX)) stop("could not draw a pattern with rho <= ", RHO_MAX)
  list(design_eps = eps, rho = rho, attempts = attempt)
}

grid <- expand.grid(balance = c(0.5, 0.75), size = c("large", "boundary", "mixed"), share = c(0.1, 0.3),
                    N = c(600, 1190, 2400), J = c(267, 40), stringsAsFactors = FALSE)
grid$M <- 1000; grid$R <- 1000
grid$id <- seq_len(nrow(grid))
grid$label <- with(grid, sprintf("J%d_N%d_share%02d_%s_%s", J, N, round(100 * share), size,
                                 ifelse(balance == 0.5, "balanced", "lopsided")))

conds <- lapply(seq_len(nrow(grid)), function(i) {
  g <- grid[i, ]; inp <- inputs[[paste0("J", g$J)]]
  pat <- draw_pattern(inp, g$N, g$share, g$size, g$balance, seed = 5000 + i)
  tr  <- identified_truth(inp, pat$design_eps)
  say("condition %2d/%d %s: %d attempt(s), rho %s", i, nrow(grid), g$label, pat$attempts,
      paste(round(pat$rho, 3), collapse = "/"))
  list(id = g$id, label = g$label, J = g$J, N = g$N, share = g$share, size = g$size, balance = g$balance,
       M = g$M, R = g$R, input = paste0("J", g$J), rho = pat$rho,
       design_eps = pat$design_eps, truth = tr,
       z_rules = c(sqrt2loglogN = sqrt(2 * log(log(g$N))), sqrtlogN = sqrt(log(g$N)), fixed3 = 3,
                   bonferroni = sqrt(2 * log(g$J * 2))),
       hl_t = c(t_N16 = g$N^(1/6), t_N13 = g$N^(1/3)))
})
# sanity: the identified truth equals the design
dev <- sapply(conds, function(cd) max(abs(cd$truth$eps - cd$design_eps)))
cat(sprintf("max |identified - designed residual DIF|: %.1e\n", max(dev)))

saveRDS(list(inputs = inputs, conditions = conds, grid = grid, N_ref = N_REF), "results/development/conditions.rds")
cat(sprintf("%d conditions (%d replicates in total) written to results/development/conditions.rds\n",
            length(conds), sum(grid$R)))
print(head(grid[, c("id", "label", "R", "M")], 3)); cat("...\n"); print(tail(grid[, c("id", "label", "R", "M")], 3))
cat(sprintf("identification margins rho: median %.3f, max %.3f\n",
            median(sapply(conds, function(cd) max(cd$rho))), max(sapply(conds, function(cd) max(cd$rho)))))
