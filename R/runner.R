# Parallel, resumable runner for the simulation studies.
#
# A study is described by a list with
#   name        short name, used for the results folder
#   conditions  path of the conditions file (a list with element `conditions`)
#   conditions_without_persons  optional: path of the same conditions without
#               their person covariates, read instead when `conditions` is
#               absent by the functions that do not simulate (status, tables)
#   sources     files each worker sources (in addition to R/common.R)
#   chunk_fun   name of the function (cond, reps) -> list(results, fits = NULL)
#   chunk       replications per job (and per saved file)
#   cost        function(cond) giving the relative cost of one replication,
#               used to order jobs (slowest first) and to estimate progress
#
# Each job runs a chunk of replications of one condition and saves
#   results/<study>/<condition id>/reps_XXXX-YYYY.rds   (scored results)
#   results/<study>/<condition id>/fits_XXXX-YYYY.rds   (if the chunk returns fits)
# Finished chunks are skipped on a restart, and every replication has its
# own seed (see seed_for()), so a run can be stopped and resumed at any time
# and its results do not depend on the number of workers.

study_conditions <- function(study) {
  f <- study$conditions
  if (!file.exists(f) && !is.null(study$conditions_without_persons)) f <- study$conditions_without_persons
  readRDS(f)$conditions
}

study_dir <- function(study, results_dir = NULL) {
  if (is.null(results_dir)) path("results", study$name, "runs") else results_dir
}

make_jobs <- function(study, conds, ids, n_reps = NULL) {
  jobs <- list()
  for (id in ids) {
    R <- if (is.null(n_reps)) conds[[id]]$R else min(n_reps, conds[[id]]$R)
    for (s in seq(1, R, by = study$chunk))
      jobs[[length(jobs) + 1]] <- list(id = id, reps = s:min(R, s + study$chunk - 1))
  }
  jobs
}

job_file <- function(dir, job, kind = "reps")
  file.path(dir, job$id, sprintf("%s_%04d-%04d.rds", kind, min(job$reps), max(job$reps)))

# Worker side: load the package, the helpers and the conditions once.
worker_init <- function(repl_dir, sources, conditions_file) {
  setwd(repl_dir)
  source("R/common.R")
  source("R/runner.R")
  for (f in sources) source(f)
  assign("CONDS", readRDS(conditions_file)$conditions, envir = globalenv())
  invisible(TRUE)
}
worker_job <- function(job, dir, chunk_fun) {
  if (file.exists(job_file(dir, job))) return(0)
  t0 <- proc.time()[["elapsed"]]
  out <- get(chunk_fun)(CONDS[[job$id]], job$reps)
  save_atomic <- function(obj, file) { tmp <- paste0(file, ".tmp"); saveRDS(obj, tmp); file.rename(tmp, file) }
  if (!is.null(out$fits)) save_atomic(out$fits, job_file(dir, job, "fits"))
  save_atomic(list(results = out$results, version = version_stamp()), job_file(dir, job))   # marks the chunk done
  secs <- proc.time()[["elapsed"]] - t0
  cat(sprintf("%s reps %d-%d %.0f s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), min(job$reps), max(job$reps), secs),
      file = file.path(dir, job$id, "progress.log"), append = TRUE)
  secs
}

run_jobs <- function(study, jobs, workers, dir) {
  for (id in unique(map_chr(jobs, "id"))) dir.create(file.path(dir, id), showWarnings = FALSE, recursive = TRUE)
  todo <- Filter(function(j) !file.exists(job_file(dir, j)), jobs)
  if (length(todo) == 0) return(invisible(0))
  if (workers <= 1) {
    worker_init(REPL_DIR, study$sources, study$conditions)
    for (j in todo) worker_job(j, dir, study$chunk_fun)
    return(invisible(length(todo)))
  }
  # Single-threaded linear algebra on the workers, so that they do not compete
  # for cores. The workers inherit these settings when they start; R's default
  # reference BLAS is single-threaded anyway. The settings are restored on exit.
  threads <- c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "VECLIB_MAXIMUM_THREADS")
  old <- Sys.getenv(threads, unset = NA)
  on.exit({
    for (v in threads) if (is.na(old[[v]])) Sys.unsetenv(v) else do.call(Sys.setenv, as.list(old[v]))
  }, add = TRUE)
  do.call(Sys.setenv, as.list(set_names(rep("1", length(threads)), threads)))
  cl <- parallel::makeCluster(workers)
  on.exit(parallel::stopCluster(cl), add = TRUE)
  parallel::clusterCall(cl, worker_init, REPL_DIR, study$sources, study$conditions)
  # one job at a time per worker, so that a slow job never holds up others
  parallel::parLapplyLB(cl, todo, worker_job, dir = dir, chunk_fun = study$chunk_fun, chunk.size = 1)
  invisible(length(todo))
}

# Inside a SLURM job, the number of cores allocated to it; otherwise the
# physical cores of the machine minus one.
default_workers <- function() {
  slurm <- suppressWarnings(as.integer(Sys.getenv("SLURM_CPUS_PER_TASK")))
  if (!is.na(slurm)) return(slurm)
  max(1, parallel::detectCores(logical = FALSE) - 1)
}

# Command-line interface of the run scripts:
#   Rscript <script> pilot|run|status [workers] [ids]
# workers is a number or "auto" (default_workers()); ids is a comma-separated
# list of condition ids (run only; default: all conditions).
run_from_command_line <- function(script, pilot, run, status) {
  args <- commandArgs(trailingOnly = TRUE)
  workers <- if (length(args) >= 2 && args[2] != "auto") as.integer(args[2]) else default_workers()
  ids <- if (length(args) >= 3) strsplit(args[3], ",")[[1]] else NULL
  switch(if (length(args)) args[1] else "status",
         pilot = pilot(workers), run = run(workers, ids = ids), status = status(),
         stop(sprintf("Use: Rscript %s pilot|run|status [workers] [ids]", script)))
}

# Full run, or part of one (ids: condition ids; n_reps: first n replications).
run_study <- function(study, workers = default_workers(), ids = NULL, n_reps = NULL, results_dir = NULL) {
  conds <- study_conditions(study)
  if (is.null(ids)) ids <- names(conds)
  unknown <- setdiff(ids, names(conds))
  if (length(unknown)) stop("Unknown condition id(s): ", paste(unknown, collapse = ", "))
  ids <- ids[order(-map_dbl(conds[ids], study$cost))]             # slowest first
  dir <- study_dir(study, results_dir)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  jobs <- make_jobs(study, conds, ids, n_reps)
  n_done <- sum(map_lgl(jobs, ~ file.exists(job_file(dir, .x))))
  cat(sprintf("[%s] %s: %d workers, %d jobs (%d replications), %d already done\n", format(Sys.time()), study$name,
              workers, length(jobs), sum(map_int(jobs, ~ length(.x$reps))), n_done))
  if (!file.exists(file.path(dir, "started_at.txt"))) writeLines(format(Sys.time()), file.path(dir, "started_at.txt"))
  run_jobs(study, jobs, workers, dir)
  cat(sprintf("[%s] %s: finished\n", format(Sys.time()), study$name))
  invisible(TRUE)
}

# Pilot: each worker runs one replication of each listed condition; the
# throughput is used to project the full run's wall-clock time. The pilot's
# results go to a separate folder, which is cleared first.
pilot_study <- function(study, workers = default_workers(), ids) {
  conds <- study_conditions(study)
  dir <- path("results", study$name, "pilot")
  unlink(dir, recursive = TRUE)
  cat(sprintf("[%s] %s pilot, %d workers (%d physical / %d logical cores)\n", format(Sys.time()), study$name,
              workers, parallel::detectCores(logical = FALSE), parallel::detectCores()))
  per_rep <- map_dbl(ids, function(id) {
    t0 <- Sys.time()
    jobs <- map(seq_len(workers), ~ list(id = id, reps = .x))
    run_jobs(study, jobs, workers, dir)
    s <- as.numeric(difftime(Sys.time(), t0, units = "secs")) / workers
    cat(sprintf("  %s: %.1f s per replication (wall-clock throughput)\n", id, s))
    s
  })
  # project every condition from the piloted condition with the closest cost
  piloted_cost <- map_dbl(conds[ids], study$cost)
  total <- sum(map_dbl(conds, function(cd) {
    k <- which.min(abs(log(piloted_cost) - log(study$cost(cd))))
    cd$R * per_rep[k] * study$cost(cd) / piloted_cost[k]
  }))
  msg <- sprintf("Projected wall-clock time for the full %s run on %d workers: %.1f hours.", study$name, workers, total / 3600)
  cat(msg, "\n")
  writeLines(msg, path("results", study$name, "pilot_projection.txt"))
  invisible(total)
}

# Progress and a rough ETA (weighted by the relative cost of each condition).
study_status <- function(study, results_dir = NULL) {
  conds <- study_conditions(study); dir <- study_dir(study, results_dir)
  done <- map_dbl(conds, function(cd) {
    f <- list.files(file.path(dir, cd$id), pattern = "^reps_\\d+-\\d+\\.rds$")
    m <- regmatches(f, regexec("reps_(\\d+)-(\\d+)", f))
    sum(map_dbl(m, ~ as.numeric(.x[3]) - as.numeric(.x[2]) + 1))
  })
  R <- map_dbl(conds, "R"); w <- map_dbl(conds, study$cost)
  print(tibble(condition = names(conds), done = done, of = R))
  frac <- sum(done * w) / sum(R * w)
  cat(sprintf("%d of %d replications done (%.1f%% of the work)\n", sum(done), sum(R), 100 * frac))
  st <- file.path(dir, "started_at.txt")
  if (file.exists(st) && frac > 0) {
    el <- as.numeric(difftime(Sys.time(), as.POSIXct(readLines(st)[1]), units = "hours"))
    cat(sprintf("%.2f h since the first start; about %.2f h to go\n", el, el * (1 - frac) / frac))
  }
  invisible(done)
}

# All scored replications of a condition (a list, one element per replication).
read_results <- function(study, id, results_dir = NULL) {
  f <- list.files(file.path(study_dir(study, results_dir), id), pattern = "^reps_\\d+-\\d+\\.rds$", full.names = TRUE)
  unlist(map(f, ~ readRDS(.x)$results), recursive = FALSE)
}
