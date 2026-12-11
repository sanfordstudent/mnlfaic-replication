# Figure of the PREVIC analysis: residual DIF around the DIF explained by the
# item covariates. For each person covariate, every word's estimated total
# DIF is plotted within its word class, at its age of acquisition (AoA,
# standardized over all words as in the fit; each class has its own AoA
# axis, centered at AoA = 0). The line of a class is the DIF explained by the
# item covariates: its part-of-speech effect plus the AoA effect. A word's
# vertical distance from the line is its residual DIF. Filled points:
# residual DIF flagged by Benjamini-Hochberg. Labeled: the words named in the
# text.
#   item_dif         item-level results (02_previc_analysis.R)
#   category_effects fit$inference$category_effects

previc_figure <- function(item_dif, category_effects) {
  cov_labels <- c(female = "Gender (+ = harder for girls)", age = "Age (+ = harder for older children)")
  classes <- c("noun", "verb", "adjective")
  examples <- tribble(
    ~covariate, ~english,
    "female", "dancer", "female", "fashion", "female", "marry", "female", "knit", "female", "satellite",
    "female", "pliers", "female", "petrol", "female", "kick", "female", "orchid", "female", "exact",
    "female", "ravishing", "female", "away from",
    "age", "ruler", "age", "comma", "age", "alphabetic", "age", "sixty")
  # Labels that differ from the translation in the data: "abseits" is the
  # football term (offside).
  relabel <- c(`away from` = "offside")

  # AoA in SD over all words; each class spans class +/- width, with AoA in
  # [-half, half] SD.
  words <- distinct(item_dif, item, aoa)
  aoa_mean <- mean(words$aoa); aoa_sd <- sd(words$aoa)
  half <- ceiling(max(abs(words$aoa - aoa_mean) / aoa_sd) * 10) / 10
  width <- 0.45
  to_x <- function(class, z) class + width * z / half

  points <- item_dif |>
    mutate(class = match(pos, classes), z = (aoa - aoa_mean) / aoa_sd, x = to_x(class, z),
           status = factor(if_else(flag, "flagged", "not"), levels = c("not", "flagged")),
           label = if_else(paste(covariate, english) %in% paste(examples$covariate, examples$english),
                           coalesce(relabel[english], english), NA_character_))
  aoa_range <- words |>
    left_join(distinct(item_dif, item, pos), by = "item") |>
    group_by(pos) |>
    summarise(z_lo = (min(aoa) - aoa_mean) / aoa_sd, z_hi = (max(aoa) - aoa_mean) / aoa_sd)
  slopes <- as_tibble(category_effects) |> filter(term == "aoa") |> select(covariate, slope = est)
  lines <- as_tibble(category_effects) |>
    filter(startsWith(term, "pos_")) |>
    mutate(pos = sub("^pos_", "", term), class = match(pos, classes)) |>
    left_join(slopes, by = "covariate") |>
    left_join(aoa_range, by = "pos") |>
    mutate(covariate = factor(covariate, levels = levels(item_dif$covariate)),
           x = to_x(class, z_lo), xend = to_x(class, z_hi), y = est + slope * z_lo, yend = est + slope * z_hi)
  status_values <- list(colour = c(not = "grey55", flagged = "white"), fill = c(not = NA, flagged = "#2a78d6"),
                        size = c(not = 1.3, flagged = 1.8))
  status_labels <- c(not = "Residual DIF not flagged", flagged = "Residual DIF flagged")
  # AoA ticks at -2, 0 and 2 SD in each class, with the class name above 0
  ticks <- expand_grid(class = seq_along(classes), z = c(-2, 0, 2)) |>
    mutate(x = to_x(class, z),
           label = if_else(z == 0, paste0(c("Nouns", "Verbs", "Adjectives")[class], "\n0"),
                           paste0("\n", sub("-", "−", z))))

  ggplot(points, aes(x, total)) +
    geom_hline(yintercept = 0, colour = "grey60", linewidth = 0.3) +
    geom_point(data = filter(points, !flag), aes(colour = status, fill = status, size = status), shape = 21, stroke = 0.4) +
    geom_point(data = filter(points, flag), aes(colour = status, fill = status, size = status), shape = 21, stroke = 0.4) +
    geom_segment(data = lines, aes(x = x, xend = xend, y = y, yend = yend),
                 inherit.aes = FALSE, linewidth = 1.1, colour = "grey10") +
    ggrepel::geom_text_repel(aes(label = label), size = 2.8, colour = "grey20", min.segment.length = 0,
                             segment.colour = "grey50", segment.size = 0.3, max.overlaps = Inf, seed = 1, na.rm = TRUE) +
    facet_wrap(~covariate, scales = "free_y", labeller = as_labeller(cov_labels)) +
    scale_x_continuous(breaks = ticks$x, labels = ticks$label) +
    scale_colour_manual(values = status_values$colour, labels = status_labels, name = NULL) +
    scale_fill_manual(values = status_values$fill, labels = status_labels, name = NULL, na.value = NA) +
    scale_size_manual(values = status_values$size, labels = status_labels, name = NULL) +
    labs(x = "Age of acquisition (standardized)", y = "Total DIF") +
    theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
          axis.text.x = element_text(lineheight = 1.1), axis.title.x = element_text(size = 9, colour = "grey30"),
          strip.background = element_blank(), strip.text = element_text(hjust = 0, face = "bold"),
          legend.position = "bottom", legend.margin = margin(0, 0, 0, 0))
}
