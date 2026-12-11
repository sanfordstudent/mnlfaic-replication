# ─────────────────────────────────────────────────────────────────────────────
# Tables (markdown) and figures (PNG) of the Stage 2-3 study, from
# results/development/stage23_summary.rds (written by stage23_summarize()).
#   Run from the replication folder:  Rscript development/stage23_tables.R
# Output: results/development/stage23_report/tables.md, tables.tex (Tables 1
# and 2 for the supplement) and fig*.png
# ─────────────────────────────────────────────────────────────────────────────

suppressMessages({ library(ggplot2); library(knitr) })
s  <- readRDS("results/development/stage23_summary.rds")
ov <- s$overview; L <- s$long; P <- s$per_rep
out_dir <- "results/development/stage23_report"; dir.create(out_dir, showWarnings = FALSE)
tab_file <- file.path(out_dir, "tables.md"); cat("", file = tab_file)
emit <- function(title, df, digits = 3) {
  cat(sprintf("\n### %s\n\n", title), file = tab_file, append = TRUE)
  cat(paste(kable(df, format = "pipe", digits = digits, row.names = FALSE), collapse = "\n"),
      "\n", file = tab_file, append = TRUE)
}
methods <- c("null", "estimate", "thr_sqrt2loglogN", "thr_sqrtlogN", "thr_fixed3", "thr_bonferroni", "oracle")
mlab <- c(null = "Null-centered", estimate = "Estimate-centered", thr_sqrt2loglogN = "Threshold √(2 log log N)",
          thr_sqrtlogN = "Threshold √(log N)", thr_fixed3 = "Threshold κ = 3", thr_bonferroni = "Threshold √(2 log JC)",
          oracle = "Oracle")
main <- ov                                                      # the 72 factorial conditions
Lm   <- L[L$cond_id %in% unique(main$cond_id), ]

# ── Table 1: overall, by method ─────────────────────────────────────────────
eff <- Lm[Lm$quantity == "effects", ]; imp <- Lm[Lm$quantity == "alpha", ]; res <- Lm[Lm$quantity == "eps", ]
t1_rows <- function(imp, eff, ...) do.call(rbind, lapply(methods, function(m) data.frame(
  ..., Method = mlab[[m]],
  `Impact cov. (sym)` = mean(imp$cover_sym[imp$method == m]), `Impact cov. (eq)` = mean(imp$cover_eq[imp$method == m]),
  `Effects cov. (sym)` = mean(eff$cover_sym[eff$method == m]), `Effects cov. (eq)` = mean(eff$cover_eq[eff$method == m]),
  `Effects: 5th pct. cov. (sym)` = unname(quantile(eff$cover_sym[eff$method == m], 0.05)),
  `Effects SE/SD` = median(eff$mean_se[eff$method == m] / eff$emp_sd[eff$method == m]),
  `Effects width (sym)` = mean(eff$width_sym[eff$method == m]),
  check.names = FALSE)))
t1 <- t1_rows(imp, eff)
emit("Table 1. Coverage and calibration for impact and item-covariate effects, averaged over the 72 factorial conditions", t1)
# Table 1b: the same, by share of items with residual DIF (36 conditions each)
t1b <- do.call(rbind, lapply(sort(unique(main$share)), function(sh)
  t1_rows(imp[imp$share == sh, ], eff[eff$share == sh, ], Share = sh)))
emit("Table 1b. Impact and item-covariate effects by share of items with residual DIF, averaged over the 36 factorial conditions with each share", t1b)

# ── Table 2: residual DIF, by share of items with residual DIF ──────────────
share_of <- setNames(main$share, main$cond_id)
t2 <- do.call(rbind, lapply(sort(unique(main$share)), function(sh) do.call(rbind, lapply(methods, function(m) {
  r <- res[res$method == m & res$share == sh, ]
  p <- P[P$method == m & P$cond_id %in% unique(main$cond_id) & share_of[as.character(P$cond_id)] == sh, ]
  data.frame(Share = sh, Method = mlab[[m]], `Cov. (DIF = 0)` = mean(r$cover_sym[r$true_zero]),
             `Cov. (DIF ≠ 0)` = mean(r$cover_sym[!r$true_zero]),
             `Type I (p < .05)` = mean(r$reject[r$true_zero]), `Power (p < .05)` = mean(r$reject[!r$true_zero]),
             `BH FDR` = mean(p$fdp), `BH power` = mean(p$power_bh, na.rm = TRUE), check.names = FALSE)
}))))
emit("Table 2. Residual-DIF inference by share of items with residual DIF, averaged over the 36 factorial conditions with each share (symmetric intervals)", t2)

# ── LaTeX: Tables 1 and 2 for the supplement ────────────────────────────────
tex_lab <- c(null = "Null-centered", estimate = "Estimate-centered", thr_sqrt2loglogN = "Threshold $\\sqrt{2\\log\\log N}$",
             thr_sqrtlogN = "Threshold $\\sqrt{\\log N}$", thr_fixed3 = "Threshold $\\kappa = 3$",
             thr_bonferroni = "Threshold $\\sqrt{2\\log(JC)}$", oracle = "Oracle")
default <- "thr_sqrt2loglogN"
f3 <- function(x) sub("^0", "", sprintf("%.3f", x))             # .946
f2 <- function(x) sub("^0", "", sprintf("%.2f", x))             # .50
tex_row <- function(m, cells) {
  if (m == default) cells <- sprintf("\\textbf{%s}", cells)
  sprintf("            %-34s & %s \\\\", tex_lab[[m]], paste(cells, collapse = " & "))
}
shares <- sort(unique(main$share))
tex1 <- c(
  "% Written by development/stage23_tables.R from results/development/stage23_summary.rds.",
  "\\begin{table}[H]", "    \\begin{threeparttable}",
  "        \\caption{Stage 2--3 study: impact and item-covariate effects by procedure and share of items with residual DIF, averaged over the 36 factorial conditions with each share.}",
  "        \\label{tab:s-stage23}", "        \\centering", "        \\small", "        \\setlength{\\tabcolsep}{4pt}",
  "        \\begin{tabular}{lcccccccc}", "            \\toprule",
  sprintf("             & \\multicolumn{4}{c}{%d\\%% residual DIF} & \\multicolumn{4}{c}{%d\\%% residual DIF} \\\\",
          round(100 * shares[1]), round(100 * shares[2])),
  "            \\cmidrule(lr){2-5} \\cmidrule(lr){6-9}",
  "             & Impact & \\multicolumn{3}{c}{Item-covariate effects} & Impact & \\multicolumn{3}{c}{Item-covariate effects} \\\\",
  "            \\cmidrule(lr){2-2} \\cmidrule(lr){3-5} \\cmidrule(lr){6-6} \\cmidrule(lr){7-9}",
  "            Center & Cov. & Cov. & 5th pct. & SE/SD & Cov. & Cov. & 5th pct. & SE/SD \\\\", "            \\midrule",
  sapply(methods, function(m) tex_row(m, unlist(lapply(shares, function(sh) with(t1b[t1b$Share == sh & t1b$Method == mlab[[m]], ], c(
    f3(`Impact cov. (sym)`), f3(`Effects cov. (sym)`), f3(`Effects: 5th pct. cov. (sym)`),
    sprintf("%.2f", `Effects SE/SD`))))))),
  "            \\bottomrule", "        \\end{tabular}", "        \\begin{tablenotes}", "            \\small",
  "            \\item \\textit{Note.} Coverage of symmetric 95\\% intervals, pooled over the cells of the 36 conditions with each share (1,000 replications each). 5th pct.: 5th percentile of coverage over the $36 \\times 8$ condition-by-effect cells. SE/SD: mean bootstrap standard error over the empirical standard deviation of the estimates. The default is in bold.",
  "        \\end{tablenotes}", "    \\end{threeparttable}", "\\end{table}")
tex2 <- c(
  "", "\\begin{table}[H]", "    \\begin{threeparttable}",
  "        \\caption{Stage 2--3 study: residual DIF by procedure and share of items with residual DIF, averaged over the 36 factorial conditions with each share.}",
  "        \\label{tab:s-stage23-resid}", "        \\centering", "        \\small", "        \\setlength{\\tabcolsep}{4pt}",
  "        \\begin{tabular}{lcccccccccc}", "            \\toprule",
  sprintf("             & \\multicolumn{5}{c}{%d\\%% residual DIF} & \\multicolumn{5}{c}{%d\\%% residual DIF} \\\\",
          round(100 * shares[1]), round(100 * shares[2])),
  "            \\cmidrule(lr){2-6} \\cmidrule(lr){7-11}",
  "             & \\multicolumn{2}{c}{Coverage} & & & & \\multicolumn{2}{c}{Coverage} & & & \\\\",
  "            \\cmidrule(lr){2-3} \\cmidrule(lr){7-8}",
  "            Center & 0 & $\\neq 0$ & Type I & FDR & Power & 0 & $\\neq 0$ & Type I & FDR & Power \\\\",
  "            \\midrule",
  sapply(methods, function(m) tex_row(m, unlist(lapply(shares, function(sh) with(t2[t2$Share == sh & t2$Method == mlab[[m]], ], c(
    f3(`Cov. (DIF = 0)`), f3(`Cov. (DIF ≠ 0)`), f3(`Type I (p < .05)`), f3(`BH FDR`), f2(`BH power`))))))),
  "            \\bottomrule", "        \\end{tabular}", "        \\begin{tablenotes}", "            \\small",
  "            \\item \\textit{Note.} Coverage of symmetric 95\\% intervals, pooled over the cells of the 36 conditions with each share (1,000 replications each). Coverage 0 and $\\neq 0$: cells without and with residual DIF. Type I: rejection rate at $p < .05$ for cells without residual DIF. FDR and Power: Benjamini--Hochberg at 5\\%. The default is in bold.",
  "        \\end{tablenotes}", "    \\end{threeparttable}", "\\end{table}")
writeLines(enc2utf8(c(tex1, tex2)), file.path(out_dir, "tables.tex"), useBytes = TRUE)

# ── Table 3: effects coverage (symmetric) by design factor, key methods ─────
key <- c("null", "estimate", "thr_sqrt2loglogN", "thr_sqrtlogN", "thr_fixed3", "oracle")
fac_tab <- function(fac, lab) {
  lv <- sort(unique(main[[fac]]))
  do.call(rbind, lapply(lv, function(v) {
    d <- main[main[[fac]] == v, ]
    cbind(data.frame(Factor = lab, Level = as.character(v)),
          as.data.frame(t(sapply(key, function(m) mean(d$effects_cover_sym[d$method == m])))))
  }))
}
t3 <- rbind(fac_tab("J", "J (items)"), fac_tab("N", "N (persons)"), fac_tab("share", "Residual-DIF share"),
            fac_tab("size", "Residual-DIF size"), fac_tab("balance", "Share positive"))
names(t3)[-(1:2)] <- mlab[key]
emit("Table 3. Item-covariate effects: symmetric-interval coverage by design factor (marginal means)", t3)

# ── Table 4: the hardest cells: J x share x balance ─────────────────────────
t4 <- do.call(rbind, lapply(split(main, list(main$J, main$share, main$balance), drop = TRUE), function(d) {
  cbind(data.frame(J = d$J[1], Share = d$share[1], `Share positive` = d$balance[1], check.names = FALSE),
        as.data.frame(t(sapply(c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle"),
                               function(m) mean(d$effects_cover_sym[d$method == m])))))
}))
t4 <- t4[order(t4$J, t4$Share, t4$`Share positive`), ]; names(t4)[4:7] <- mlab[c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle")]
emit("Table 4. Item-covariate effects: symmetric coverage by test length, residual-DIF share, and sign balance", t4)

# ── Table 5: impact ─────────────────────────────────────────────────────────
t5 <- do.call(rbind, lapply(split(main[main$method == "thr_sqrt2loglogN", ], list(main$J[main$method == "thr_sqrt2loglogN"],
      main$share[main$method == "thr_sqrt2loglogN"], main$balance[main$method == "thr_sqrt2loglogN"]), drop = TRUE), function(d) {
  a <- imp[imp$method == "thr_sqrt2loglogN" & imp$cond_id %in% d$cond_id, ]
  data.frame(J = d$J[1], Share = d$share[1], `Share positive` = d$balance[1],
             `Bias/SD female` = mean((a$bias / a$emp_sd)[a$term == "female"]),
             `Bias/SD age` = mean((a$bias / a$emp_sd)[a$term == "age"]),
             `SE/SD` = mean(a$mean_se / a$emp_sd), `Coverage (sym)` = mean(a$cover_sym), check.names = FALSE)
}))
t5 <- t5[order(t5$J, t5$Share, t5$`Share positive`), ]
emit("Table 5. Impact (latent-mean differences): estimator bias (in SDs), SE calibration, and coverage; threshold √(2 log log N), symmetric intervals", t5)

# ── Table 6: threshold selection accuracy ───────────────────────────────────
t6 <- do.call(rbind, lapply(c("thr_sqrt2loglogN", "thr_sqrtlogN", "thr_fixed3", "thr_bonferroni"), function(m) {
  do.call(rbind, lapply(c("large", "boundary", "mixed"), function(sz) {
    ids <- main$cond_id[main$method == m & main$size == sz]
    p <- P[P$method == m & P$cond_id %in% ids, ]
    cells <- sapply(ids, function(i) { cd <- main[main$cond_id == i & main$method == m, ][1, ]; cd$J * 2 })
    data.frame(Method = mlab[[m]], Size = sz, `Exact zero set recovered` = mean(p$zero_set_correct),
               `True DIF treated as 0 (per rep)` = mean(p$false_zero), `Null DIF kept nonzero (per rep)` = mean(p$false_nonzero),
               check.names = FALSE)
  }))
}))
emit("Table 6. Threshold selection: how often the centering zeroes exactly the true set of DIF-free cells", t6, 2)

# ── Table 7: coverage vs estimator bias ─────────────────────────────────────
ie <- Lm[Lm$quantity %in% c("alpha", "effects"), ]
ie$band <- cut(abs(ie$bias / ie$emp_sd), c(-Inf, 0.25, 0.5, 1, Inf), labels = c("< 0.25", "0.25–0.5", "0.5–1", "> 1"))
t7 <- do.call(rbind, lapply(c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle"), function(m) {
  d <- ie[ie$method == m, ]
  data.frame(Method = mlab[[m]], Band = levels(ie$band), Cells = as.vector(table(d$band)),
             `Coverage (eq)` = as.vector(tapply(d$cover_eq, d$band, mean)),
             `Coverage (sym)` = as.vector(tapply(d$cover_sym, d$band, mean)), check.names = FALSE)
}))
emit("Table 7. Impact and item-covariate effects: coverage by the size of the point estimator's bias (|bias| / empirical SD)", t7)

# ── Table 8: coverage vs the identification margin rho ─────────────────────
cs <- readRDS("results/development/conditions.rds")
rho <- data.frame(cond_id = sapply(cs$conditions, `[[`, "id"), rho_max = sapply(cs$conditions, function(cd) max(cd$rho)))
mr <- merge(main, rho)
mr$rho_band <- cut(mr$rho_max, c(0, 0.2, 0.4, 0.6, 1), labels = c("≤ 0.2", "0.2–0.4", "0.4–0.6", "> 0.6"))
t8 <- do.call(rbind, lapply(levels(mr$rho_band), function(b) {
  d <- mr[mr$rho_band == b, ]
  cbind(data.frame(`Margin ρ (max over covariates)` = b, Conditions = length(unique(d$cond_id)), check.names = FALSE),
        as.data.frame(t(sapply(c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle"),
                               function(m) mean(d$effects_cover_sym[d$method == m])))),
        data.frame(`Impact cov. (√(2 log log N))` = mean(d$impact_cover_sym[d$method == "thr_sqrt2loglogN"]), check.names = FALSE))
}))
names(t8)[3:6] <- mlab[c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle")]
emit(sprintf("Table 8. Item-covariate effects (symmetric coverage) by the identification margin ρ of the true residual-DIF pattern (correlation of ρ with √(2 log log N) coverage across conditions: %.2f)",
             cor(mr$rho_max[mr$method == "thr_sqrt2loglogN"], mr$effects_cover_sym[mr$method == "thr_sqrt2loglogN"])), t8)

# ── Tables 9 and 10: p-values on the logit scale (used) vs. the difficulty scale ─
# (only for runs that recorded both; the research-code run did not)
if ("resid_typeI_diff" %in% names(main) && !all(is.na(main$resid_typeI_diff))) {
  t9 <- do.call(rbind, lapply(sort(unique(main$share)), function(sh) do.call(rbind, lapply(methods, function(m) {
    r <- res[res$method == m & res$share == sh, ]
    p <- P[P$method == m & P$cond_id %in% unique(main$cond_id) & share_of[as.character(P$cond_id)] == sh, ]
    data.frame(Share = sh, Method = mlab[[m]],
               `Type I, logit` = mean(r$reject[r$true_zero]), `Type I, difficulty` = mean(r$reject_diff[r$true_zero]),
               `Power, logit` = mean(r$reject[!r$true_zero]), `Power, difficulty` = mean(r$reject_diff[!r$true_zero]),
               `BH FDR, logit` = mean(p$fdp), `BH FDR, difficulty` = mean(p$fdp_diff),
               `BH power, logit` = mean(p$power_bh, na.rm = TRUE), `BH power, difficulty` = mean(p$power_bh_diff, na.rm = TRUE),
               check.names = FALSE)
  }))))
  emit("Table 9. Residual DIF: p-values on the logit scale (used by the package) vs. the difficulty scale, by share of items with residual DIF", t9)
  # by the generating slope of the cell's item (thirds over all cells), default method
  r <- res[res$method == "thr_sqrt2loglogN", ]
  r$Slope <- cut(r$slope, quantile(r$slope, 0:3 / 3), include.lowest = TRUE, labels = c("low", "middle", "high"))
  t10 <- do.call(rbind, lapply(levels(r$Slope), function(b) {
    d <- r[r$Slope == b, ]
    data.frame(`Item slope (thirds)` = b, Cells = length(unique(paste(d$cond_id, d$cell))),
               `Type I, logit` = mean(d$reject[d$true_zero]), `Type I, difficulty` = mean(d$reject_diff[d$true_zero]),
               `Power, logit` = mean(d$reject[!d$true_zero]), `Power, difficulty` = mean(d$reject_diff[!d$true_zero]),
               `BH flag rate, DIF ≠ 0, logit` = mean(d$flag[!d$true_zero]),
               `BH flag rate, DIF ≠ 0, difficulty` = mean(d$flag_diff[!d$true_zero]), check.names = FALSE)
  }))
  emit("Table 10. Residual DIF by the item's slope: logit- vs. difficulty-scale p-values, threshold √(2 log log N)", t10)
}

# ── Figures ─────────────────────────────────────────────────────────────────
th <- theme_minimal(base_size = 11) + theme(panel.grid.minor = element_blank())
# Figure 1: one panel per share of items with residual DIF, the design factor
# that separates the low-coverage cells. No title: the supplement's caption
# describes it.
d1 <- eff[eff$method %in% methods, ]; d1$Method <- factor(mlab[d1$method], levels = rev(mlab[methods]))
d1$Share <- factor(sprintf("%d%% of items with residual DIF", round(100 * d1$share)))
g1 <- ggplot(d1, aes(x = cover_sym, y = Method)) +
  geom_vline(xintercept = 0.95, linetype = 2, colour = "grey40") +
  geom_boxplot(outlier.size = 0.6, fill = "grey92") +
  facet_wrap(~ Share) +
  labs(x = "Coverage of nominal 95% symmetric intervals", y = NULL) + th
ggsave(file.path(out_dir, "fig1_effects_coverage_by_method.png"), g1, width = 9, height = 4.5, dpi = 150)

d2 <- main[main$method %in% c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle", "null"), ]
d2$Method <- factor(mlab[d2$method], levels = mlab[c("null", "thr_fixed3", "thr_sqrt2loglogN", "oracle", "estimate")])
d2$panel <- sprintf("J = %d, %d%% residual DIF", d2$J, round(100 * d2$share))
d2$Balance <- ifelse(d2$balance == 0.5, "balanced", "lopsided (75% +)")
g2 <- ggplot(d2, aes(x = factor(N), y = effects_cover_sym, colour = Method, group = Method)) +
  geom_hline(yintercept = 0.95, linetype = 2, colour = "grey40") +
  stat_summary(fun = mean, geom = "line") + stat_summary(fun = mean, geom = "point") +
  facet_grid(Balance ~ panel) +
  labs(x = "N (persons)", y = "Mean coverage (symmetric), 8 effects",
       title = "Item-covariate effects: coverage by N, test length, DIF share, and sign balance",
       subtitle = "Averaged over residual-DIF size") + th + theme(legend.position = "bottom")
ggsave(file.path(out_dir, "fig2_effects_coverage_by_condition.png"), g2, width = 10, height = 6, dpi = 150)

d3 <- imp[imp$method == "estimate", ]
d3 <- merge(d3, unique(main[, c("cond_id", "share", "balance", "size")]), by = "cond_id", suffixes = c("", ".c"))
d3$Balance <- ifelse(d3$balance == 0.5, "balanced", "lopsided")
g3 <- ggplot(d3, aes(x = interaction(Balance, sprintf("%d%%", round(100 * d3$share)), sep = "\n"), y = bias / emp_sd, colour = term)) +
  geom_hline(yintercept = 0, colour = "grey40") +
  geom_point(position = position_jitterdodge(jitter.width = 0.15, dodge.width = 0.5), alpha = 0.7) +
  facet_wrap(~ sprintf("J = %d", J)) +
  labs(x = "Sign balance and share of residual DIF", y = "Bias of the impact estimate (in empirical SDs)", colour = "Impact",
       title = "Impact: bias of the point estimator by residual-DIF pattern",
       subtitle = "Each point is one condition (N and size vary within a group)") + th
ggsave(file.path(out_dir, "fig3_impact_bias.png"), g3, width = 9, height = 4.5, dpi = 150)

d4 <- res[res$method %in% methods & res$true_zero, ]
d4 <- aggregate(reject ~ method + cond_id, d4, mean)
d4$Method <- factor(mlab[d4$method], levels = rev(mlab[methods]))
fd <- aggregate(fdp ~ method + cond_id, P[P$cond_id %in% unique(main$cond_id), ], mean)
fd$Method <- factor(mlab[fd$method], levels = rev(mlab[methods]))
d4l <- rbind(data.frame(Method = d4$Method, value = d4$reject, what = "Type I error (p < .05), DIF-free cells"),
             data.frame(Method = fd$Method, value = fd$fdp, what = "False discovery rate, BH at 5%"))
g4 <- ggplot(d4l, aes(x = value, y = Method)) + geom_vline(xintercept = 0.05, linetype = 2, colour = "grey40") +
  geom_boxplot(outlier.size = 0.6, fill = "grey92") + facet_wrap(~ what, scales = "free_x") +
  labs(x = "Rate across the 72 conditions", y = NULL, title = "Residual DIF: error control") + th
ggsave(file.path(out_dir, "fig4_residual_error_control.png"), g4, width = 9, height = 4.5, dpi = 150)

d5 <- ie[ie$method %in% c("estimate", "thr_sqrt2loglogN", "thr_fixed3", "oracle"), ]
d5 <- rbind(data.frame(d5[, c("method", "band")], cover = d5$cover_eq, shape = "equal-tailed"),
            data.frame(d5[, c("method", "band")], cover = d5$cover_sym, shape = "symmetric"))
d5$Method <- factor(mlab[d5$method], levels = mlab[c("thr_fixed3", "thr_sqrt2loglogN", "oracle", "estimate")])
g5 <- ggplot(d5, aes(x = band, y = cover, colour = Method, group = Method)) +
  geom_hline(yintercept = 0.95, linetype = 2, colour = "grey40") +
  stat_summary(fun = mean, geom = "line") + stat_summary(fun = mean, geom = "point") + facet_wrap(~ shape) +
  labs(x = "|bias| of the point estimate, in empirical SDs", y = "Mean coverage",
       title = "Impact and item-covariate effects: coverage vs. the estimator's own bias") + th +
  theme(legend.position = "bottom")
ggsave(file.path(out_dir, "fig5_coverage_vs_bias.png"), g5, width = 9, height = 4.5, dpi = 150)

d6 <- mr[mr$method %in% c("thr_sqrt2loglogN", "thr_fixed3", "oracle", "estimate"), ]
d6$Method <- factor(mlab[d6$method], levels = mlab[c("thr_fixed3", "thr_sqrt2loglogN", "oracle", "estimate")])
g6 <- ggplot(d6, aes(x = rho_max, y = effects_cover_sym, colour = Method)) +
  geom_hline(yintercept = 0.95, linetype = 2, colour = "grey40") +
  geom_point(alpha = 0.6) + geom_smooth(method = "loess", se = FALSE, span = 1, formula = y ~ x) +
  labs(x = "Identification margin ρ of the true residual-DIF pattern (max over the two covariates)",
       y = "Mean coverage (symmetric), 8 effects",
       title = "Item-covariate effects: coverage falls as the DIF pattern approaches the identification boundary",
       subtitle = "Each point is one of the 72 factorial conditions; ρ = 1 is where identification fails") + th +
  theme(legend.position = "bottom")
ggsave(file.path(out_dir, "fig6_coverage_vs_margin.png"), g6, width = 9, height = 5, dpi = 150)
cat("tables ->", tab_file, "; figures ->", out_dir, "\n")
