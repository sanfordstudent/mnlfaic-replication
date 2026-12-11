# Helpers shared by the simulation studies. Model quantities follow the
# difficulty form of MNLFA-IC: for item j and person covariate c,
#   logit DIF        nu_jc = -lambda_j * (w_j' gamma_c + eps_jc)
#   total DIF        w_j' gamma_c + eps_jc   (difficulty shift, latent SD, + = harder)
# Stage 1 estimates the model with one anchor item's DIF fixed at 0; the
# location indeterminacy means that every other anchoring gives the same fit.

# Move logit DIF and impact to the parameterization in which the anchor
# item's DIF is 0 (a common shift of impact and every item's DIF).
anchored <- function(nu, lambda, alpha, anchor) {
  shift <- nu[anchor, ] / lambda[anchor]
  list(nu = nu - outer(lambda, shift), alpha = alpha + shift)
}

# Positions of the parameters in the Stage-1 parameter vector (and in its
# covariance matrix): impact (K), log-variance impact (K), slopes (J),
# intercepts (J), then the DIF of every item except the anchor, item by item
# with the person covariates within each item.
stage1_index <- function(J, K) {
  list(alpha = 1:K, omega = (K + 1):(2 * K), lambda = (2 * K + 1):(2 * K + J),
       nu0 = (2 * K + J + 1):(2 * K + 2 * J), dif = (2 * K + 2 * J + 1):(2 * K + 2 * J + (J - 1) * K))
}

# The identified truth: Stage 2 (ml1_transform) applied to the anchored
# generating parameters. For an exactly sparse pattern that satisfies the
# identification condition, it reproduces the generating residual DIF.
identified_truth <- function(inp, gamma, eps, alpha) {
  nu <- -inp$lambda * (inp$W %*% gamma + eps)
  a <- anchored(nu, inp$lambda, alpha, inp$anchor)
  s2 <- ml1_transform(a$nu, inp$lambda, a$alpha, inp$W)
  eps_id <- s2$eps; eps_id[abs(eps_id) < 1e-10] <- 0           # numerical dust on true zeros
  list(nu = nu, nuA = a$nu, alphaA = a$alpha, alpha = unname(s2$alpha),
       gamma = sapply(s2$gamma, identity), eps = unname(eps_id), total = unname(s2$nu_total),
       effects = all_effects(s2$gamma, inp$design))
}

# Item-covariate effects including the implied category of every
# effect-coded categorical item covariate (minus the sum of the coded
# effects), for all person covariates: a named vector "covariate:term".
# `gamma` is a list (one vector per person covariate, as returned by
# ml1_transform()) or a matrix (coded columns x person covariates).
all_effects <- function(gamma, design) {
  if (is.matrix(gamma)) gamma <- setNames(lapply(seq_len(ncol(gamma)), function(c) setNames(gamma[, c], rownames(gamma))),
                                          colnames(gamma))
  unlist(map(names(gamma), function(c) {
    g <- gamma[[c]]
    e <- unlist(map(names(design$coding), function(v) {
      cd <- design$coding[[v]]
      if (cd$type == "continuous") return(setNames(g[[v]], v))
      coded <- setNames(g[cd$columns], paste0(v, "_", cd$coded_levels))
      c(coded, setNames(-sum(coded), paste0(v, "_", cd$omitted)))
    }))
    setNames(e, paste0(c, ":", names(e)))
  }))
}

# Identification margin rho of a residual-DIF pattern, per person covariate.
pattern_rho <- function(inp, eps) {
  map_dbl(seq_len(ncol(eps)), function(c) {
    S <- which(eps[, c] != 0)
    if (length(S) == 0) return(0)
    ml1_condition_check(inp$lambda, inp$W, S, sign(eps[S, c]))$rho
  })
}

# n sizes evenly spaced over range = c(low, high), at the midpoints of n
# equal bins, in random order.
spaced_sizes <- function(n, range) sample(range[1] + diff(range) * (seq_len(n) - 0.5) / n)

# Signs for n words, n_pos of them +1 (harder for the focal group), in random
# order.
random_signs <- function(n, n_pos) sample(c(rep(1, n_pos), rep(-1, n - n_pos)))

# Nested residual-DIF patterns with sizes of fixed absolute magnitude. For each
# person covariate c, the smaller pattern has round(shares[1] * J) words with
# residual DIF and the larger round(shares[2] * J): the words of the smaller
# pattern, with the same sizes and signs, plus further words. A share
# `balance` of the words of each pattern is harder for the focal group. The
# sizes of the smaller pattern are evenly spaced over ranges[[c]] (difficulty
# units, latent SD), and so are those of the added words. Redrawn until the
# identification margin rho is at most rho_max for both patterns and every
# person covariate.
draw_nested_patterns <- function(inp, shares, balance, ranges, rho_max, seed, max_attempts = 200) {
  set.seed(seed)
  J <- inp$J; K <- inp$K
  n <- round(shares * J); n_pos <- round(balance * n)
  for (attempt in seq_len(max_attempts)) {
    small <- large <- matrix(0, J, K)
    for (c in seq_len(K)) {
      S1 <- sample(J, n[1])
      S2 <- sample(setdiff(seq_len(J), S1), n[2] - n[1])
      small[S1, c] <- random_signs(n[1], n_pos[1]) * spaced_sizes(n[1], ranges[[c]])
      large[S1, c] <- small[S1, c]
      large[S2, c] <- random_signs(n[2] - n[1], n_pos[2] - n_pos[1]) * spaced_sizes(n[2] - n[1], ranges[[c]])
    }
    rho <- rbind(pattern_rho(inp, small), pattern_rho(inp, large))
    if (all(rho <= rho_max)) break
  }
  if (any(rho > rho_max)) stop("No nested patterns with rho <= ", rho_max, " in ", max_attempts, " draws.", call. = FALSE)
  list(patterns = list(list(share = shares[1], eps = small, rho = rho[1, ]),
                       list(share = shares[2], eps = large, rho = rho[2, ])),
       attempts = attempt)
}
