# Every number on the site is computed here, from data/parameters.csv.
# Needs R/setup.R and R/model.R. The render stops if a consistency check fails.

p <- read_params()
base_sev <- severity(p)
grid <- seq(0, 2e8, length.out = 4001)

# Headline results: posterior-predictive distribution from a two-dimensional
# Monte Carlo (outer loop: parameters; inner loop: simulated years).
run_predictive <- function(alpha = p$alpha, beta = p$beta,
                           k = p$obs_k, years = p$obs_t) {
  set.seed(p$seed)
  sets <- draw_parameter_sets(p, p$n_sets, alpha, beta, k, years)
  c(simulate_2d(p, sets, grid = grid), list(sets = sets))
}
pp <- run_predictive()

pp_sorted <- sort(pp$total)
var_95 <- quantile(pp$total, 0.95, names = FALSE)
var_99 <- quantile(pp$total, 0.99, names = FALSE)
stats_total     <- loss_stats(pp$total)
stats_primary   <- loss_stats(pp$primary)
stats_secondary <- loss_stats(pp$secondary)
p_zero <- mean(pp$total == 0)

ci <- function(stat, level) {
  quantile(pp$per_set[, stat], c((1 - level) / 2, (1 + level) / 2), names = FALSE)
}

set.seed(p$seed)
mc_ci_95 <- boot_var(pp$exceed, grid, p$n_inner, 0.95)
mc_ci_99 <- boot_var(pp$exceed, grid, p$n_inner, 0.99)

# Histogram of loss-event years
x_max <- ceiling(quantile(pp$total, 0.995, names = FALSE) / 1e6)
bin_width <- 0.5
event_years <- pp$total[pp$total > 0] / 1e6
hist_df <- tibble(
  loss = seq_len(ceiling(x_max / bin_width)) * bin_width - bin_width / 2
) |>
  mutate(share = tabulate(ceiling(event_years / bin_width), nbins = n()) /
           length(event_years))
hist_mode <- hist_df$loss[which.max(hist_df$share)]
event_median <- median(event_years)
rm(event_years)

# Average components by percentile band of total loss
band_levels <- c("0 to 75th", "75th to 95th", "95th to 99th", "Above 99th")
trial_band <- cut(pp$total, c(-Inf, quantile(pp$total, c(0.75, 0.95, 0.99)), Inf),
                  labels = band_levels)
band_n <- tabulate(trial_band, nbins = 4)
bands <- tibble(
  band = factor(band_levels, band_levels),
  primary   = rowsum(pp$primary, trial_band)[, 1] / band_n,
  secondary = rowsum(pp$secondary, trial_band)[, 1] / band_n
)
rm(trial_band)

# Exceedance curves of the individual parameter sets
fan_keep <- grid <= x_max * 1e6
prob_sets <- pp$exceed[, fan_keep] / p$n_inner
at_var99 <- quantile(prob_sets[, which.min(abs(grid[fan_keep] - var_99))],
                     c(0.1, 0.9), names = FALSE)

# Updating on firm history, and alternative priors
summarise_scenario <- function(run, alpha, beta) {
  lambda_q <- qgamma(c(0.05, 0.95), alpha, beta)
  tibble(
    lambda_mean = alpha / beta,
    lambda_90 = paste(formatC(lambda_q, format = "f", digits = 2), collapse = " to "),
    mean = mean(run$total),
    var95 = quantile(run$total, 0.95, names = FALSE),
    var99 = quantile(run$total, 0.99, names = FALSE),
    ci99 = list(quantile(run$per_set[, "var99"], c(0.1, 0.9), names = FALSE))
  )
}
curve_of <- function(run) colSums(run$exceed) / (nrow(run$exceed) * p$n_inner)

history <- list(
  "Base case (no history)" = c(k = p$obs_k, t = p$obs_t),
  "No events in 5 years"   = c(k = 0, t = 5),
  "One event in 5 years"   = c(k = 1, t = 5)
)
history_runs <- imap(history, \(h, name) {
  run <- if (name == "Base case (no history)") pp else
    run_predictive(k = h[["k"]], years = h[["t"]])
  list(row = summarise_scenario(run, p$alpha + h[["k"]], p$beta + h[["t"]]),
       curve = curve_of(run))
})
history_rows <- list_rbind(map(history_runs, "row"), names_to = "scenario")

priors <- list(
  "Vague (shape 1)"             = c(a = 1, b = p$beta / p$alpha),
  "Base (elicited)"             = c(a = p$alpha, b = p$beta),
  "Informative (4x the weight)" = c(a = 4 * p$alpha, b = 4 * p$beta)
)
prior_rows <- imap(priors, \(q, name) {
  run <- if (name == "Base (elicited)") pp else run_predictive(q[["a"]], q[["b"]])
  summarise_scenario(run, q[["a"]] + p$obs_k, q[["b"]] + p$obs_t)
}) |>
  list_rbind(names_to = "scenario")

# Point-estimate runs for one-way sensitivities. The shared seed gives common
# random numbers, so differences between rows reflect the input changed.
run_point <- function(lambda = p$lambda, sev = base_sev, rho = p$rho) {
  set.seed(p$seed)
  simulate_losses(p$n_trials, lambda, sev, rho)
}
point <- run_point()
point_var99 <- quantile(point$total, 0.99, names = FALSE)

lambdas <- c(0.10, 0.30, 0.50)
lambda_names <- c("λ = 0.10", "λ = 0.30", "λ = 0.50")
lambda_runs <- map(set_names(lambdas, lambda_names), \(l) run_point(lambda = l)$total)
lambda_stats <- map(lambda_runs, loss_stats)

multipliers <- c(0.8, 1.0, 1.2, 1.5)
scaled <- function(m, hold) {
  sp <- base_sev$sigma_p * m
  ss <- base_sev$sigma_s * m
  if (hold == "mean") return(severity(p, sigma_p = sp, sigma_s = ss))
  modifyList(base_sev, list(sigma_p = sp, sigma_s = ss))
}
sigma_stats <- map(set_names(c("mean", "median")), \(hold)
  map(multipliers, \(m) loss_stats(run_point(sev = scaled(m, hold))$total)))

span <- function(s) diff(range(map_dbl(s, "var99")))
sigma_span <- span(sigma_stats$mean)
sigma_span_median <- span(sigma_stats$median)
lambda_span <- span(lambda_stats)

rhos <- c(0, 0.5, 1)
rho_stats <- map(rhos, \(r) loss_stats(run_point(rho = r)$total))

size_var99 <- map_dbl(c(0.5, 2), \(s)
  loss_stats(run_point(sev = severity(modifyList(p, list(size = s))))$total)[["var99"]])

# Checks
analytic_zero <- dnbinom(0, size = p$alpha + p$obs_k,
                         prob = (p$beta + p$obs_t) / (p$beta + p$obs_t + 1))
stopifnot(
  all.equal(pp$total, pp$primary + pp$secondary),
  abs(mean(point$total == 0) - dpois(0, p$lambda)) < 0.005,
  abs(p_zero - analytic_zero) < 0.005,
  abs(mean(point$total) / (p$lambda * mean_event_loss(base_sev)) - 1) < 0.02,
  abs(mean(pp$total) / (mean(pp$sets$lambda) * mean_event_loss(base_sev)) - 1) < 0.02,
  p$mode != "mean_match" ||
    abs(pp$mean_event_loss / (p$fs_mean * p$size) - 1) < 0.01,
  var_95 < var_99
)
