# Shared functions

The numbered scripts in the parent folder source these files; none of them is meant to be run on its own. Every script sources `common.R` first. The parallel runner sources the other files on each worker, as listed in the definition of the study. The development study is in `../development/`.

| File | Used by | Contents |
|---|---|---|
| `common.R` | every script | Packages, paths, the version stamp, seeds and Markdown tables |
| `runner.R` | `11`, `12` | A parallel, resumable runner for the simulation study |
| `main_study.R` | `11`, `12` | The definition of the study of the full procedure for the runner |
| `main_replicate.R` | the runner's workers | One replication of the study of the full procedure |
| `sim_helpers.R` | `03`, `10`, `12`, the workers | Model quantities used by the simulation: anchoring, the identified truth, residual-DIF patterns and the identification margin |
| `previc_figure.R` | `02` | The figure of the empirical example |

## `common.R`

`common.R` stops with an explanation unless the working directory is the replication folder, and then sets `REPL_DIR` to that folder's absolute path. It loads MNLFAic and the tidyverse packages used throughout (dplyr, tidyr, purrr, tibble, readr and ggplot2) and sets the ggplot2 theme.

- **Paths.** `path(...)` gives an absolute path inside the replication folder, and `results_path(...)` an absolute path inside `results/`, creating the folder if needed. Absolute paths keep the functions working after `source(chdir = TRUE)` restores the working directory.
- **Version stamp.** `version_stamp()` returns the MNLFAic version, the git commit it was installed from (for a development version), the R version and the date. It is stored with every saved result. `version_label()` gives the same information as a one-line string for the headings of the tables.
- **Seeds.** `hash_condition(cond)` is the SHA-256 hash of a condition's full definition, computed once when the conditions are built. `seed_for(hash, rep, stream)` turns the SHA-256 hash of `"<hash>|<rep>|<stream>"` into an integer seed, where the stream names the random quantity (`"data"`, `"bootstrap"`, `"estimates"`, `"persons"`, and so on). Every random quantity therefore has its own seed: results do not depend on the order in which replications are run or on the number of workers, and changing anything in a condition changes all of its seeds.
- **Tables.** `start_tables(file, heading)` starts a Markdown file headed by the version label, and `write_table(df, title, file)` appends a table with a title to it and prints the table.

## `runner.R`

A study is described by a list with the following elements:

| Element | Meaning |
|---|---|
| `name` | Results are written to `results/<name>/` |
| `conditions` | The path of the conditions file |
| `sources` | The files each worker sources |
| `chunk_fun` | The name of a function `(cond, reps)` that returns `list(results, fits = NULL)` |
| `chunk` | The number of replications per job and per saved file (25) |
| `cost` | The relative cost of one replication of a condition |

`run_study(study, workers, ids, n_reps, results_dir)` runs every condition, or only the conditions in `ids`, or only their first `n_reps` replications. A job is a chunk of replications of one condition. Jobs are run most expensive first, one at a time per worker (`parallel::parLapplyLB()`). The workers are started with `OMP_NUM_THREADS`, `OPENBLAS_NUM_THREADS`, `MKL_NUM_THREADS` and `VECLIB_MAXIMUM_THREADS` set to 1, so that a multithreaded linear-algebra library does not make them compete for cores; the settings of the calling session are restored afterwards.

Each finished chunk is saved as `reps_XXXX-YYYY.rds`, and also as `fits_XXXX-YYYY.rds` if the chunk returns fits. The results file is written last, to a temporary file that is then renamed, so that its existence marks the chunk as done. On a restart, chunks whose results file exists are skipped. A run can therefore be stopped at any time, but leftover worker processes should be ended before it is restarted.

- **`pilot_study(study, workers, ids)`** runs one replication per worker of each condition in `ids`, in `results/<name>/pilot/` (which is cleared first). It scales the observed throughput to every condition by `cost` and writes the projected wall-clock time of the full run to `results/<name>/pilot_projection.txt`.
- **`study_status(study)`** prints the number of replications done per condition, the share of the work done (weighted by `cost`) and a rough time to completion, measured from `started_at.txt`.
- **`read_results(study, id)`** reads all scored replications of a condition, as a list with one element per replication.

- **`default_workers()`** is the number of cores allocated to the job inside a SLURM job (`SLURM_CPUS_PER_TASK`), and otherwise the number of physical cores minus one.
- **`run_from_command_line(script, pilot, run, status)`** gives the run scripts their command-line interface, `Rscript <script> pilot|run|status [workers] [ids]`. `workers` is a number or `auto` (`default_workers()`), and `ids` a comma-separated list of conditions for `run`.

`study_conditions()`, `study_dir()`, `make_jobs()`, `job_file()`, `worker_init()`, `worker_job()` and `run_jobs()` are internal.

## `main_study.R` and `main_replicate.R`

`MAIN_STUDY` reads its conditions from `results/main/conditions.rds` (restored on first use from `conditions_without_persons.rds` and the PREVIC download by `restore_main_conditions()` in `common.R`) and runs them with `main_chunk()`. Its cost is J N / (40 x 600), because the time taken by Stage 1 grows roughly with the product of the numbers of items and persons.

`main_replicate(cond, rep)` carries out one replication:

1. It simulates responses with `simulate_mnlfa_ic()` from the condition's generating parameters (seed stream `"data"`).
2. It fits them with `mnlfa_ic()`, with person formula `~ female + age` and item formula `~ aoa + pos` (with nouns as the implied category). The bootstrap uses seed stream `"bootstrap"`.
3. It keeps what is scored, using `extract_main()`: Stage-1 convergence, slopes, intercepts, log-variance impact and anchored DIF with their standard errors; impact, item-covariate effects and joint tests; residual and total DIF with their p-values and Benjamini-Hochberg flags; and the rate of non-unique Stage-2 solutions.

A replication that fails is recorded with its error message and does not stop the others.

`main_chunk(cond, reps)` runs a chunk of replications and returns their scored results.

## `sim_helpers.R`

Quantities follow the difficulty form of the model, in which the logit DIF of item j with respect to person covariate c is ν_jc = −λ_j (w_j′γ_c + ε_jc).

- **`anchored(nu, lambda, alpha, anchor)`** re-expresses DIF and impact so that the anchor item's DIF is 0. This is the parameterization of Stage 1.
- **`stage1_index(J, K)`** gives the positions of impact, log-variance impact, slopes, intercepts and DIF in the Stage-1 parameter vector and covariance matrix.
- **`identified_truth(inp, gamma, eps, alpha)`** applies Stage 2 to the noise-free anchored parameters. The result is the truth against which the simulations are scored.
- **`all_effects(gamma, design)`** gives all item-covariate effects, including the implied effect of the omitted category of each effect-coded categorical item covariate.
- **`pattern_rho(inp, eps)`** gives the identification margin ρ of a residual-DIF pattern, per person covariate.
- **`draw_nested_patterns(inp, shares, balance, ranges, rho_max, seed)`** draws two nested residual-DIF patterns, with a smaller and a larger share of words with residual DIF for each person covariate. The larger pattern contains the smaller one, with the same sizes and signs, plus further words. `spaced_sizes()` and `random_signs()` are its building blocks.

  | Argument | Meaning |
  |---|---|
  | `shares` | The two shares of words with residual DIF, e.g. `c(0.1, 0.3)` |
  | `balance` | The share of the words of each pattern that are harder for the focal group |
  | `ranges` | For each person covariate, the range of the absolute sizes (difficulty units, latent SD). The sizes of the smaller pattern, and those of the words added in the larger one, are evenly spaced over it |
  | `rho_max` | The patterns are redrawn until ρ is at most `rho_max` for both patterns and every person covariate |

## `previc_figure.R`

`previc_figure(item_dif, category_effects)` draws the figure of the empirical example. For each person covariate, it plots every word's total DIF within its word class, at the word's age of acquisition (standardized over all words, with an AoA axis for each class). The line in each class is the DIF explained by the item covariates, i.e., the part-of-speech effect plus the AoA effect, so a word's vertical distance from the line is its residual DIF. Words with residual DIF flagged by the Benjamini-Hochberg procedure are drawn as filled points, and the words discussed in the text are labelled.
