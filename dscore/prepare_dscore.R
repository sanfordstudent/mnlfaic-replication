# ─────────────────────────────────────────────────────────────────────────────
# Prepare the D-score data for the Mplus models of the supplement.
#
# The data are responses to the Dutch Development Instrument (DDI) from the
# SMOCC cohort, released with the D-score study of Weber et al. (2019). They
# are downloaded from the Item Response Warehouse (table
# "dscore_dutch_weber_2019"; the irw package asks for a free Redivis login
# the first time) and are not redistributed with this replication package.
#
# Preparation:
#   - wave 8 (age about 18 months), records with no missing values except
#     possibly the age at assessment (agedays, not used);
#   - the 12 items with the most responses in that wave. In alphabetical
#     order of item name they are four cognitive (cm...), four fine motor
#     (fm...) and four gross motor (gm...) items, the order the Mplus inputs
#     assume;
#   - one row per child with a wave-8 record. Children who were not
#     administered some of the 12 items have those responses missing. The 14
#     children with none of the 12 items have only missing responses; Mplus
#     drops them, leaving 1,709;
#   - columns: id, female (1 = girl), cov_gagebrth (gestational age at birth
#     in days; not used by the models) and the 12 items, named without their
#     "ddi" prefix.
#
# Run from the replication folder: Rscript dscore/prepare_dscore.R
#
# Output: dscore/dscore_w8_full.dat (tab-delimited, no header, "." for
# missing), read by the three .inp files in this folder.
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")

raw <- irw::irw_fetch("dscore_dutch_weber_2019") |> as_tibble()

wave8 <- raw |>
  filter(wave == 8) |>
  drop_na(-agedays)
stopifnot(!anyDuplicated(select(wave8, id, item)))

# The 12 items with the most responses (no tie at the cut-off).
counts <- wave8 |> count(item, sort = TRUE)
stopifnot(counts$n[12] > counts$n[13])
items <- sort(counts$item[1:12])

# Person covariates must be constant within child.
children <- wave8 |> distinct(id, cov_gender, cov_gagebrth)
stopifnot(!anyDuplicated(children$id))

responses <- wave8 |>
  filter(item %in% items) |>
  select(id, item, resp) |>
  pivot_wider(names_from = item, values_from = resp)

dat <- children |>
  left_join(responses, by = "id") |>
  mutate(female = as.numeric(cov_gender == "Female")) |>
  select(id, female, cov_gagebrth, all_of(items)) |>
  rename_with(~ sub("^ddi", "", .x), all_of(items)) |>
  arrange(id)

write_tsv(dat, path("dscore", "dscore_w8_full.dat"), na = ".", col_names = FALSE)

none <- rowSums(!is.na(dat[, -(1:3)])) == 0
cat(sprintf("%d children with a wave-8 record (%d girls); %d with none of the 12 items, %d analyzed\n",
            nrow(dat), sum(dat$female), sum(none), sum(!none)))
cat("Items:", names(dat)[-(1:3)], "\n")
cat("Written:", path("dscore", "dscore_w8_full.dat"), "\n")
