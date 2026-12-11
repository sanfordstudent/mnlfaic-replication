# ─────────────────────────────────────────────────────────────────────────────
# Stage 2-3 study: everything as functions, for use from the R console.
#
#   source("<path to>/replication/development/stage23_run.R")
#   stage23_pilot(workers = 15)     # a few minutes; projects the full run time
#   stage23_run(workers = 15)       # the full run; safe to stop and restart
#   stage23_status()                # progress + ETA
#   stage23_summarize()             # CSV/RDS summaries (full or partial run)
#
# The replication folder is found from this file's location when it is
# source()d, so no setwd() is needed. Every function works in that folder
# and restores your working directory afterwards.
#
# From a terminal, in the replication folder (e.g. in a batch job):
#   Rscript development/stage23_run.R pilot|run|status|summarize [workers] [ids]
# workers is a number or "auto" (inside a SLURM job, the cores allocated to
# it; otherwise the physical cores minus one); ids (run only) is a
# comma-separated list of condition ids or ranges, e.g. 1-36 or 5,7,40-72.
# ─────────────────────────────────────────────────────────────────────────────

.stage23_root <- local({
  f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL)
  root <- if (!is.null(f)) normalizePath(file.path(dirname(f), ".."), winslash = "/") else getwd()
  if (!file.exists(file.path(root, "results/development/conditions.rds")))
    stop("Could not find the replication folder. source() this file by its full path, ",
         "e.g. source(\".../replication/development/stage23_run.R\").")
  root
})

.in_root <- function() {                       # call as: old <- .in_root(); on.exit(setwd(old))
  setwd(.stage23_root)
}

# ── worker side (runs inside each parallel R process) ──────────────────────
stage23_worker_init <- function(root) {
  setwd(root)
  suppressMessages({
    library(MNLFAic)
    source("development/oracle_inference.R")
    source("development/stage23_core.R")
  })
  CS <<- readRDS("results/development/conditions.rds")
  SETUPS <<- list()
  ORACLE_CHECKED <<- FALSE
  invisible(TRUE)
}

stage23_do_job <- function(j, results_dir, progress_file) {
  out <- sprintf("%s/cond_%03d_reps_%04d-%04d.rds", results_dir, j$id, min(j$reps), max(j$reps))
  if (file.exists(out)) return(0)
  key <- as.character(j$id)
  if (is.null(SETUPS[[key]])) SETUPS[[key]] <<- stage23_setup(CS$conditions[[j$id]], CS$inputs, CS$N_ref)
  if (!ORACLE_CHECKED) { stage23_check_oracle(SETUPS[[key]]); ORACLE_CHECKED <<- TRUE }
  t0 <- proc.time()[3]
  res <- stage23_chunk(SETUPS[[key]], j$reps)
  tmp <- paste0(out, ".tmp"); saveRDS(res, tmp); file.rename(tmp, out)   # no half-written files
  secs <- proc.time()[3] - t0
  cat(sprintf("%s cond %d reps %d-%d %.1f s\n", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), j$id,
              min(j$reps), max(j$reps), secs), file = progress_file, append = TRUE)
  secs
}

# ── helpers ────────────────────────────────────────────────────────────────
.stage23_conditions <- function() readRDS("results/development/conditions.rds")$conditions

.stage23_job_file <- function(j, results_dir)
  sprintf("%s/cond_%03d_reps_%04d-%04d.rds", results_dir, j$id, min(j$reps), max(j$reps))

.stage23_make_jobs <- function(conds, ids, chunk, n_reps = NULL) {
  jobs <- list()
  for (id in ids) {
    R <- if (is.null(n_reps)) conds[[id]]$R else n_reps
    for (s in seq(1, R, by = chunk)) jobs[[length(jobs) + 1]] <- list(id = id, reps = s:min(R, s + chunk - 1))
  }
  jobs
}

.stage23_run_jobs <- function(jobs, workers, results_dir) {
  dir.create(results_dir, showWarnings = FALSE, recursive = TRUE)
  todo <- Filter(function(j) !file.exists(.stage23_job_file(j, results_dir)), jobs)
  if (length(todo) == 0) return(invisible(0))
  # Single-threaded linear algebra on the workers, so that they do not compete
  # for cores (clusters often link R to a multithreaded BLAS; R's default
  # reference BLAS is single-threaded anyway). The workers inherit these
  # settings when they start; they are restored on exit.
  threads <- c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "VECLIB_MAXIMUM_THREADS")
  old <- Sys.getenv(threads, unset = NA)
  on.exit(for (v in threads) if (is.na(old[[v]])) Sys.unsetenv(v) else do.call(Sys.setenv, as.list(old[v])),
          add = TRUE)
  do.call(Sys.setenv, as.list(stats::setNames(rep("1", length(threads)), threads)))
  cl <- parallel::makeCluster(workers)
  on.exit(parallel::stopCluster(cl), add = TRUE)
  parallel::clusterExport(cl, c("stage23_worker_init", "stage23_do_job"), envir = environment(stage23_run))
  invisible(parallel::clusterCall(cl, stage23_worker_init, .stage23_root))
  # chunk.size = 1: hand out ONE job at a time. (The default hands each worker
  # a large block of jobs up front; in the first run a single stuck job then
  # stranded the rest of its block.)
  invisible(parallel::parLapplyLB(cl, todo, stage23_do_job, results_dir = results_dir,
                                  progress_file = file.path(results_dir, "progress.log"),
                                  chunk.size = 1))
}

# Inside a SLURM job, the number of cores allocated to it; otherwise the
# physical cores of the machine minus one.
.stage23_default_workers <- function() {
  slurm <- suppressWarnings(as.integer(Sys.getenv("SLURM_CPUS_PER_TASK")))
  if (!is.na(slurm)) return(slurm)
  max(1, parallel::detectCores(logical = FALSE) - 1)
}

# Condition ids from "1-36", "5,7,40-72", or a numeric vector.
.stage23_parse_ids <- function(ids) {
  if (is.null(ids) || is.numeric(ids)) return(ids)
  unlist(lapply(strsplit(paste(ids, collapse = ","), ",")[[1]], function(s) {
    r <- as.integer(strsplit(trimws(s), "-")[[1]])
    if (anyNA(r) || !length(r) %in% 1:2) stop("Bad condition ids: ", s, call. = FALSE)
    seq(r[1], r[length(r)])
  }))
}

# ── user-facing functions ──────────────────────────────────────────────────

# Pilot: a few replicates of one J = 267 and one J = 40 condition on all
# workers; measures throughput and projects the full run's wall-clock time.
# Results go to results/development/stage23_pilot/ (cleared first; not part of the run).
stage23_pilot <- function(workers = .stage23_default_workers(), reps_per_worker = 4) {
  old <- .in_root(); on.exit(setwd(old))
  conds <- .stage23_conditions()
  results_dir <- "results/development/stage23_pilot"
  unlink(results_dir, recursive = TRUE)
  cat(sprintf("[%s] pilot, %d workers (machine: %d physical / %d logical cores)\n", format(Sys.time()),
              workers, parallel::detectCores(logical = FALSE), parallel::detectCores()))
  label_id <- function(lab) which(sapply(conds, `[[`, "label") == lab)
  n_rep <- reps_per_worker * workers
  timing <- c()
  for (id in c(label_id("J267_N1190_share10_large_lopsided"), label_id("J40_N1190_share10_large_lopsided"))) {
    t0 <- Sys.time()
    .stage23_run_jobs(.stage23_make_jobs(conds, id, chunk = 1, n_reps = n_rep), workers, results_dir)
    timing[as.character(conds[[id]]$J)] <- as.numeric(difftime(Sys.time(), t0, units = "secs")) / n_rep
    cat(sprintf("  %s: %d replicates, %.2f s wall per replicate\n", conds[[id]]$label, n_rep,
                timing[as.character(conds[[id]]$J)]))
  }
  R <- sapply(conds, `[[`, "R"); J <- sapply(conds, `[[`, "J"); M <- sapply(conds, `[[`, "M")
  hours <- sum(R * ifelse(J == 267, timing[["267"]], timing[["40"]]) * M / 1000) / 3600
  msg <- sprintf("Projected wall-clock time for the full run on %d workers: %.1f hours (%d replicates). Allow ~10%% extra.",
                 workers, hours, sum(R))
  cat(msg, "\n"); writeLines(msg, "results/development/stage23_pilot_projection.txt")
  invisible(list(hours = hours, seconds_per_rep = timing))
}

# Full run, or the conditions `ids` (e.g. one per job of a SLURM job array).
# Chunks of `chunk` replicates are written to results/development/stage23_runs/
# as they finish; re-running skips finished chunks, so stopping and
# restarting (even after a reboot) is safe, and jobs running different
# conditions can share the folder.
stage23_run <- function(workers = .stage23_default_workers(), chunk = 25, ids = NULL) {
  old <- .in_root(); on.exit(setwd(old))
  conds <- .stage23_conditions()
  J <- sapply(conds, `[[`, "J")
  order_ids <- c(which(J == 267), which(J == 40))  # slowest first
  ids <- .stage23_parse_ids(ids)
  if (!is.null(ids)) {
    if (!all(ids %in% seq_along(conds))) stop("Condition ids must be between 1 and ", length(conds), ".", call. = FALSE)
    order_ids <- order_ids[order_ids %in% ids]
  }
  jobs <- .stage23_make_jobs(conds, order_ids, chunk)
  results_dir <- "results/development/stage23_runs"
  dir.create(results_dir, showWarnings = FALSE, recursive = TRUE)
  n_done <- sum(sapply(jobs, function(j) file.exists(.stage23_job_file(j, results_dir))))
  cat(sprintf("[%s] full run: %d workers, %d jobs (%d replicates), %d jobs already done\n", format(Sys.time()),
              workers, length(jobs), sum(sapply(jobs, function(j) length(j$reps))), n_done))
  if (!file.exists(file.path(results_dir, "started_at.txt")))
    writeLines(format(Sys.time()), file.path(results_dir, "started_at.txt"))
  .stage23_run_jobs(jobs, workers, results_dir)
  cat(sprintf("[%s] full run finished\n", format(Sys.time())))
  invisible(TRUE)
}

# Progress and ETA (cost-weighted: J = 267 ~ 3x a J = 40 replicate).
stage23_status <- function() {
  old <- .in_root(); on.exit(setwd(old))
  conds <- .stage23_conditions()
  costs <- sapply(conds, function(cd) (if (cd$J == 267) 3 else 1) * cd$M / 1000)
  R <- sapply(conds, `[[`, "R")
  files <- list.files("results/development/stage23_runs", pattern = "^cond_\\d+_reps_\\d+-\\d+\\.rds$")
  m <- regmatches(files, regexec("cond_(\\d+)_reps_(\\d+)-(\\d+)", files))
  id <- vapply(m, function(x) as.numeric(x[2]), 0)
  n  <- vapply(m, function(x) as.numeric(x[4]) - as.numeric(x[3]) + 1, 0)
  done_cost <- sum(n * costs[id]); total_cost <- sum(R * costs)
  cat(sprintf("%d of %d replicates done (%.1f%% of the work)\n", sum(n), sum(R), 100 * done_cost / total_cost))
  started <- if (file.exists("results/development/stage23_runs/started_at.txt"))
    as.POSIXct(readLines("results/development/stage23_runs/started_at.txt")[1]) else NA
  if (!is.na(started) && sum(n) > 0) {
    el <- as.numeric(difftime(Sys.time(), started, units = "hours"))
    cat(sprintf("elapsed %.2f h since the first start; ETA ~ %.2f h more\n", el, el * (total_cost - done_cost) / done_cost))
  }
  invisible(list(done = sum(n), total = sum(R)))
}

# Summaries: results/development/stage23_summary_overview.csv (condition x method),
# stage23_summary_long.csv (every quantity), stage23_summary.rds; prints
# overview tables. Works on a partial run. results_dir is relative to the
# replication folder.
stage23_summarize <- function(results_dir = "results/development/stage23_runs") {
  old <- .in_root(); on.exit(setwd(old))
  suppressMessages(source("development/stage23_core.R", local = TRUE))
  cs <- readRDS("results/development/conditions.rds")
  files <- list.files(results_dir, pattern = "^cond_\\d+_reps_\\d+-\\d+\\.rds$", full.names = TRUE)
  if (length(files) == 0) stop("no results in ", results_dir)
  chunks <- lapply(files, readRDS)
  ids <- sort(unique(sapply(chunks, `[[`, "cond_id")))
  # which code produced the chunks (chunks without a stamp: the research code)
  versions <- unique(vapply(chunks, function(x) if (is.null(x$version)) "research code" else
    sprintf("MNLFAic %s (%s)", x$version$MNLFAic, x$version$MNLFAic_commit), ""))
  if (length(versions) > 1) warning("The chunks come from different code versions: ", paste(versions, collapse = "; "),
                                    call. = FALSE)

  long <- list(); per_all <- list()
  for (id in ids) {
    cd <- cs$conditions[[id]]
    ch <- Filter(function(x) x$cond_id == id, chunks)
    sums <- Reduce(.add, lapply(ch, `[[`, "sums"))
    per_all[[length(per_all) + 1]] <- cbind(cond_id = id, do.call(rbind, lapply(ch, `[[`, "per_rep")))
    inp <- cs$inputs[[cd$input]]
    true_zero <- abs(as.vector(cd$truth$eps)) < 1e-10
    for (m in names(sums)) for (q in c("alpha", "effects", "eps", "total")) {
      s <- sums[[m]][[q]]; n <- s$n
      mean_est <- s$sum_est / n
      d <- data.frame(
        cond_id = id, label = cd$label, J = cd$J, N = cd$N, share = cd$share, size = cd$size,
        balance = cd$balance, M = cd$M, method = m, quantity = q,
        cell = seq_along(n), n = n,
        truth = switch(q, alpha = cd$truth$alpha, effects = cd$truth$full_effects,
                       eps = as.vector(cd$truth$eps), total = as.vector(inp$W %*% cd$truth$gamma + cd$truth$eps)),
        mean_est = mean_est,
        emp_sd = sqrt(pmax(s$sum_est2 / n - mean_est^2, 0) * n / pmax(n - 1, 1)),
        mean_se = s$sum_se / n, cover_eq = s$cov_eq / n, cover_sym = s$cov_sym / n,
        width_eq = s$w_eq / n, width_sym = s$w_sym / n, reject = s$rej / n,
        flag = if (!is.null(s$flag)) s$flag / n else NA,
        # the same with difficulty-scale p-values (residual and total DIF;
        # NA for chunks run before they were recorded)
        reject_diff = if (!is.null(s$rej_diff)) s$rej_diff / n else NA,
        flag_diff = if (!is.null(s$flag_diff)) s$flag_diff / n else NA)
      d$bias <- d$mean_est - d$truth
      d$term <- switch(q, alpha = rep(c("female", "age"), length.out = nrow(d)),
                       effects = rep(names(cd$truth$full_effects), length.out = nrow(d)), NA)
      d$true_zero <- if (q == "eps") true_zero else NA
      d$slope <- if (q %in% c("eps", "total")) rep(inp$lambda, inp$K) else NA   # generating slope of the cell's item
      long[[length(long) + 1]] <- d
    }
  }
  long <- do.call(rbind, long); per_all <- do.call(rbind, per_all)

  ov <- do.call(rbind, lapply(ids, function(id) {
    cd <- cs$conditions[[id]]
    do.call(rbind, lapply(unique(long$method), function(m) {
      d <- long[long$cond_id == id & long$method == m, ]
      a <- d[d$quantity == "alpha", ]; e <- d[d$quantity == "effects", ]; r <- d[d$quantity == "eps", ]
      p <- per_all[per_all$cond_id == id & per_all$method == m, ]
      data.frame(cond_id = id, label = cd$label, J = cd$J, N = cd$N, share = cd$share, size = cd$size,
                 balance = cd$balance, method = m, reps = max(d$n),
                 impact_cover_sym = mean(a$cover_sym), impact_cover_eq = mean(a$cover_eq),
                 impact_bias_age = a$bias[a$term == "age"], impact_bias_female = a$bias[a$term == "female"],
                 impact_se_ratio = mean(a$mean_se / a$emp_sd),
                 effects_cover_sym = mean(e$cover_sym), effects_cover_eq = mean(e$cover_eq),
                 effects_min_cover_sym = min(e$cover_sym), effects_se_ratio = mean(e$mean_se / e$emp_sd),
                 resid_cover_zero = mean(r$cover_eq[r$true_zero]), resid_cover_nonzero = mean(r$cover_eq[!r$true_zero]),
                 resid_typeI = mean(r$reject[r$true_zero]), resid_power = mean(r$reject[!r$true_zero]),
                 bh_fdr = mean(p$fdp), bh_power = mean(p$power_bh, na.rm = TRUE),
                 resid_typeI_diff = mean(r$reject_diff[r$true_zero]), resid_power_diff = mean(r$reject_diff[!r$true_zero]),
                 bh_fdr_diff = mean(p$fdp_diff), bh_power_diff = mean(p$power_bh_diff, na.rm = TRUE),
                 zero_set_correct = mean(p$zero_set_correct), nonunique = mean(p$nonunique))
    }))
  }))
  tag <- if (normalizePath(results_dir, mustWork = FALSE) == normalizePath("results/development/stage23_runs", mustWork = FALSE)) "" else
    paste0("_", basename(results_dir))
  write.csv(long, sprintf("results/development/stage23_summary_long%s.csv", tag), row.names = FALSE)
  write.csv(ov, sprintf("results/development/stage23_summary_overview%s.csv", tag), row.names = FALSE)
  saveRDS(list(long = long, overview = ov, per_rep = per_all, versions = versions),
          sprintf("results/development/stage23_summary%s.rds", tag))

  fmt <- function(x) print(format(x, digits = 3), row.names = FALSE)
  R_min <- min(ov$reps)
  cat(sprintf("\n%d conditions summarized (%d-%d replicates each). Monte Carlo SE of a coverage near .95: %.3f\n",
              length(ids), R_min, max(ov$reps), sqrt(0.95 * 0.05 / R_min)))
  cat("Code:", paste(versions, collapse = "; "), "\n")
  methods <- intersect(METHODS, unique(ov$method))
  by_method <- function(v) sapply(methods, function(m) mean(ov[ov$method == m, v]))
  cat("\n== Averages over all conditions, by method\n")
  fmt(data.frame(method = methods,
                 impact_sym = by_method("impact_cover_sym"), impact_eq = by_method("impact_cover_eq"),
                 effects_sym = by_method("effects_cover_sym"), effects_eq = by_method("effects_cover_eq"),
                 effects_worst_sym = sapply(methods, function(m) min(ov$effects_min_cover_sym[ov$method == m])),
                 resid_zero = by_method("resid_cover_zero"), typeI = by_method("resid_typeI"),
                 fdr = by_method("bh_fdr")))
  if (!all(is.na(ov$resid_typeI_diff))) {
    cat("\n== Residual DIF: p-values on the logit scale (used) vs. the difficulty scale, by method\n")
    fmt(data.frame(method = methods,
                   typeI_logit = by_method("resid_typeI"), typeI_diff = by_method("resid_typeI_diff"),
                   power_logit = by_method("resid_power"), power_diff = by_method("resid_power_diff"),
                   bh_fdr_logit = by_method("bh_fdr"), bh_fdr_diff = by_method("bh_fdr_diff"),
                   bh_power_logit = by_method("bh_power"), bh_power_diff = by_method("bh_power_diff")))
    # by the generating slope of the item (thirds over the cells), for the default method
    r <- long[long$quantity == "eps" & long$method == "thr_sqrt2loglogN", ]
    if (nrow(r) > 0) {
      r$slope_third <- cut(r$slope, stats::quantile(r$slope, 0:3 / 3), include.lowest = TRUE,
                           labels = c("low", "middle", "high"))
      agg <- function(v, zero) tapply(r[[v]][r$true_zero == zero], r$slope_third[r$true_zero == zero], mean)
      cat("\n== Default method (thr_sqrt2loglogN), residual DIF by item slope (thirds): logit vs. difficulty scale\n")
      print(round(rbind(typeI_logit = agg("reject", TRUE), typeI_diff = agg("reject_diff", TRUE),
                        power_logit = agg("reject", FALSE), power_diff = agg("reject_diff", FALSE)), 3))
    }
  }
  for (fac in c("J", "N", "size", "share", "balance")) {
    if (length(unique(ov[[fac]])) < 2) next
    cat(sprintf("\n== Item-covariate effects, symmetric coverage by %s\n", fac))
    print(round(tapply(ov$effects_cover_sym, list(ov[[fac]], ov$method), mean)[, methods, drop = FALSE], 3))
  }
  e <- ov[ov$method == "estimate", ]
  if (length(unique(e$balance)) > 1) {
    cat("\n== Impact bias (age) by sign balance and size (the estimator, not the inference)\n")
    print(round(tapply(e$impact_bias_age, list(e$balance, e$size), mean), 4))
  }
  invisible(list(long = long, overview = ov, per_rep = per_all))
}

# Run as a script (Rscript development/stage23_run.R ...): the command-line
# interface. source()d: just load the functions.
if (!interactive() && sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  workers <- if (length(args) >= 2 && args[2] != "auto") as.integer(args[2]) else .stage23_default_workers()
  ids <- if (length(args) >= 3) args[3] else NULL
  switch(if (length(args)) args[1] else "status",
         pilot = stage23_pilot(workers), run = stage23_run(workers, ids = ids),
         status = stage23_status(), summarize = invisible(stage23_summarize()),
         stop("Use: Rscript development/stage23_run.R pilot|run|status|summarize [workers] [ids]"))
} else {
  cat(sprintf("Stage 2-3 functions loaded (replication folder: %s)\n", .stage23_root),
      "  stage23_pilot(workers)  stage23_run(workers)  stage23_status()  stage23_summarize()\n",
      sprintf("  default workers on this machine: %d\n", .stage23_default_workers()))
}
