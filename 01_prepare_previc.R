# ─────────────────────────────────────────────────────────────────────────────
# 01. Prepare the PREVIC data.
#
# The Parent Report of Expressive Vocabulary in Children (PREVIC; Bohn et al.)
# asks parents whether their child has ever used each of 379 German words.
# The data are downloaded from the Item Response Warehouse (table
# "previc_bohn2023"; the irw package asks for a free Redivis login the first
# time). They are not redistributed with this replication package.
#
# Preparation:
#   - items are words; part of speech, age of acquisition (AoA) and the
#     English translation are properties of the word;
#   - words with an endorsement rate of 95% or more are removed: they carry
#     almost no information and leave too few non-endorsements within groups
#     to estimate their DIF;
#   - person covariates: female (1 = girl) and age, the child's mean age over
#     their records (a few children's ages differ slightly across records),
#     standardized across children.
#
# Output: results/previc/previc_data.rds (responses, persons, items).
# ─────────────────────────────────────────────────────────────────────────────

source("R/common.R")

raw <- irw::irw_fetch("previc_bohn2023") |> as_tibble()

# Word properties must be constant within word.
words <- raw |>
  group_by(item) |>
  summarise(n_versions = n_distinct(itemcov_word_type, itemcov_aoa, itemcov_english_trans),
            pos = first(itemcov_word_type), aoa = first(itemcov_aoa), english = first(itemcov_english_trans),
            p = mean(resp), .groups = "drop")
stopifnot(all(words$n_versions == 1))

items <- words |>
  filter(p < 0.95) |>
  select(item, english, pos, aoa, p) |>
  arrange(item)

persons <- raw |>
  group_by(id) |>
  summarise(n_sex = n_distinct(cov_sex), female = as.numeric(first(cov_sex) == "f"),
            age_years = mean(cov_age), .groups = "drop") |>
  arrange(id)
stopifnot(all(persons$n_sex == 1))
persons <- persons |>
  mutate(age = as.vector(scale(age_years))) |>
  select(id, female, age_years, age)

# Responses: one row per child, one column per word (every child has a
# response to every word).
responses <- raw |>
  filter(item %in% items$item) |>
  select(id, item, resp) |>
  pivot_wider(names_from = item, values_from = resp) |>
  arrange(id)
stopifnot(identical(responses$id, persons$id))
responses <- responses |>
  select(all_of(items$item)) |>
  as.matrix()
rownames(responses) <- persons$id
stopifnot(!anyNA(responses))

saveRDS(list(responses = responses, persons = persons, items = items, version = version_stamp()),
        results_path("previc", "previc_data.rds"))

cat(sprintf("N = %d children (%d girls), J = %d words (of %d)\n",
            nrow(responses), sum(persons$female), ncol(responses), nrow(words)))
print(count(items, pos))
cat(sprintf("Age: mean %.2f years, SD %.2f. Correlation of female and age: %.3f\n",
            mean(persons$age_years), sd(persons$age_years), cor(persons$female, persons$age)))

