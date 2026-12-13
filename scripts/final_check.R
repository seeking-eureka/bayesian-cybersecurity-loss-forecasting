# Headline figures after the review, computed with the same code and seed as
# index.qmd, plus the checks that compare the new simulator with the baseline.
source("R/model.R")
p <- read_params()
show <- function(x) print(round(x / 1e6, 2))
table_of <- function(sim) {
  rbind(total = loss_stats(sim$total), primary = loss_stats(sim$primary),
        secondary = loss_stats(sim$secondary))
}

cat("1. Posterior predictive (headline), $M\n")
set.seed(p$seed)
grid <- seq(0, 2e8, length.out = 4001)
sets <- draw_parameter_sets(p, p$n_sets)
pp <- simulate_2d(p, sets, grid = grid)
show(table_of(pp))
cat("Zero-year share:", round(mean(pp$total == 0), 4), "\n")
cat("Mean loss per event ($M):", round(pp$mean_event_loss / 1e6, 3), "\n")
for (s in c("var95", "var99")) {
  cat(s, "80% and 95% credible intervals ($M):\n")
  show(quantile(pp$per_set[, s], c(0.10, 0.90, 0.025, 0.975)))
}

cat("\n2. Point estimate (lambda =", p$lambda, "), $M\n")
set.seed(p$seed)
show(table_of(simulate_losses(p$n_trials, p$lambda, severity(p), p$rho)))

cat("\n3. median_legacy, rho = 0: reproduces the baseline within simulation error\n")
set.seed(p$seed)
old <- simulate_losses(p$n_trials, p$lambda, severity(p, "median_legacy"), 0)
show(table_of(old))
delta <- loss_stats(old$total)[["var99"]] - 28.58e6
cat("Difference in VaR 99 from baseline ($M):", round(delta / 1e6, 3), "\n")
stopifnot(abs(delta) < 0.6e6)

cat("\n4. Speed, 1e6 trials (seconds):",
    system.time(simulate_losses(1e6, p$lambda, severity(p), p$rho))[["elapsed"]], "\n")
