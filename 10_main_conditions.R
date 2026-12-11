# ─────────────────────────────────────────────────────────────────────────────
# 10. Conditions of the simulation study of the full procedure (Section 4).
#
# Fourteen conditions, 500 replications each. Every replication simulates
# item responses from the model, fits it with mnlfa_ic() and scores the
# results (11_main_run.R).
#
#   C1-C12  a factorial design: test length (267 words, or 40 words) x
#           sample size (N = 600, 1,190 or 2,400) x share of words with
#           residual DIF per person covariate (10% or 30%). Residual DIF
#           has fixed absolute sizes (sex: 0.25 to 1.00, age: 0.15 to 0.55
#           latent SD), 75% of the residual-DIF words are harder for the
#           focal group, and the 30% pattern contains the 10% pattern. The
#           patterns are those of 03_simulation_inputs.R; each test length
#           and share has one pattern, used at all three sample sizes.
#   C13     the PREVIC analysis itself: 267 words, the 1,190 children, the
#           estimated parameters, and residual DIF equal to the estimates
#           on the cells flagged in the PREVIC analysis (0 elsewhere)
#   C14     C13 with correlated person covariates: cor(female, age) = 0.5
#
# Person covariates are fixed across replications: the 1,190 PREVIC
# children (N = 1,190), a random subsample (N = 600) or a resample with
# replacement (N = 2,400), with age re-standardized within each set. All
# conditions with the same N share the same persons. In C14,
# age is replaced by a standardized version of age + k * female, with k
# chosen so that its correlation with female is 0.5; within each sex, the
# age distribution keeps its shape.
#
# Sparse cells: a word whose smallest expected gender x response count is
# below 6 has its intercept moved until that count is 17. Analyses screen out
# such words anyway (the PREVIC analysis keeps words with endorsement below
# 95%; its smallest observed gender x response count is 18). Only the
# intercept changes, so the identified truth and the margin rho do not.
#
# Truth: the identified truth (Stage 2 applied to the noise-free generating
# parameters), which reproduces the generating residual DIF because every
# pattern satisfies the identification condition.
#
# Output: results/main/conditions.rds
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")
source("R/sim_helpers.R")
pv  <- readRDS(results_path("previc", "previc_data.rds"))
pf  <- readRDS(results_path("previc", "previc_fit.rds"))
sim_in <- readRDS(results_path("inputs", "simulation_inputs.rds"))
inputs <- sim_in$inputs
R_MAIN <- 500
SPARSE_CELL <- 6
MIN_CELL <- 17

factorial <- expand_grid(J = c(267, 40), N = c(600, 1190, 2400), share = c(10, 30)) |>
  mutate(id = paste0("C", row_number()),
         label = sprintf("%s: J = %d, N = %s, %d%%", id, J, prettyNum(N, big.mark = ","), share),
         input = paste0("J", J),
         pattern = sprintf("J%d_share%02d", J, share),
         target_cor = NA_real_)
spec <- bind_rows(
  factorial |> select(id, label, input, N, pattern, target_cor),
  tribble(
    ~id,   ~label,                                ~input, ~N,   ~pattern, ~target_cor,
    "C13", "C13: PREVIC",                         "J267", 1190, "previc", NA,
    "C14", "C14: PREVIC, correlated covariates",  "J267", 1190, "previc", 0.5
  )
)

# Expected gender x response counts of every word under the generating model
# (latent distribution integrated by a 61-point grid of normal quantiles).
expected_cells <- function(gen, persons, nu, n_q = 61) {
  x <- as.matrix(persons[, c("female", "age")])
  mu <- as.vector(x %*% gen$alpha); s <- sqrt(exp(as.vector(x %*% gen$omega)))
  lin0 <- matrix(gen$nu0, nrow(x), length(gen$nu0), byrow = TRUE) + x %*% t(nu)
  z <- qnorm((seq_len(n_q) - 0.5) / n_q)
  P <- Reduce(`+`, lapply(z, function(zq) plogis(outer(mu + s * zq, gen$lambda) + lin0))) / n_q
  girl <- persons$female == 1
  cbind(boys_0 = colSums(1 - P[!girl, ]), boys_1 = colSums(P[!girl, ]),
        girls_0 = colSums(1 - P[girl, ]), girls_1 = colSums(P[girl, ]))
}
apply_sparse_cell_guard <- function(gen, persons, nu, label) {
  cells <- expected_cells(gen, persons, nu)
  for (j in which(apply(cells, 1, min) < SPARSE_CELL)) {
    smallest <- function(b) { g <- gen; g$nu0[j] <- b; min(expected_cells(g, persons, nu)[j, ]) - MIN_CELL }
    # search between the current intercept and the one that maximizes the
    # word's smallest count (moving further would make the opposite cell sparse)
    b_best <- optimize(smallest, gen$nu0[j] + c(-6, 6), maximum = TRUE)$maximum
    b_new <- uniroot(smallest, sort(c(gen$nu0[j], b_best)), tol = 1e-8)$root
    cat(sprintf("%s: word %d intercept %.3f -> %.3f (smallest expected count %.1f -> %d)\n",
                label, j, gen$nu0[j], b_new, min(cells[j, ]), MIN_CELL))
    gen$nu0[j] <- b_new
  }
  gen
}

conditions <- pmap(spec, function(id, label, input, N, pattern, target_cor) {
  inp <- inputs[[input]]
  eps <- if (pattern == "previc") {
    matrix(ifelse(pf$fit$inference$residual$flag, pf$fit$inference$residual$est, 0), ncol = 2)
  } else {
    sim_in$patterns$eps[[which(sim_in$patterns$pattern == pattern)]]
  }
  gamma <- inp$gamma
  dimnames(gamma) <- list(colnames(inp$W), c("female", "age"))
  gen <- list(lambda = inp$lambda, nu0 = inp$nu0, alpha = inp$alpha, omega = inp$omega, gamma = gamma, eps = eps)
  persons <- make_persons(pv$persons, N, target_cor)   # see R/common.R
  truth <- identified_truth(inp, gamma, eps, inp$alpha)
  gen <- apply_sparse_cell_guard(gen, persons, truth$nu, label)
  cond <- list(id = id, label = label, input = input, J = inp$J, N = N, R = R_MAIN, pattern = pattern,
               persons = persons, items = inp$items, design = inp$design, W = inp$W, anchor = inp$anchor,
               gen = gen, truth = truth,
               rho = pattern_rho(inp, eps), cor_female_age = cor(persons$female, persons$age))
  cond$hash <- hash_condition(cond)
  cond
})
names(conditions) <- spec$id

summary_tbl <- map_dfr(conditions, function(cd) tibble(
  condition = cd$label, J = cd$J, N = cd$N,
  residual_cells = sum(cd$gen$eps != 0), rho_female = cd$rho[1], rho_age = cd$rho[2],
  cor_female_age = cd$cor_female_age,
  max_deviation_from_design = max(abs(cd$truth$eps - cd$gen$eps)),
  smallest_expected_count = min(expected_cells(cd$gen, cd$persons, cd$truth$nu))))
print(summary_tbl, width = Inf)
stopifnot(all(summary_tbl$max_deviation_from_design < 1e-8))

version <- version_stamp()
saveRDS(list(conditions = conditions, version = version), results_path("main", "conditions.rds"))
saveRDS(list(conditions = strip_persons(conditions, spec$target_cor), version = version),
        results_path("main", "conditions_without_persons.rds"))
cat("Written:", results_path("main", "conditions.rds"), "and", results_path("main", "conditions_without_persons.rds"), "\n")
