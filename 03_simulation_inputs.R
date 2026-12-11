# ─────────────────────────────────────────────────────────────────────────────
# 03. Inputs of the simulation study of the full procedure.
#
# Two sets of generating parameters, both taken from the PREVIC analysis:
#   J267: the PREVIC fit itself (267 words, 1,190 children).
#   J40 : a 40-word test (20 nouns, 10 verbs, 10 adjectives sampled from the
#         PREVIC words). Responses of the 1,190 children are simulated from the
#         PREVIC parameters of these words (with their estimated residual DIF
#         where it was flagged), and the model is fitted to them; that fit
#         supplies the slopes, impact and item-covariate effects of the short
#         test.
# For each input this script stores the generating parameters (slopes,
# intercepts, impact on the latent mean and log-variance, item-covariate
# effects), the item design, and the anchor item of the fit.
#
# It also draws the residual-DIF patterns of the factorial design: for each
# test length, a pattern with 10% and a pattern with 30% of the words having
# residual DIF for each person covariate (see "Residual-DIF patterns" below).
# The same patterns are used at every sample size.
#
# Output: results/inputs/simulation_inputs.rds
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")
source("R/sim_helpers.R")
pv <- readRDS(results_path("previc", "previc_data.rds"))
pf <- readRDS(results_path("previc", "previc_fit.rds"))
fit267 <- pf$fit

# ── input from a fitted mnlfa_ic object ─────────────────────────────────────
make_input <- function(fit, items) {
  s1 <- fit$stage1; s2 <- fit$stage2
  list(J = fit$data$J, K = fit$data$K, items = items, design = fit$coding$design, W = fit$coding$design$W,
       lambda = unname(s1$alpha.vec), nu0 = unname(s1$beta.vec), omega = unname(s1$eta),
       alpha = unname(s2$alpha), gamma = sapply(s2$gamma, identity),        # coded columns x person covariates
       anchor = s1$anchor)
}

inputs <- list(J267 = make_input(fit267, pv$items))

# Residual DIF of the PREVIC analysis on the flagged cells (0 elsewhere).
eps_flagged <- matrix(ifelse(fit267$inference$residual$flag, fit267$inference$residual$est, 0), ncol = 2)

# ── the 40-word input ────────────────────────────────────────────────────────
set.seed(seed_for("simulation inputs", 0, "J40 words"))
sub <- pv$items |>
  mutate(row = row_number()) |>
  group_by(pos) |>
  group_modify(~ slice_sample(.x, n = c(noun = 20, verb = 10, adjective = 10)[[.y$pos]])) |>
  ungroup() |>
  pull(row) |>
  sort()
items40 <- pv$items[sub, ]
j267 <- inputs$J267
effects267 <- j267$gamma; rownames(effects267) <- colnames(j267$W); colnames(effects267) <- c("female", "age")
sim40 <- simulate_mnlfa_ic(pv$persons, ~ female + age, item_data = items40, item = ~ aoa + pos,
                           slopes = j267$lambda[sub], intercepts = j267$nu0[sub],
                           impact = j267$alpha, variance_impact = j267$omega,
                           effects = effects267, residual_dif = eps_flagged[sub, ],
                           item_omit = list(pos = "noun"),
                           seed = seed_for("simulation inputs", 0, "J40 responses"))
colnames(sim40$responses) <- items40$item
fit40 <- mnlfa_ic(sim40$responses, sim40$person_data, ~ female + age, item_data = items40, item = ~ aoa + pos,
                  control = mnlfa_control(item_omit = list(pos = "noun")), inference = FALSE)
stopifnot(isTRUE(fit40$stage1$convergence$converged))
inputs$J40 <- make_input(fit40, items40)
# The short test keeps the generating intercepts and variance impact of the
# PREVIC words (the fitted values differ from them only by estimation error).
inputs$J40$nu0 <- j267$nu0[sub]
inputs$J40$omega <- j267$omega
inputs$J40$previc_rows <- sub

# ── residual-DIF patterns of the factorial design ───────────────────────────
# Residual DIF has the same absolute sizes at every test length and sample
# size. The sizes, in difficulty units (latent SD; per SD of age for age), are
# spread evenly over a fixed range for each person covariate, chosen to cover
# the residual DIF flagged in the PREVIC analysis (about its 10th to 90th
# percentiles):
#   sex: 0.25 to 1.00      age: 0.15 to 0.55
# For each test length and person covariate, the 10% pattern has round(0.1 J)
# words with residual DIF and the 30% pattern round(0.3 J) words: those of the
# 10% pattern, with the same sizes and signs, plus further words with sizes
# spread over the same range. In both patterns, 75% of the words are harder
# for the focal group (girls; older children). Patterns are redrawn until the
# identification margin rho is at most 0.75 for both patterns and both person
# covariates.
SIZE_RANGES <- list(female = c(0.25, 1.00), age = c(0.15, 0.55))
SHARES <- c(0.1, 0.3)
BALANCE <- 0.75
RHO_MAX <- 0.75

flagged <- fit267$inference$residual |> filter(flag)
previc_sizes <- flagged |>
  group_by(covariate) |>
  summarise(cells = n(), p10 = quantile(abs(est), 0.1), median = median(abs(est)), p90 = quantile(abs(est), 0.9),
            share_positive = mean(est > 0), .groups = "drop")
print(previc_sizes)

patterns <- map_dfr(c(267, 40), function(J) {
  drawn <- draw_nested_patterns(inputs[[paste0("J", J)]], SHARES, BALANCE, SIZE_RANGES, rho_max = RHO_MAX,
                                seed = seed_for(sprintf("J%d nested patterns", J), 0, "pattern"))
  cat(sprintf("J = %d: %d draw(s)\n", J, drawn$attempts))
  map_dfr(drawn$patterns, function(p) {
    cat(sprintf("  %d%%: %s cells, rho %s\n", round(100 * p$share), paste(colSums(p$eps != 0), collapse = " / "),
                paste(sprintf("%.2f", p$rho), collapse = " / ")))
    tibble(J = J, share = p$share, pattern = sprintf("J%d_share%02d", J, round(100 * p$share)),
           eps = list(p$eps), rho = list(p$rho))
  })
})

saveRDS(list(inputs = inputs, patterns = patterns, size_ranges = SIZE_RANGES, balance = BALANCE,
             rho_max = RHO_MAX, previc_sizes = previc_sizes, version = version_stamp()),
        results_path("inputs", "simulation_inputs.rds"))
cat("Written:", results_path("inputs", "simulation_inputs.rds"), "\n")
