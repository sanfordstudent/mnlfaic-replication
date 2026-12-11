# Shared setup for all scripts in this folder: packages, paths, seeds and
# small output helpers. Each script sources this file first.
#
# The scripts expect the working directory to be the replication folder. This
# is the case when they are run with Rscript from that folder, when the
# RStudio project in the folder is open, or when they are run with
# source("<full path>/<script>.R", chdir = TRUE).

if (!file.exists("R/common.R"))
  stop("The working directory must be the replication folder: open the RStudio project in it, ",
       "run the scripts with Rscript from it, or use source(\"<full path>/<script>.R\", chdir = TRUE).",
       call. = FALSE)
REPL_DIR <- normalizePath(".", winslash = "/")

suppressPackageStartupMessages({
  library(MNLFAic)
  library(dplyr)
  library(tidyr)
  library(purrr)
  library(tibble)
  library(readr)
  library(ggplot2)
})

# Absolute paths inside the replication folder, so that functions defined
# here keep working after source(chdir = TRUE) has restored the working
# directory.
path <- function(...) file.path(REPL_DIR, ...)
results_path <- function(...) {
  p <- path("results", ...)
  dir.create(dirname(p), showWarnings = FALSE, recursive = TRUE)
  p
}

# Version stamp stored with every saved result, so that results produced with
# different versions of MNLFAic can be told apart.
# Development versions share a version number, so the git commit the package
# was installed from is recorded too, when available.
version_stamp <- function() {
  d <- utils::packageDescription("MNLFAic")
  commit <- if (!is.null(d$RemoteSha)) substr(d$RemoteSha, 1, 7) else NA_character_
  list(MNLFAic = as.character(utils::packageVersion("MNLFAic")), MNLFAic_commit = commit,
       R = R.version.string, date = format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
}
version_label <- function() {
  v <- version_stamp()
  paste0("MNLFAic ", v$MNLFAic, if (!is.na(v$MNLFAic_commit)) paste0(" (commit ", v$MNLFAic_commit, ")"))
}

# Seeds. Every random quantity in the simulations gets its own seed, computed
# from a hash of the simulation condition, the replication number and a label
# for the random stream (e.g. "data" or "bootstrap"). Results therefore do not
# depend on the order in which replications are run or on how they are split
# across workers, and changing a condition changes all of its seeds.
#   condition_hash: computed once, when the conditions are built, from the
#   condition's full definition (see hash_condition()).
hash_condition <- function(cond) {
  cond$hash <- NULL
  digest::digest(cond, algo = "sha256")
}
seed_for <- function(condition_hash, rep, stream) {
  h <- digest::digest(paste(condition_hash, rep, stream, sep = "|"), algo = "sha256", serialize = FALSE)
  strtoi(substr(h, 1, 7), base = 16L)          # 28 bits: a valid integer seed
}

# Person covariates of a simulation condition (fixed across replications):
# the PREVIC children's sex and age (N = 1,190), a random subsample (N = 600)
# or a resample with replacement (N = 2,400), with age re-standardized within
# each set. With target_cor, age is replaced by age + k * female, with k chosen
# so that its correlation with female is target_cor. `previc_persons` is the
# `persons` element of results/previc/previc_data.rds.
make_persons <- function(previc_persons, N, target_cor, seed = seed_for(paste("N", N), 0, "persons")) {
  p <- previc_persons |> select(female, age_years)
  if (N != nrow(p)) {
    set.seed(seed)
    p <- p |> slice_sample(n = N, replace = N > nrow(p))
  }
  if (!is.na(target_cor)) {
    k <- uniroot(function(k) cor(p$female, p$age_years + k * sd(p$age_years) * p$female) - target_cor,
                 c(0, 10), tol = 1e-10)$root
    p <- p |> mutate(age_years = age_years + k * sd(age_years) * female)
  }
  p |> mutate(age = as.vector(scale(age_years))) |> select(female, age)
}

# The PREVIC data are not redistributed, so the conditions of the main study
# are distributed without their person covariates
# (results/main/conditions_without_persons.rds). Each condition keeps its
# hash, from which all of its seeds are derived, and records how its persons
# were drawn (`person_spec`). restore_main_conditions() redraws them from the
# downloaded data (01_prepare_previc.R), checks every condition against its
# hash, and writes results/main/conditions.rds, the file the runs read.
strip_persons <- function(conditions, target_cor) {
  map2(conditions, target_cor, function(cd, tc) {
    cd["persons"] <- list(NULL)                     # keeps the element's position
    cd$person_spec <- list(N = cd$N, target_cor = tc)
    cd
  })
}
restore_main_conditions <- function() {
  data_file <- path("results", "previc", "previc_data.rds")
  if (!file.exists(data_file))
    stop("The simulation conditions need the PREVIC person covariates, which are not redistributed. ",
         "Run 01_prepare_previc.R first to download the data.", call. = FALSE)
  previc_persons <- readRDS(data_file)$persons
  s <- readRDS(path("results", "main", "conditions_without_persons.rds"))
  conditions <- map(s$conditions, function(cd) {
    ps <- cd$person_spec
    cd$person_spec <- NULL
    cd$persons <- make_persons(previc_persons, ps$N, ps$target_cor)
    if (!identical(hash_condition(cd), cd$hash))
      stop(sprintf("The person covariates redrawn for %s do not match the stored condition. ", cd$id),
           "Check that results/previc/previc_data.rds was written by 01_prepare_previc.R from the ",
           "current PREVIC data.", call. = FALSE)
    cd
  })
  saveRDS(list(conditions = conditions, version = s$version), path("results", "main", "conditions.rds"))
  cat("Restored the person covariates of all", length(conditions), "conditions and checked them against",
      "their hashes; written:", path("results", "main", "conditions.rds"), "\n")
  invisible(conditions)
}
ensure_main_conditions <- function() {
  if (!file.exists(path("results", "main", "conditions.rds"))) restore_main_conditions()
  invisible(TRUE)
}

# Markdown tables: write a titled table to a file (appending) and print it.
write_table <- function(df, title, file, digits = 3) {
  md <- knitr::kable(df, format = "pipe", digits = digits)
  cat(sprintf("\n### %s\n\n%s\n", title, paste(md, collapse = "\n")), file = file, append = TRUE)
  cat(sprintf("\n%s\n", title)); print(as.data.frame(df), digits = digits, row.names = FALSE)
  invisible(df)
}
start_tables <- function(file, heading) {
  cat(sprintf("# %s\n\n*%s; %s.*\n", heading, version_label(), version_stamp()$date), file = file)
}

theme_set(theme_bw(base_size = 11))
