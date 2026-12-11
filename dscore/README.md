# D-score example (supplement)

This folder reproduces the supplementary example on the Dutch Development Instrument (DDI): item-group DIF by child sex in a moderated 2PL, with the cognitive items as the anchor item group. Unlike the rest of the replication package, the models are fitted in Mplus, because they include DIF in the slopes, which MNLFAic does not estimate.

| File | Contents |
|---|---|
| `prepare_dscore.R` | Downloads the data and writes `dscore_w8_full.dat` |
| `2pl invariance dscore difficulty logslope.inp` | Latent regression 2PL: impact of sex on the latent mean, no DIF |
| `2pl difficulty dif dscore difficulty logslope.inp` | Adds item-group DIF in the difficulties of the fine and gross motor items |
| `2pl all dif dscore difficulty logslope.inp` | Adds item-group DIF in their log-slopes as well |
| `dscore_w8_full.dat` | The analysis data, written by `prepare_dscore.R` (not distributed) |

## Data

The data are the DDI responses of the SMOCC cohort, released with the D-score study of Weber et al. (2019). `prepare_dscore.R` downloads them from the Item Response Warehouse (table `dscore_dutch_weber_2019`), which needs the irw package and a free Redivis account, as for PREVIC. The data are not redistributed with this code.

The script keeps wave 8 (age about 18 months) and the 12 items with the most responses in that wave: four cognitive, four fine motor and four gross motor items. It writes one row per child with a wave-8 record (1,723 children), with the columns `id`, `female` (1 = girl), `cov_gagebrth` (gestational age at birth, not used by the models) and the 12 items. Items a child was not administered are missing (`.`). Mplus drops the 14 children with none of the 12 items, so the models are fitted to 1,709 children.

## Running the example

From the replication folder, prepare the data with

```
Rscript dscore/prepare_dscore.R
```

and then run the three `.inp` files in Mplus from this folder; each reads `dscore_w8_full.dat` from the folder it is in. The models use maximum likelihood with 30 integration points and standard errors from first-order derivatives (`estimator = MLF`), because the information matrix of the moderated models is not positive definite under `ML`. The loglikelihood is the same as under `ML`.

The models are nested, so they are compared with likelihood ratio tests computed from the loglikelihoods and numbers of parameters in the Mplus output:

| Model | Loglikelihood | Parameters |
|---|---|---|
| Latent regression | -6045.50 | 25 |
| Difficulty DIF | -6018.42 | 27 |
| Difficulty and slope DIF | -6016.08 | 29 |

## Parameterization

Each `.inp` file defines the item parameters in `MODEL CONSTRAINT`, in the difficulty form with log-linear slopes:

- logit P(y_ij = 1) = λ_ji (θ_i − b_ji);
- b_ji = b_0j + γ_k female_i;
- log λ_ji = log λ_0j + κ_k female_i,

where k is the item group of item j (fine or gross motor), and the cognitive items have no DIF. γ_k is the difficulty shift for girls in latent-SD units (positive means harder for girls), and κ_k the shift in log-slope. Mplus parameterizes the logit as λ θ − τ, so the thresholds are τ_ji = λ_ji b_ji. The latent variance is fixed at 1, with no variance impact.
