# Ransomware loss model: parameters, severity calibration and simulation.
# Sourced by index.qmd and scripts/final_check.R. All inputs come from
# data/parameters.csv.

read_params <- function(path = "data/parameters.csv") {
  raw <- readr::read_csv(path, show_col_types = FALSE)
  row <- function(id) {
    i <- match(id, raw$parameter_id)
    if (is.na(i)) stop("parameters.csv is missing parameter ID: ", id)
    i
  }
  num <- function(id) raw$value_numeric[row(id)]
  list(
    raw         = raw,
    lambda      = num("LEF_LAMBDA"),
    plm_p50     = num("PLM_P50"),   plm_p90 = num("PLM_P90"),
    slm_p50     = num("SLM_P50"),   slm_p90 = num("SLM_P90"),
    mode        = raw$value_display[row("SEV_CALIBRATION_MODE")],
    fs_mean     = num("FS_AVG_BREACH"),
    share       = num("PRIMARY_SHARE"),
    size        = num("SIZE_SCALAR"),
    rho         = num("PS_RHO"),
    alpha       = num("LAMBDA_ALPHA"),
    beta        = num("LAMBDA_BETA"),
    obs_k       = num("OBS_EVENTS"),
    obs_t       = num("OBS_YEARS"),
    sigma_cv    = num("SIGMA_CV"),
    n_trials    = as.integer(num("MC_TRIALS")),
    n_sets      = as.integer(num("MC_OUTER")),
    n_inner     = as.integer(num("MC_INNER")),
    seed        = as.integer(num("MC_SEED"))
  )
}

# sigma always comes from the P90/P50 ratio. mu depends on the mode:
#   mean_match    E[loss] = exp(mu + sigma^2 / 2) equals the IBM-derived mean
#   median_legacy mu = log(P50), the pre-review calibration
severity <- function(p, mode = p$mode, sigma_p = NULL, sigma_s = NULL) {
  mode <- match.arg(mode, c("mean_match", "median_legacy"))
  z90 <- qnorm(0.90)
  if (is.null(sigma_p)) sigma_p <- log(p$plm_p90 / p$plm_p50) / z90
  if (is.null(sigma_s)) sigma_s <- log(p$slm_p90 / p$slm_p50) / z90

  if (mode == "mean_match") {
    mu_p <- log(p$share * p$fs_mean * p$size) - sigma_p^2 / 2
    mu_s <- log((1 - p$share) * p$fs_mean * p$size) - sigma_s^2 / 2
  } else {
    mu_p <- log(p$plm_p50 * p$size)
    mu_s <- log(p$slm_p50 * p$size)
  }
  list(mu_p = mu_p, sigma_p = sigma_p, mu_s = mu_s, sigma_s = sigma_s)
}

mean_event_loss <- function(s) {
  exp(s$mu_p + s$sigma_p^2 / 2) + exp(s$mu_s + s$sigma_s^2 / 2)
}

# Vectorised compound Poisson simulation. The draw order differs from the
# pre-review vapply() loop, so the same seed gives different individual trials;
# summary results agree within Monte Carlo error.
# Primary and secondary losses of one event are joined by a Gaussian copula on
# the log scale with correlation rho. All three series come from the same draws.
simulate_losses <- function(n, lambda, sev, rho) {
  n_events <- rpois(n, lambda)
  k  <- sum(n_events)
  id <- rep.int(seq_len(n), n_events)
  z1 <- rnorm(k)
  z2 <- rho * z1 + sqrt(1 - rho^2) * rnorm(k)
  loss_p <- exp(sev$mu_p + sev$sigma_p * z1)
  loss_s <- exp(sev$mu_s + sev$sigma_s * z2)

  annual <- function(x) {
    out <- numeric(n)
    if (k > 0) out[n_events > 0] <- rowsum(x, id, reorder = FALSE)[, 1]
    out
  }
  primary   <- annual(loss_p)
  secondary <- annual(loss_s)
  list(total = primary + secondary, primary = primary, secondary = secondary,
       n_events = k)
}

loss_stats <- function(x) {
  q <- quantile(x, c(0.50, 0.75, 0.95, 0.99), names = FALSE)
  c(mean = mean(x), p50 = q[1], p75 = q[2], var95 = q[3], var99 = q[4])
}

# Gamma(shape, rate) whose median and 5th/95th percentiles are closest (on the
# log scale) to the three elicited values. Two parameters cannot match three
# points exactly.
elicit_gamma <- function(median, p05, p95) {
  target <- log(c(p05, median, p95))
  gap <- function(par) {
    q <- qgamma(c(0.05, 0.50, 0.95), shape = exp(par[1]), rate = exp(par[2]))
    sum((log(q) - target)^2)
  }
  fit <- optim(c(log(4), log(4 / median)), gap,
               control = list(reltol = 1e-12, maxit = 2000))
  c(alpha = exp(fit$par[1]), beta = exp(fit$par[2]))
}

# Outer loop of the two-dimensional Monte Carlo: one row per parameter set.
# Sigma priors are lognormal, median at the calibrated value.
draw_parameter_sets <- function(p, m, alpha = p$alpha, beta = p$beta,
                                k = p$obs_k, years = p$obs_t) {
  base <- severity(p)
  sdlog <- sqrt(log1p(p$sigma_cv^2))
  # Lambda is stratified (one draw from each of m equal-probability slices),
  # which removes most of the sampling noise in its distribution.
  u <- (sample.int(m) - runif(m)) / m
  data.frame(
    lambda  = qgamma(u, shape = alpha + k, rate = beta + years),
    sigma_p = base$sigma_p * exp(rnorm(m, 0, sdlog)),
    sigma_s = base$sigma_s * exp(rnorm(m, 0, sdlog))
  )
}

# Inner loop. Returns the pooled posterior-predictive trials, the per-set
# statistics, and per-set counts of trials exceeding each value in `grid`.
simulate_2d <- function(p, sets, n_inner = p$n_inner, grid = NULL,
                        rho = p$rho) {
  m <- nrow(sets)
  total <- primary <- secondary <- numeric(m * n_inner)
  per_set <- matrix(NA_real_, m, 5)
  exceed <- if (!is.null(grid)) matrix(0, m, length(grid))
  event_loss <- n_events <- 0

  for (i in seq_len(m)) {
    sev <- severity(p, sigma_p = sets$sigma_p[i], sigma_s = sets$sigma_s[i])
    sim <- simulate_losses(n_inner, sets$lambda[i], sev, rho)
    at <- (i - 1) * n_inner + seq_len(n_inner)
    total[at]     <- sim$total
    primary[at]   <- sim$primary
    secondary[at] <- sim$secondary
    per_set[i, ]  <- loss_stats(sim$total)
    n_events   <- n_events + sim$n_events
    event_loss <- event_loss + sum(sim$total)
    if (!is.null(grid)) {
      below <- tabulate(findInterval(sim$total, grid, left.open = TRUE) + 1L,
                        nbins = length(grid) + 1L)
      exceed[i, ] <- n_inner - cumsum(below)[seq_along(grid)]
    }
  }
  colnames(per_set) <- c("mean", "p50", "p75", "var95", "var99")
  list(total = total, primary = primary, secondary = secondary,
       per_set = per_set, exceed = exceed,
       mean_event_loss = event_loss / n_events)
}

# Share of trials exceeding each threshold.
exceedance <- function(x, at) 1 - findInterval(at, sort(x)) / length(x)

# Monte Carlo error of a pooled VaR: resample whole parameter sets (the outer
# draws are the dominant source of simulation noise) and invert the curve.
boot_var <- function(exceed, grid, n_inner, level, reps = 200) {
  m <- nrow(exceed)
  draws <- replicate(reps, {
    prob <- colSums(exceed[sample.int(m, replace = TRUE), ]) / (m * n_inner)
    approx(prob, grid, xout = 1 - level, ties = min)$y
  })
  quantile(draws, c(0.025, 0.975), names = FALSE)
}
