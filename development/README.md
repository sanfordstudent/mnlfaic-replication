# Development study

This folder reproduces the simulation study of Stages 2 and 3 in the supplement. The study was used to develop the method's inference procedure: it compares bootstrap procedures for inference after the Stage-2 transformation, across 72 conditions, and its results set the defaults that MNLFAic uses: threshold centering at √(2 log log N), and symmetric intervals for impact and item-covariate effects.

The study runs Stages 2 and 3 with MNLFAic itself (`ml1_inference()`), so it evaluates the inference the package carries out. The one procedure the package does not offer, the oracle, is in a small helper file that reuses the package's own Stage-3 code (see below).

## How the study works

The study does not fit the model to simulated responses. Each replication draws the Stage-1 estimates from their normal approximation, centered at the anchored generating parameters, with the covariance matrix of a Stage-1 fit scaled to the sample size. It wraps the draw as a Stage-1 fit and runs MNLFAic's Stage 2 and Stage 3 on it with each procedure. This makes a replication cheap enough to compare many procedures, and isolates the parts of the method that the study is about.

The procedures are bootstrap centerings:

- null-centered (Chen et al.'s code) and estimate-centered (Chen et al.'s paper);
- threshold-centered, with four thresholds: √(2 log log N) (the default), √(log N), 3, and √(2 log(JC));
- the oracle: threshold centering at the true set of DIF-free cells, a benchmark that is not available in practice.

All procedures in a replication use the same bootstrap draws (common random numbers). Residual- and total-DIF p-values are recorded on the logit scale, as the package computes them, and on the difficulty scale, for comparison.

The conditions cross test length (267 or 40 words), sample size (600, 1,190 or 2,400), the share of words with residual DIF (10% or 30%), its size (0.6 logits, 2.5 SE, or mixed between 0.5 and 6 SE) and its sign balance (50% or 75% harder for the focal group), for 72 conditions. The 267-word parameters come from the research code's fit of PREVIC; the 40-word parameters come from a fit to responses simulated from 40 of its words. The Stage-1 draws of each replication are the same as in the study's first run, with the research code.

## Files

| File | Contents |
|---|---|
| `stage23_conditions.R` | How the conditions were built (for documentation; see below) |
| `stage23_core.R` | One replication, with all seven procedures, and the sums over a chunk of replications |
| `oracle_inference.R` | The oracle: MNLFAic's threshold-centered Stage 3 at a given set of DIF-free cells (see below) |
| `stage23_run.R` | Functions to pilot, run, monitor and summarize the study |
| `stage23_tables.R` | The tables and figures |

The outputs are in `../results/development/` (see [its README](../results/README.md)).

### The oracle helper

MNLFAic's threshold centering estimates the set of DIF-free cells; the oracle uses the true set, which the package cannot be given. `oracle_inference()` repeats the package's Stage 3 for a given set, using the package's internal functions (`MNLFAic:::`). Because internals can change between versions, two checks run on every worker before its first replication, and stop the run if they fail:

- `oracle_check_internals()`: the internal functions it needs exist;
- `oracle_check()`: given the set that the package's own threshold rule chose, `oracle_inference()` reproduces the package's threshold-centered results exactly (same seed, so the same draws).

## Running

The code needs R (4.2 or later) with MNLFAic, ggplot2 and knitr. It needs MNLFAic 0.2.0 or later, which draws the bootstrap in centered difficulty coordinates (so that results do not depend on the Stage-1 anchor) and returns both p-value scales. The included results were produced with the development version at commit 5671804, as was the study of the full procedure; its code is identical to release 0.2.0:

```r
remotes::install_github("sanfordstudent/MNLFAic@v0.2.0")
```

Run everything from the replication folder.

**Conditions.** `results/development/conditions.rds` is provided and is the fixed input of the study. `stage23_conditions.R` shows how it was built, but cannot be run from this package: it starts from the research code's Stage-1 fit of PREVIC and uses the research code that preceded MNLFAic (Stage-1 estimation, data simulation, Stages 2 and 3, and the identification condition), which is not included.

**The study.** From the R console:

```r
source("development/stage23_run.R")
stage23_pilot(workers = 15)   # a few minutes; projects the run time
stage23_run(workers = 15)     # the full run: 72,000 replications
stage23_status()              # progress and a rough time to completion
stage23_summarize()           # writes results/development/stage23_summary.rds
```

From a terminal, use `Rscript development/stage23_run.R pilot 15`, `... run 15`, `... status` or `... summarize`. The number of workers can also be `auto`, and `run` takes an optional list of condition ids (1 to 72), e.g. `Rscript development/stage23_run.R run 15 1-36` or `... run 15 5,7,40-72`.

Then `Rscript development/stage23_tables.R` writes the tables and figures. The run is parallel, can be stopped and resumed at any time, and gives the same results whatever the number of workers: each replication's seed is fixed by its condition and number. Every chunk records the MNLFAic version and commit it was run with, and `stage23_summarize()` warns if chunks from different versions are mixed. The raw chunks are not included; the summary is.

A replication costs two to three times as much as in the first run, mostly linear algebra that MNLFAic's Stage 3 repeats for each procedure. The pilot projects the run time on your machine: about 31 hours for the whole study in one job on 16 cores of a computing cluster, and much less with a job array (below). Throughput depends on memory bandwidth as much as on cores: on a laptop, 2 and 9 workers gave the same throughput.

### On a computing cluster

The run script works unchanged in batch jobs, as for the main study (see the [README of the replication folder](../README.md)):

- Under SLURM, the default number of workers (`auto`) is the number of cores allocated to the job (`SLURM_CPUS_PER_TASK`), and the workers always use single-threaded linear algebra, so a multithreaded BLAS on the cluster does not oversubscribe the cores.
- Copy the whole replication folder, including `results/development/conditions.rds`, and run from it. Install MNLFAic (above) and ggplot2 and knitr from a login node.
- Run the pilot on the cluster first to set the job's wall time. Each worker needs well under 1 GB of memory.
- A job that reaches its time limit can be resubmitted with the same command; finished chunks are skipped. Jobs running different conditions can share the results folder, but two jobs should not run the same condition at the same time (nothing would be corrupted, but the work would be done twice).

For example, a SLURM job array with one task per condition:

```bash
#!/bin/bash
#SBATCH --array=1-72
#SBATCH --cpus-per-task=16
#SBATCH --mem-per-cpu=2G
#SBATCH --time=06:00:00
cd /path/to/replication
Rscript development/stage23_run.R run auto ${SLURM_ARRAY_TASK_ID}
```

Then, once all tasks are done, `Rscript development/stage23_run.R summarize` and `Rscript development/stage23_tables.R`.

**The first run.** The study was first run with the research code that preceded MNLFAic, with two further procedures (Hong and Li's numerical-derivative bootstrap, with two step sizes). Its results are not included.
