# ─────────────────────────────────────────────────────────────────────────────
# 02. The PREVIC analysis (the empirical example).
#
# Model: person covariates female and standardized age, each in the latent
# mean, the latent log-variance and every word's difficulty; item covariates
# age of acquisition (AoA; standardized over words) and part of speech
# (effect-coded, with the noun effect implied). The reference person is a boy
# of average age, with latent mean 0 and variance 1. DIF and item-covariate
# effects are shifts in difficulty in latent-SD units, positive = harder for
# girls or for older children. All settings are the package defaults
# (10,000 bootstrap draws, threshold centering, symmetric intervals,
# Benjamini-Hochberg flags at 5%).
#
# Output (results/previc/):
#   previc_fit.rds                     the fitted model and the diagnostics
#   previc_item_dif.csv                item-level results
#   tables.md, fig_residual_dif.png/.pdf   tables and figure for the paper
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")
pv <- readRDS(results_path("previc", "previc_data.rds"))
covariates <- c("female", "age")

# ── fit ─────────────────────────────────────────────────────────────────────
ctrl <- mnlfa_control(item_omit = list(pos = "noun"), seed = 2023)
fit <- mnlfa_ic(pv$responses, pv$persons, ~ female + age,
                item_data = pv$items, item = ~ aoa + pos, control = ctrl)

# Diagnostics: how many same-signed residual-DIF words each group of words
# could absorb (tolerance), and the Stage-2 design report.
diagnostics <- diagnose(fit)

saveRDS(list(fit = fit, diagnostics = diagnostics, version = version_stamp()),
        results_path("previc", "previc_fit.rds"))
print(summary(fit))
cat(sprintf("\nRun time: Stage 1 %.0f s, Stage 3 %.0f s\n", fit$timing[["stage1"]], fit$timing[["stage3"]]))

# ── item-level results ──────────────────────────────────────────────────────
inf <- fit$inference
item_info <- pv$items |> mutate(item_no = row_number()) |> select(item_no, item, english, pos, aoa)
item_dif <- tibble(item_no = inf$residual$item, covariate = inf$residual$covariate,
                   total = inf$total$est, total_se = inf$total$se, total_p = inf$total$p,
                   residual = inf$residual$est, residual_se = inf$residual$se,
                   residual_ci_low = inf$residual$ci_low, residual_ci_high = inf$residual$ci_high,
                   residual_p = inf$residual$p, residual_p_bh = inf$residual$p_bh, flag = inf$residual$flag) |>
  mutate(covariate = factor(covariate, levels = covariates), explained = total - residual) |>
  left_join(item_info, by = "item_no") |>
  relocate(item, english, pos, aoa, covariate)
write_csv(item_dif, results_path("previc", "previc_item_dif.csv"))

# print off inference for total DIF effects
total_dif <- dif_table(fit, type = "total")

# ── tables ──────────────────────────────────────────────────────────────────
tab <- results_path("previc", "tables.md")
start_tables(tab, "PREVIC analysis")

s <- summary(fit)
write_table(s$impact, "Impact on the latent mean (latent SD per unit of the person covariate)", tab)
write_table(s$variance, "Impact on the latent log-variance (Stage-1 Wald intervals)", tab)
write_table(s$effects, "Item-covariate effects (difficulty shifts in latent SD, + = harder; part of speech effect-coded)", tab)
write_table(s$joint, "Joint tests of part of speech", tab)
write_table(s$category_impact, "Impact for a word of each class without residual DIF", tab)

# How much of the variation in total DIF across words do the item
# covariates explain? Raw share, and a share corrected for estimation noise
# (the variance of the total-DIF estimates minus their mean squared SE).
write_table(item_dif |> group_by(covariate) |>
              summarise(sd_total = sd(total), sd_explained = sd(explained),
                        share_explained = var(explained) / var(total),
                        share_explained_noise_corrected = var(explained) / (var(total) - mean(total_se^2)),
                        .groups = "drop"),
            "Decomposition of total DIF across words", tab)

write_table(item_dif |> group_by(covariate) |>
              summarise(flagged = sum(flag), harder = sum(flag & residual > 0), easier = sum(flag & residual < 0),
                        .groups = "drop"),
            "Residual DIF flags (BH 5% over all word x covariate cells)", tab)
write_table(item_dif |> filter(flag) |> count(covariate, pos, direction = if_else(residual > 0, "harder", "easier")),
            "Flagged residual DIF by part of speech and direction", tab)
write_table(item_dif |> filter(flag) |> arrange(covariate, pos, residual) |>
              select(covariate, pos, item, english, total, explained, residual, residual_ci_low, residual_ci_high,
                     residual_p_bh),
            "Flagged words", tab)

write_table(diagnostics$tolerance,
            "Tolerance: same-signed residual-DIF words each group could absorb, all other words DIF-free", tab)

# ── figure: residual DIF around the DIF explained by the item covariates ────
source("R/previc_figure.R")
p <- previc_figure(item_dif, inf$category_effects)
p
ggsave(results_path("previc", "fig_residual_dif.png"), p, width = 9, height = 4.8, dpi = 300)
ggsave(results_path("previc", "fig_residual_dif.pdf"), p, width = 9, height = 4.8)

cat("\nWritten:", results_path("previc"), "\n")
