# ─────────────────────────────────────────────────────────────────────────────
# 11. Run the simulation study of the full procedure (Section 4).
#
# From RStudio (with the replication folder as working directory, e.g. by
# opening the RStudio project, or by source("<full path>/11_main_run.R",
# chdir = TRUE)), this script defines four functions:
#   main_pilot(workers)   one replication per worker of the largest and the
#                         smallest condition; projects the full run time
#   main_run(workers)     the full run (14 conditions x 500 replications);
#                         safe to stop and restart
# The first pilot or run restores the person covariates of the conditions
# from the PREVIC download, so run 01_prepare_previc.R first.
#   main_status()         progress and a rough time to completion
# Then summarize with 12_main_tables.R.
#
# From a terminal:  Rscript 11_main_run.R pilot|run|status [workers] [ids]
# (ids: comma-separated condition ids, e.g. C1,C5; default: all)
#
# Output: results/main/runs/<condition>/ (scored results, 25 replications
# per file).
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")
source("R/runner.R")
source("R/main_study.R")

# The runs need the person covariates, which are restored from the PREVIC
# download on first use (see restore_main_conditions() in R/common.R).
main_pilot  <- function(workers = default_workers()) {
  ensure_main_conditions(); pilot_study(MAIN_STUDY, workers, ids = c("C5", "C7"))
}
main_run    <- function(workers = default_workers(), ...) { ensure_main_conditions(); run_study(MAIN_STUDY, workers, ...) }
main_status <- function(...) study_status(MAIN_STUDY, ...)

if (!interactive()) {
  run_from_command_line("11_main_run.R", main_pilot, main_run, main_status)
} else {
  cat("Defined: main_pilot(workers), main_run(workers), main_status()\n",
      sprintf("Default number of workers on this machine: %d\n", default_workers()))
}
