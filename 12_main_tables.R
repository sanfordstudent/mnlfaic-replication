# ─────────────────────────────────────────────────────────────────────────────
# 12. Tables and figures for the simulation study of the full procedure.
#
# Works on a full or a partial run. A replication is scored if it ran without
# error and its Stage-1 fit converged; the others are counted.
#
# Performance measures (Monte Carlo SE of a coverage near 0.95 or a rejection
# rate near 0.05 with 500 replications: about 0.010):
#   Stage 1      convergence; RMSE of the slopes; bias and Wald coverage of
#                the log-variance impact
#   impact, item-covariate effects
#                bias, SE / empirical SD, coverage of the 95% intervals,
#                rejection rates
#   residual DIF bias, coverage, Type I error and power at p < .05,
#                Benjamini-Hochberg false discovery rate and power
#   total DIF    coverage
# Bias in Tables 1 and 2 is the absolute bias on the scale of the parameter,
# averaged over the parameters of a kind.
#
# Conditions are grouped by the share of items with residual DIF, which drives
# the bias of Stage 2: 10%, 30%, and the pattern estimated from PREVIC.
#
# Output (results/main/): summary.rds, summary.csv, tables.md,
# fig_coverage_by_N.png.
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")
source("R/runner.R")
source("R/sim_helpers.R")
source("R/main_study.R")
conds <- study_conditions(MAIN_STUDY)
covered <- function(lo, hi, truth) as.numeric(lo <= truth & truth <= hi)
stack <- function(reps, f) do.call(rbind, map(reps, f))
# |bias| / empirical SD of each column of est (one column per parameter)
bias_over_sd <- function(est, truth) {
  s <- apply(est, 2, sd)
  ifelse(s > 0, abs(colMeans(est) - truth) / s, NA_real_)
}
# mean absolute bias over the columns of est (one column per parameter)
mean_abs_bias <- function(est, truth) mean(abs(colMeans(est) - truth))
group_of <- function(label) {
  if (grepl("10%", label)) "10%" else if (grepl("30%", label)) "30%" else "PREVIC"
}
GROUP_LABELS <- c(`10%` = "10% of items with residual DIF", `30%` = "30% of items with residual DIF",
                  PREVIC = "Residual DIF pattern of PREVIC")

summarize_condition <- function(cd) {
  reps <- read_results(MAIN_STUDY, cd$id)
  if (length(reps) == 0) return(NULL)
  err <- map_lgl(reps, ~ !is.null(.x$error))
  nonconv <- map_lgl(reps, ~ is.null(.x$error) && !isTRUE(.x$stage1$converged))
  ok <- reps[!err & !nonconv]; R <- length(ok)
  tr <- cd$truth; J <- cd$J; K <- 2
  eps <- as.vector(tr$eps); true_zero <- eps == 0

  # Stage 1
  omega <- stack(ok, ~ .x$stage1$omega); omega_se <- stack(ok, ~ .x$stage1$omega_se)
  lambda <- stack(ok, ~ .x$stage1$lambda)

  # impact and item-covariate effects
  imp <- stack(ok, ~ .x$impact$est); imp_se <- stack(ok, ~ .x$impact$se)
  imp_cov <- stack(ok, ~ covered(.x$impact$ci_low, .x$impact$ci_high, tr$alpha))
  eff <- stack(ok, ~ .x$effects$est); eff_se <- stack(ok, ~ .x$effects$se)
  eff_truth <- unname(tr$effects)
  eff_cov <- stack(ok, ~ covered(.x$effects$ci_low, .x$effects$ci_high, eff_truth))
  eff_rej <- stack(ok, ~ as.numeric(.x$effects$p < 0.05))
  joint_rej <- stack(ok, ~ as.numeric(.x$joint$p_boot < 0.05))

  # residual and total DIF
  res <- stack(ok, ~ .x$residual$est)
  res_cov <- stack(ok, ~ covered(.x$residual$ci_low, .x$residual$ci_high, eps))
  res_rej <- stack(ok, ~ as.numeric(.x$residual$p < 0.05))
  flag <- stack(ok, ~ as.numeric(.x$residual$flag))
  fdp <- apply(flag, 1, function(f) if (sum(f) == 0) 0 else sum(f & true_zero) / sum(f))
  tot_cov <- stack(ok, ~ covered(.x$total$ci_low, .x$total$ci_high, as.vector(tr$total)))

  terms <- tibble(condition = cd$id, term = names(tr$effects), truth = eff_truth,
                  bias = colMeans(eff) - eff_truth, emp_sd = apply(eff, 2, sd), mean_se = colMeans(eff_se),
                  coverage = colMeans(eff_cov), rejection = colMeans(eff_rej))
  # coverage of each parameter
  params <- bind_rows(
    tibble(quantity = "impact", coverage = colMeans(imp_cov)),
    tibble(quantity = "effects", coverage = colMeans(eff_cov)),
    tibble(quantity = "residual", coverage = colMeans(res_cov))) |>
    mutate(condition = cd$id, .before = 1)
  # Monte Carlo SE of a coverage averaged over the parameters of a kind: the SD
  # over replications of the per-replication average, divided by sqrt(R)
  # (accounts for the correlation between parameters within a replication)
  mcse <- function(cov_mat) sd(rowMeans(cov_mat)) / sqrt(R)
  overview <- tibble(
    condition = cd$id, label = cd$label, group = group_of(cd$label), J = J, N = cd$N,
    replications = length(reps), errors = sum(err), not_converged = sum(nonconv), scored = R,
    em_fallback = sum(map_lgl(ok, ~ isTRUE(.x$stage1$em_fallbacks > 0))),
    fit_seconds_median = median(map_dbl(ok, ~ .x$stage1$seconds)),
    rho_female = cd$rho[1], rho_age = cd$rho[2], cor_female_age = cd$cor_female_age,
    # Stage 1
    lambda_rmse = sqrt(mean((lambda - rep(1, R) %o% cd$gen$lambda)^2)),
    omega_bias_female = mean(omega[, 1]) - cd$gen$omega[1], omega_bias_age = mean(omega[, 2]) - cd$gen$omega[2],
    omega_abs_bias = mean_abs_bias(omega, cd$gen$omega),
    omega_coverage = mean(abs(omega - rep(1, R) %o% cd$gen$omega) <= qnorm(0.975) * omega_se),
    # impact
    impact_bias_female = mean(imp[, 1]) - tr$alpha[1], impact_bias_age = mean(imp[, 2]) - tr$alpha[2],
    impact_abs_bias = mean_abs_bias(imp, tr$alpha),
    impact_se_sd_ratio = mean(colMeans(imp_se) / apply(imp, 2, sd)),
    impact_coverage = mean(imp_cov), impact_coverage_mcse = mcse(imp_cov),
    impact_coverage_female = mean(imp_cov[, 1]), impact_coverage_age = mean(imp_cov[, 2]),
    # item-covariate effects
    effects_abs_bias = mean_abs_bias(eff, eff_truth),
    effects_coverage = mean(eff_cov), effects_coverage_mcse = mcse(eff_cov), effects_min_coverage = min(colMeans(eff_cov)),
    effects_se_sd_ratio = mean(colMeans(eff_se) / apply(eff, 2, sd)),
    effects_max_bias_over_sd = max(bias_over_sd(eff, eff_truth)),
    effects_power = if (any(eff_truth != 0)) mean(eff_rej[, eff_truth != 0]) else NA_real_,
    joint_rejection_female = mean(joint_rej[, 1]), joint_rejection_age = mean(joint_rej[, 2]),
    # residual and total DIF
    residual_abs_bias = mean_abs_bias(res, eps),
    residual_coverage = mean(res_cov), residual_coverage_mcse = mcse(res_cov),
    residual_coverage_null = mean(res_cov[, true_zero]),
    residual_coverage_dif = if (any(!true_zero)) mean(res_cov[, !true_zero]) else NA_real_,
    residual_type1 = mean(res_rej[, true_zero]),
    residual_power = if (any(!true_zero)) mean(res_rej[, !true_zero]) else NA_real_,
    bh_fdr = mean(fdp), bh_power = if (any(!true_zero)) mean(flag[, !true_zero]) else NA_real_,
    total_coverage = mean(tot_cov),
    # mean standard errors (for comparing precision across conditions)
    impact_mean_se = mean(imp_se), effects_mean_se = mean(eff_se),
    residual_mean_se = mean(stack(ok, ~ .x$residual$se)))
  list(overview = overview, terms = terms, params = params)
}

s <- compact(map(conds, summarize_condition))
overview <- map_dfr(s, "overview"); terms <- map_dfr(s, "terms"); params <- map_dfr(s, "params")
# Precision relative to C13, which differs from C14 only in the correlation
# of the person covariates.
if ("C13" %in% overview$condition) {
  c13 <- overview |> filter(condition == "C13")
  overview <- overview |>
    mutate(impact_se_ratio_to_C13 = impact_mean_se / c13$impact_mean_se,
           effects_se_ratio_to_C13 = effects_mean_se / c13$effects_mean_se,
           residual_se_ratio_to_C13 = residual_mean_se / c13$residual_mean_se)
}
saveRDS(list(overview = overview, terms = terms, params = params, version = version_stamp()),
        results_path("main", "summary.rds"))
write_csv(overview, results_path("main", "summary.csv"))

tab <- results_path("main", "tables.md")
start_tables(tab, "Simulation study of the full procedure")

# Tables 1 and 2 (main text): conditions grouped by the share of residual DIF,
# then by J and N within a group.
order_rows <- function(d) d |>
  mutate(group = factor(group, levels = names(GROUP_LABELS))) |>
  arrange(group, desc(J), N)
lead_cols <- function(d) d |> transmute(Group = GROUP_LABELS[as.character(group)], Condition = condition, J, N)
table1 <- overview |> order_rows() |>
  (\(d) bind_cols(lead_cols(d), d |> transmute(
    `Impact: bias` = impact_abs_bias, `Impact: cov.` = impact_coverage,
    `Var. impact: bias` = omega_abs_bias, `Var. impact: cov.` = omega_coverage,
    `Effects: bias` = effects_abs_bias, `Effects: cov.` = effects_coverage)))()
write_table(table1, paste("Table 1. Impact and item-covariate effects, by condition. Bias: absolute bias,",
                          "averaged over the parameters of a kind (latent SD units; log variance for the",
                          "variance impact); cov.: coverage of 95% intervals (Wald for the variance impact)."), tab)
table2 <- overview |> order_rows() |>
  (\(d) bind_cols(lead_cols(d), d |> transmute(
    Bias = residual_abs_bias, Coverage = residual_coverage, `Type I` = residual_type1,
    FDR = bh_fdr, `BH power` = bh_power)))()
write_table(table2, paste("Table 2. Residual DIF, by condition. Bias: absolute bias, averaged over all",
                          "cells (latent SD units); coverage of 95% intervals over all cells; Type I: rejection",
                          "rate at p < .05 for cells without residual DIF; FDR and power: Benjamini-Hochberg at 5%."), tab)

show <- function(cols, title) write_table(overview |> order_rows() |> select(label, all_of(cols)), title, tab)
show(c("J", "N", "rho_female", "rho_age", "cor_female_age", "replications", "errors", "not_converged",
       "em_fallback", "fit_seconds_median"), "Conditions and run")
show(c("lambda_rmse", "omega_bias_female", "omega_bias_age", "omega_coverage"),
     "Stage 1: slopes and log-variance impact")
show(c("impact_bias_female", "impact_bias_age", "impact_se_sd_ratio", "impact_coverage_female", "impact_coverage_age"),
     "Impact on the latent mean")
show(c("effects_coverage", "effects_min_coverage", "effects_se_sd_ratio", "effects_max_bias_over_sd",
       "effects_power", "joint_rejection_female", "joint_rejection_age"),
     "Item-covariate effects (pooled over terms)")
show(c("residual_coverage_null", "residual_coverage_dif", "residual_type1", "residual_power", "bh_fdr", "bh_power",
       "total_coverage"), "Residual and total DIF")
if ("impact_se_ratio_to_C13" %in% names(overview))
  show(c("impact_se_ratio_to_C13", "effects_se_ratio_to_C13", "residual_se_ratio_to_C13"),
       "Mean standard errors relative to C13 (C14 differs from C13 only in the correlation of the person covariates)")
write_table(terms, "Item-covariate effects by term", tab)

# Figure (main text): coverage by N, grouped by the share of residual DIF.
# Points: coverage averaged over the parameters of a kind; bars: 95% Monte
# Carlo intervals (+/- 1.96 Monte Carlo SEs of that average). The three sample
# sizes are evenly spaced (each roughly doubles the last). C13 and C14 sit
# right of N = 1,190, C13 first, in every panel.
offset <- c(`10%.267` = -0.12, `10%.40` = -0.04, `30%.267` = 0.04, `30%.40` = 0.12,
            C13 = 0.22, C14 = 0.30)
fig <- overview |>
  select(condition, group, J, N, impact = impact_coverage, effects = effects_coverage, residual = residual_coverage,
         impact_mcse = impact_coverage_mcse, effects_mcse = effects_coverage_mcse,
         residual_mcse = residual_coverage_mcse) |>
  pivot_longer(c(impact, effects, residual), names_to = "quantity", values_to = "coverage") |>
  mutate(mcse = case_when(quantity == "impact" ~ impact_mcse, quantity == "effects" ~ effects_mcse,
                          TRUE ~ residual_mcse),
         lo = coverage - 1.96 * mcse, hi = coverage + 1.96 * mcse,
         key = if_else(group == "PREVIC", condition, paste(group, J, sep = ".")),
         x = match(N, c(600, 1190, 2400)) + offset[key],
         Group = factor(GROUP_LABELS[group], levels = GROUP_LABELS),
         `Test length` = factor(paste("J =", J), levels = c("J = 267", "J = 40")),
         quantity = factor(quantity, levels = c("impact", "effects", "residual"),
                           labels = c("Mean impact", "Item-covariate effects", "Residual DIF")))
group_colours <- c("#2a78d6", "#eb6834", "grey35") |> set_names(GROUP_LABELS)
p <- ggplot(fig, aes(x, coverage, colour = Group, shape = `Test length`)) +
  geom_hline(yintercept = 0.95, linetype = 2, colour = "grey40") +
  geom_line(data = ~ filter(.x, group != "PREVIC"), aes(group = key, linetype = Group), linewidth = 0.5) +
  geom_linerange(aes(ymin = lo, ymax = hi), linewidth = 0.4) +
  geom_point(size = 2.2) +
  geom_text(data = ~ filter(.x, group == "PREVIC", quantity == "Mean impact"), aes(y = hi, label = condition),
            colour = "grey35", size = 2.6, vjust = -0.6, show.legend = FALSE) +
  facet_wrap(~ quantity) +
  scale_x_continuous(breaks = 1:3, labels = c("600", "1,190", "2,400")) +
  scale_y_continuous(breaks = seq(0.80, 1, by = 0.05)) +
  coord_cartesian(xlim = c(0.75, 3.4), ylim = c(0.80, 1.00), expand = FALSE) +
  scale_colour_manual(values = group_colours, limits = unname(GROUP_LABELS), name = NULL) +
  scale_linetype_manual(values = c(1, 2, 0) |> set_names(GROUP_LABELS), limits = unname(GROUP_LABELS), name = NULL) +
  scale_shape_manual(values = c(16, 17), name = NULL) +
  labs(x = "Sample size N", y = "Coverage of 95% intervals") +
  theme(legend.position = "bottom", panel.grid.minor = element_blank(), legend.box = "vertical",
        legend.margin = margin(0, 0, 0, 0))
ggsave(results_path("main", "fig_coverage_by_N.png"), p, width = 9, height = 4.4, dpi = 300)
cat("\nWritten:", tab, "\n")
