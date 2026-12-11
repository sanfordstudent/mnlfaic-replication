# Replication code

This folder reproduces the empirical example and the simulation studies of the paper on anchor-free DIF analysis in moderated nonlinear factor analysis with item covariates (MNLFA-IC). All of them use the R package [MNLFAic](https://github.com/sanfordstudent/MNLFAic).

- **Scripts** (`01_*.R` to `12_*.R`) are numbered in the order they are run. Each one reads the outputs of the earlier ones.
- **`R/`** holds the functions the scripts share: setup, seeds, a parallel runner for the simulation, the code for one replication, and the figure of the empirical example. See [`R/README.md`](R/README.md).
- **`development/`** holds the simulation study of Stages 2 and 3 in the supplement, which was used to develop the method's inference procedure. See [`development/README.md`](development/README.md).
- **`results/`** receives everything the scripts write: data, fitted models, simulation runs, tables and figures. It includes the summaries, tables and figures of both simulation studies and of the empirical example, but not the raw simulation runs or the data. See [`results/README.md`](results/README.md).
- **`dscore/`** holds the supplementary D-score example: a data-preparation script and three Mplus models. See [`dscore/README.md`](dscore/README.md).
- **`replication.Rproj`** is an RStudio project; opening it sets the working directory.

## Requirements

The code needs R (4.2 or later) and the following packages:

- MNLFAic 0.2.0, installed with `remotes::install_github("sanfordstudent/MNLFAic@v0.2.0")`;
- irw, which downloads the PREVIC data from the Item Response Warehouse (<https://itemresponsewarehouse.github.io/Rpkg>);
- dplyr, tidyr, purrr, tibble, readr, ggplot2, ggrepel, knitr, digest and MASS.

The D-score example in `dscore/` also needs Mplus. The data downloads need a free Redivis account; the first call asks you to log in in the browser. The data are not redistributed with this code.

Every saved result records the MNLFAic version and, for a development version, the git commit it was installed from, so results can be matched to the version of the package that produced them. All results in `results/` were produced with the development version at commit 5671804 (stamped `0.1.1`), whose code is identical to release 0.2.0; the release changed only the version number, the documentation and its notes. The empirical example was run on Windows with R 4.5.2, and both simulation studies on a Linux computing cluster with R 4.5.1. The one exception is `results/inputs/`, the generating parameters of the simulations, which were set up from the PREVIC fit of an earlier development version, commit 35fa52c (see [`results/README.md`](results/README.md)); later versions changed only Stage 3, so the point estimates they are based on are the same. The two conditions that replicate the PREVIC analysis (C13 and C14) take their residual DIF from the PREVIC fit of commit 5671804.

## Running the scripts

The scripts expect the working directory to be this folder. Any of the following works:

- open `replication.Rproj` in RStudio;
- run the scripts from a terminal in this folder with `Rscript <script>.R`;
- call `source("<full path>/<script>.R", chdir = TRUE)`.

Run the scripts in order:

| Script | What it does | Time* |
|---|---|---|
| `01_prepare_previc.R` | Downloads PREVIC and prepares the analysis data (1,190 children, 267 words) | 1 min |
| `02_previc_analysis.R` | Fits MNLFA-IC to PREVIC and writes the tables and figure of the empirical example | 2 to 5 min |
| `03_simulation_inputs.R` | Sets up the generating parameters of the simulations (from the PREVIC fit, and for a 40-word test) and the residual-DIF patterns of the factorial design | 1 min |
| `10_main_conditions.R` | Defines the conditions of the simulation study of the full procedure (C1 to C14); not needed to reproduce the reported runs (see below) | 1 min |
| `11_main_run.R` | Runs that study: 14 conditions, 500 replications each | about 12 h on 16 cores of a computing cluster |
| `12_main_tables.R` | Writes its tables and figures | 1 min |

\*Rough wall-clock times. The run script has a pilot that projects the run time on your machine.

### Reproducing the reported simulations exactly

The conditions of the simulation study are included in `results/main/conditions_without_persons.rds`, without their person covariates, since those are the PREVIC children's sex and age and the data are not redistributed. To reproduce the reported runs, run `01_prepare_previc.R` to download the data, then go straight to `11_main_run.R`; `02`, `03` and `10` are not needed. The first pilot or run redraws the person covariates of every condition from the downloaded data, checks each condition against its stored hash (from which all of its seeds are derived), and writes `results/main/conditions.rds`, which the runs read. If anything differs, it stops with an error instead of running different conditions. To restore the conditions without starting a run, call `source("R/common.R"); restore_main_conditions()`.

Rebuilding the conditions with `10_main_conditions.R` instead needs the PREVIC fit from `02_previc_analysis.R`, and gives the same conditions only if that fit is identical to the last digit, which can fail on a different machine or R version; any difference changes every seed.

### The long run

`11_main_run.R` defines functions to be called from the R console, e.g.

```r
main_pilot(workers = 15)   # one replication per worker of the largest and smallest conditions; projects the run time
main_run(workers = 15)     # the full run
main_status()              # progress and a rough time to completion
```

From a terminal, use `Rscript 11_main_run.R pilot 15`, `Rscript 11_main_run.R run 15` or `Rscript 11_main_run.R status`. The number of workers can also be `auto`, and `run` takes an optional comma-separated list of conditions, e.g. `Rscript 11_main_run.R run 15 C1,C5`.

Runs are parallel, can be stopped and resumed at any time, and give the same results whatever the number of workers. Each worker needs up to about 1 GB of memory with 267 words and 1,190 persons, and more with 2,400 persons. [`R/README.md`](R/README.md) explains how this works.

### On a computing cluster

The run script works unchanged in batch jobs. Under SLURM, the default number of workers is the number of cores allocated to the job (`SLURM_CPUS_PER_TASK`), and the workers always use single-threaded linear algebra. A few points make cluster runs go smoothly:

- Prepare the conditions on a computer with a browser, since the data download asks for a Redivis login: run `01_prepare_previc.R` and then `source("R/common.R"); restore_main_conditions()` (see above). Then copy the whole replication folder, including `results/`, to the cluster and run from it. The runs need only `results/main/conditions.rds`, not the data download.
- Install MNLFAic and the other packages from a login node, since compute nodes often have no internet access.
- Run the pilot on the cluster first: it gives the time per replication and the memory used by the largest condition on that hardware, from which the job's wall time and memory can be set.
- A job that reaches its time limit can be resubmitted with the same command; finished chunks are skipped.
- To spread the study over several jobs, give each job its own conditions, e.g. with a job array. Results are the same as from a single run. Two jobs should not run the same condition at the same time; nothing would be corrupted, but the work would be done twice.

For example, a SLURM job array with one task per condition of the main study:

```bash
#!/bin/bash
#SBATCH --array=1-14
#SBATCH --cpus-per-task=16
#SBATCH --mem-per-cpu=3G
#SBATCH --time=12:00:00
cd /path/to/replication
Rscript 11_main_run.R run auto C${SLURM_ARRAY_TASK_ID}
```

## The studies

**The empirical example** (Section 5) fits MNLFA-IC to PREVIC, with the child's sex (`female`) and age as person covariates and each word's age of acquisition and part of speech as item covariates.

**The simulation study of the full procedure** (Section 4) simulates responses from parameters based on that fit and analyzes them with `mnlfa_ic()` at the package defaults. Twelve conditions cross test length (267 or 40 words), sample size (600, 1,190 or 2,400) and the share of words with residual DIF (10% or 30%), with residual DIF of fixed absolute sizes informed by the PREVIC estimates (sex: 0.25 to 1.00 latent SD; age: 0.15 to 0.55 per SD of age), 75% of it in the same direction. Each test length and share has one pattern, used at every sample size, and the 30% pattern contains the 10% pattern. Two further conditions replicate the PREVIC analysis itself, with the person covariates as observed and with a correlation of 0.5 between them.

The generating parameters come from `03_simulation_inputs.R`:

- **267 words:** the PREVIC estimates, i.e., the slopes, intercepts and variance impact of Stage 1, and the impact and item-covariate effects of Stage 2.
- **40 words:** 20 nouns, 10 verbs and 10 adjectives are sampled from the PREVIC words. Responses of the 1,190 children are simulated from the PREVIC estimates for these words (including the residual DIF flagged in the PREVIC analysis), and the model is refitted to them with `mnlfa_ic(..., inference = FALSE)`, i.e., Stages 1 and 2 without the bootstrap. The refit gives the slopes (Stage 1) and the impact and item-covariate effects (Stage 2). The intercepts and variance impact are kept from the PREVIC fit, from which the refitted values differ only by estimation error.

What is fixed and what is random:

- The generating parameters are fixed within each test length, the residual-DIF pattern within each test length and share, and the person covariates within each sample size. At N = 1,190 the persons are the PREVIC children; at N = 600 they are a subsample, and at N = 2,400 a resample with replacement, both drawn once and shared by all conditions with that N.
- Item responses and bootstrap draws are random, with seeds computed from the condition and the replication number, so they are never shared between conditions or replications.

**The development study** (supplement), a simulation study of Stages 2 and 3, was used to choose the method's inference procedure. It compares seven bootstrap procedures (null, estimate and threshold centering with four thresholds, and an oracle) across 72 conditions; its results set the package's defaults (threshold centering at √(2 log log N), symmetric intervals for impact and item-covariate effects). It runs MNLFAic's Stages 2 and 3 on Stage-1 estimates drawn from their normal approximation, and it records residual-DIF p-values on both the logit scale (the package's) and the difficulty scale. It is in `development/`, with its own README. The study of the full procedure, by contrast, fits the model to simulated responses.

## License

The code and the included results are released under the MIT License (see [`LICENSE`](LICENSE)). The PREVIC and D-score data are not included; they are available from the Item Response Warehouse under their own terms.
