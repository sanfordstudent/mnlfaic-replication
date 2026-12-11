# Definition of the simulation study of the full procedure for the runner
# (R/runner.R).
MAIN_STUDY <- list(
  name = "main",
  conditions = path("results", "main", "conditions.rds"),   # see restore_main_conditions()
  conditions_without_persons = path("results", "main", "conditions_without_persons.rds"),
  sources = c("R/sim_helpers.R", "R/main_replicate.R"),
  chunk_fun = "main_chunk",
  chunk = 25,
  # relative cost of a replication: Stage 1 grows roughly with J x N
  cost = function(cond) cond$J * cond$N / (40 * 600)
)
