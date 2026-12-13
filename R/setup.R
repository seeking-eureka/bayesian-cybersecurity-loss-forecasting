# Libraries, plot theme and formatting helpers shared by every page.
library(kableExtra)
library(knitr)
library(plotly)
library(scales)
library(sessioninfo)
library(tidyverse)

brand_primary   <- "#1A1A2E"
brand_secondary <- "#16213E"
brand_accent    <- "#0F3460"
brand_highlight <- "#E94560"
brand_text      <- "#1A1A2E"

theme_brand <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      text             = element_text(color = brand_text),
      axis.title       = element_text(size = base_size - 1, color = brand_secondary),
      axis.text        = element_text(size = base_size - 2, color = brand_text),
      panel.grid.major = element_line(color = "#E5E5E5", linewidth = 0.4),
      panel.grid.minor = element_blank(),
      legend.position  = "bottom",
      legend.text      = element_text(size = base_size - 2),
      plot.background  = element_rect(fill = "#FEFEFA", color = NA),
      panel.background = element_rect(fill = "#FEFEFA", color = NA)
    )
}
theme_set(theme_brand())

# fmt_d() is for tables and plots; fmt_m() escapes the dollar sign for prose.
fmt_d <- function(x, digits = 1) {
  paste0("$", formatC(x / 1e6, format = "f", digits = digits, big.mark = ","), "M")
}
fmt_m <- function(x, digits = 1) paste0("\\", fmt_d(x, digits))
pct   <- function(x, digits = 1) paste0(formatC(100 * x, format = "f", digits = digits), "%")
rng   <- function(x) paste(fmt_d(x[1]), "to", fmt_d(x[2]))

house_table <- function(data, ...) {
  kable(data, format = "html", ...) |>
    kable_styling(
      bootstrap_options = c("striped", "hover", "condensed"),
      full_width = TRUE, position = "left", font_size = 13
    ) |>
    column_spec(1, bold = TRUE)
}

pct_axis <- function() {
  scale_y_log10(breaks = c(1e-4, 1e-3, 0.01, 0.1, 1),
                labels = c("0.01%", "0.1%", "1%", "10%", "100%"))
}
