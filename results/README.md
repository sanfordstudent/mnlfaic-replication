# Outputs

The scripts in the parent folder write everything in this folder except `development/`. Apart from `development/conditions.rds`, nothing here is needed to start: the rest can be deleted and rebuilt by running the scripts in order. To reproduce the reported simulations exactly, however, keep `inputs/simulation_inputs.rds`: it was built with an earlier version of MNLFAic, and rebuilding it with the current one gives slightly different 40-word conditions (see `inputs/` below). Keep `main/conditions_without_persons.rds` too: the runs restore the conditions from it and the PREVIC download (see the main README), whereas `10_main_conditions.R` rebuilds them from the PREVIC fit, which reproduces them exactly only if the fit is identical to the last digit.

- **`.rds` files** are R objects, read with `readRDS()`. Each has a `version` element from `version_stamp()`.
- **Tables** are Markdown files headed by the MNLFAic version.
- **Logs.** If you redirect a script's console output (e.g., `Rscript 02_previc_analysis.R > results/02_previc_analysis.log`), it is convenient to keep the log here too.

| Folder | Written by | Read by |
|---|---|---|
| `previc/` | `01`, `02` | `03`, `10` |
| `inputs/` | `03` | `10` |
| `main/` | `10`, `11`, `12` | |
| `development/` | the scripts in `../development/` | |

## `previc/`: the empirical example

| File | Contents |
|---|---|
| `previc_data.rds` | The analysis data from `01_prepare_previc.R` (see below; not included, since the data are not redistributed) |
| `previc_fit.rds` | `fit`, the `mnlfa_ic` object, and `diagnostics`, the output of `diagnose()`: the tolerance table and the Stage-2 design report (not included, since the fit contains the data) |
| `previc_item_dif.csv` | One row per word and person covariate (see below) |
| `tables.md` | The tables of the example (see below) |
| `fig_residual_dif.png`, `.pdf` | The figure of the example |

`previc_data.rds` has three elements:

- `responses`: the 1,190 x 267 matrix of 0/1 responses;
- `persons`: `id`, `female`, `age_years` and the standardized `age`;
- `items`: `item` (the word), `english` (its translation), `pos` (its part of speech), `aoa` (its standardized age of acquisition) and `p` (its endorsement rate).

`previc_item_dif.csv` describes each word (`item`, `english`, `pos`, `aoa`) and the person covariate (`covariate`), followed by total DIF (`total`, `total_se`, `total_p`), residual DIF (`residual`, `residual_se`, `residual_ci_low`, `residual_ci_high`, `residual_p`, `residual_p_bh`), the Benjamini-Hochberg flag at a 5% false discovery rate (`flag`), and the part of total DIF explained by the item covariates (`explained`, total minus residual). DIF is a shift in difficulty in latent-SD units; positive values mean harder for girls or for older children.

`tables.md` reports impact on the latent mean and log-variance, the item-covariate effects and their joint tests, impact for a word of each word class, the decomposition of total DIF, the number of flags by part of speech and direction, the flagged words, and the tolerance.

The included `previc_item_dif.csv`, `tables.md` and figure were produced with MNLFAic commit 5671804, on Windows with R 4.5.2.

## `inputs/`: simulation inputs

`simulation_inputs.rds`, written by `03_simulation_inputs.R`, has the following elements.

- **`inputs`** holds two sets of generating parameters: `J267`, the PREVIC fit with all 267 words, and `J40`, a 40-word test refitted to simulated responses. Each has these elements:

  | Element | Contents |
  |---|---|
  | `J`, `K` | The number of items and of person covariates |
  | `items`, `design`, `W` | The words and the item-covariate design matrix |
  | `lambda`, `nu0` | Slopes and intercepts |
  | `alpha`, `omega` | Impact on the latent mean and log-variance |
  | `gamma` | Item-covariate effects |
  | `anchor` | The Stage-1 anchor item of the fit |
  | `previc_rows` | The rows of the words in the PREVIC data (`J40` only) |

- **`patterns`** holds the residual-DIF patterns of the factorial design, one row per test length and share (10% or 30%): `pattern` is its name (e.g. `J40_share30`), `eps` the residual DIF (words × person covariates, difficulty units), and `rho` its identification margin per person covariate. The 30% pattern of each test length contains the 10% pattern. The same patterns are used at every sample size.
- **`size_ranges`** are the ranges of the absolute sizes of residual DIF (sex: 0.25 to 1.00; age: 0.15 to 0.55), **`balance`** the share of residual-DIF words harder for the focal group (0.75), and **`rho_max`** the largest margin a drawn pattern may have (0.75).
- **`previc_sizes`** summarizes the residual DIF flagged in the PREVIC analysis (count, 10th percentile, median and 90th percentile of the absolute estimates, share positive), which informed the size ranges.

The included `simulation_inputs.rds` was set up from the PREVIC fit of an earlier development version of MNLFAic, commit 35fa52c, and the simulation conditions were built from it; it is the fixed input of the simulations. Later versions changed only Stage 3, so the PREVIC point estimates it uses are unchanged, but the PREVIC flags are not: with commit 5671804 the analysis flags 129 cells (69 for age, 60 for sex) instead of 137 (73 and 64). The flags enter the inputs in two places: `previc_sizes`, and the residual DIF of the responses that the 40-word test is refitted to. Rerunning `03_simulation_inputs.R` with commit 5671804 would therefore give slightly different 40-word parameters, and with them different conditions; to reproduce the simulations, keep the included file.

Conditions C13 and C14, which replicate the PREVIC analysis, do not use these flags. `10_main_conditions.R` takes their residual DIF from the PREVIC fit in `previc/`, and the included `main/conditions_without_persons.rds` was built from the fit of commit 5671804, so their residual DIF is on the 129 cells it flags.

## `main/`: the simulation study of the full procedure

| File or folder | Written by | Contents |
|---|---|---|
| `conditions_without_persons.rds` | `10` | The conditions without their person covariates (included): each condition's `persons` is `NULL`, and `person_spec` (`N` and `target_cor`) records how they are drawn |
| `conditions.rds` | `10`, or `restore_main_conditions()` | `conditions`, a list of conditions C1 to C14 (see below); not included, since it contains the PREVIC children's sex and age. `restore_main_conditions()` (in `R/common.R`) rebuilds it from `conditions_without_persons.rds` and the PREVIC download, checking each condition against its hash |
| `runs/<C1...C14>/reps_XXXX-YYYY.rds` | `11` | `results`, with one element per replication (not included; see below) |
| `runs/<C1...C14>/progress.log`, `runs/started_at.txt` | `11` | The time each chunk finished and the time of the first start, used to estimate the time to completion |
| `pilot/`, `pilot_projection.txt` | `11` (pilot) | The pilot replications and the projected run time (not included) |
| `summary.rds`, `summary.csv` | `12` | `overview`, with one row per condition and all performance measures; `terms`, with one row per item-covariate effect and condition; and `params`, the coverage of each parameter (in `summary.rds` only) |
| `tables.md` | `12` | Tables 1 and 2 (impact and item-covariate effects; residual DIF; by condition, grouped by the share of items with residual DIF), then tables of the conditions and the run, Stage 1, impact, item-covariate effects, residual and total DIF, standard-error ratios relative to C13, and effects by term |
| `fig_coverage_by_N.png` | `12` | Coverage of mean impact, the item-covariate effects and residual DIF by N, grouped by the share of items with residual DIF |

Each condition has these fields:

| Field | Contents |
|---|---|
| `id`, `label`, `input`, `J`, `N`, `R` | Identification and size; R is the number of replications (500) |
| `pattern` | The name of the residual-DIF pattern |
| `persons` | `female` and `age`, fixed across replications (see `make_persons()` in `R/common.R`) |
| `items`, `design`, `W`, `anchor` | The words, the design and the Stage-1 anchor |
| `gen` | The generating parameters: `lambda`, `nu0`, `alpha`, `omega`, `gamma` and `eps` |
| `truth` | The identified truth, from `identified_truth()` |
| `rho` | The true identification margin, per person covariate |
| `cor_female_age` | The correlation of the two person covariates |
| `hash` | The source of the condition's seeds |

A scored replication has the following elements (see `extract_main()` in `R/main_replicate.R`):

| Element | Contents |
|---|---|
| `rep` | The replication number |
| `stage1` | Convergence, the anchor, slopes, intercepts, log-variance impact with standard errors, and anchored DIF with standard errors |
| `impact`, `effects`, `joint`, `residual`, `total` | Estimates, standard errors, intervals and p-values |
| `nonunique_rate` | The rate of non-unique Stage-2 solutions in the bootstrap |
| `seconds` | The run time |
| `error` | Present only if the replication failed |

The raw runs (about 250 MB) are not included. `12_main_tables.R` reads them, so it can be rerun only after `11_main_run.R`. The included `summary.rds`, `summary.csv`, `tables.md` and `fig_coverage_by_N.png` come from a run on a Linux computing cluster (R 4.5.1, MNLFAic 0.1.1 at commit 5671804); their version stamp is that of the computer that ran `12_main_tables.R`.

A rerun on another platform gives the same data, point estimates and Stage-1 results. The bootstrap draws are made with the symmetric square root of their covariance matrix, which, unlike other matrix square roots, does not depend on the conventions of the linear-algebra library, so they should agree up to rounding error. Rounding can still occasionally change which side of a threshold or a tie a quantity falls on, so intervals, p-values and flags of single replications may differ slightly; the performance measures should agree within Monte Carlo error. (This has not been checked on a second platform for commit 5671804.)

## `development/`: the development study

These outputs come from the scripts in `../development/` (see [its README](../development/README.md)). Unlike the rest of this folder, `conditions.rds` cannot be rebuilt from the replication package: it is the fixed input of the study. The included summary, tables and figures come from a run on a Linux computing cluster (R 4.5.1, MNLFAic 0.1.1 at commit 5671804).

| File or folder | Written by | Contents |
|---|---|---|
| `conditions.rds` | `stage23_conditions.R` (research pipeline) | `conditions`, a list of the 72 conditions; `inputs`, the generating parameters and Stage-1 covariance for 267 and 40 words; `grid`, the design; and `N_ref` |
| `stage23_summary.rds` | `stage23_run.R` (`stage23_summarize()`) | `long`, one row per condition, procedure, quantity and parameter; `overview`, one row per condition and procedure; `per_rep`, one row per replication and procedure; and `versions`, the code the chunks were run with |
| `stage23_summary_long.csv`, `stage23_summary_overview.csv` | `stage23_summarize()` | `long` and `overview` as CSV files (not included; `long` is about 90 MB) |
| `stage23_report/` | `stage23_tables.R` | The tables (`tables.md`, and `tables.tex` for the supplement) and figures of the Stage 2-3 study |
| `stage23_runs/` | `stage23_run.R` | Raw chunks of 25 replications, with `progress.log` and `started_at.txt` (about 520 MB; not included) |
| `stage23_pilot/`, `stage23_pilot_projection.txt` | `stage23_pilot()` | The pilot replications and the projected run time (not included) |

In `long` and `overview`, rejections, flags, false discovery rates and power are given for residual-DIF p-values on the logit scale (the package's; e.g. `reject`, `resid_typeI`, `bh_fdr`) and on the difficulty scale (the same names with `_diff`). `long` also gives the generating slope of each residual- and total-DIF cell's item (`slope`).
