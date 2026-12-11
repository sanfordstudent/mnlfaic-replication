# One replication of the simulation study of the full procedure.
#   1. simulate responses from the condition's generating parameters;
#   2. analyze them with mnlfa_ic() and the package defaults;
#   3. keep what is needed for scoring.
# A failure in one replication is recorded with it and does not stop the
# others.

PERSON_FORMULA <- ~ female + age
ITEM_FORMULA <- ~ aoa + pos
ITEM_OMIT <- list(pos = "noun")

main_replicate <- function(cond, rep) {
  t0 <- proc.time()[["elapsed"]]
  g <- cond$gen
  sim <- simulate_mnlfa_ic(cond$persons, PERSON_FORMULA, item_data = cond$items, item = ITEM_FORMULA,
                           slopes = g$lambda, intercepts = g$nu0, impact = g$alpha, variance_impact = g$omega,
                           effects = g$gamma, residual_dif = g$eps, item_omit = ITEM_OMIT,
                           seed = seed_for(cond$hash, rep, "data"))
  ctrl <- mnlfa_control(item_omit = ITEM_OMIT, seed = seed_for(cond$hash, rep, "bootstrap"))
  fit <- tryCatch(mnlfa_ic(sim$responses, cond$persons, PERSON_FORMULA, item_data = cond$items,
                           item = ITEM_FORMULA, control = ctrl),
                  error = function(e) e)
  seconds <- proc.time()[["elapsed"]] - t0
  if (inherits(fit, "error"))
    return(list(rep = rep, error = conditionMessage(fit), seconds = seconds))

  res <- tryCatch(extract_main(fit), error = function(e) list(error = paste("scoring:", conditionMessage(e))))
  c(list(rep = rep), res, list(seconds = proc.time()[["elapsed"]] - t0))
}

# The quantities scored in 12_main_tables.R.
extract_main <- function(fit) {
  s1 <- fit$stage1; inf <- fit$inference
  J <- fit$data$J; K <- fit$data$K
  se <- sqrt(diag(s1$vcov)); ix <- stage1_index(J, K)
  dif_se <- matrix(0, J, K); dif_se[-s1$anchor, ] <- matrix(se[ix$dif], J - 1, K, byrow = TRUE)
  keep <- c("est", "se", "ci_low", "ci_high", "p")
  list(
    stage1 = list(converged = s1$convergence$converged, stop_reason = s1$convergence$stop_reason,
                  em_fallbacks = s1$convergence$em_fallbacks, seconds = s1$convergence$seconds,
                  anchor = s1$anchor, lambda = unname(s1$alpha.vec), nu0 = unname(s1$beta.vec),
                  omega = unname(s1$eta), omega_se = se[ix$omega], lambda_se = se[ix$lambda],
                  alphaA = unname(s1$beta), nuA = unname(s1$gamma.mat), nuA_se = dif_se),
    impact = inf$impact[, keep],
    effects = inf$category_effects[, c("covariate", "term", keep)],
    joint = inf$joint,
    residual = inf$residual[, c(keep, "p_bh", "flag")],
    total = inf$total[, keep],
    nonunique_rate = inf$settings$nonunique_rate)
}

main_chunk <- function(cond, reps) list(results = lapply(reps, function(r) main_replicate(cond, r)))
