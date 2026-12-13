root <- "../.."
source(file.path(root, "R/model.R"))
p <- read_params(file.path(root, "data/parameters.csv"))

test_that("mean_match reproduces the target mean loss per event", {
  s <- severity(p, "mean_match")
  expect_equal(mean_event_loss(s), p$fs_mean * p$size)
  expect_equal(exp(s$mu_p + s$sigma_p^2 / 2), p$share * p$fs_mean * p$size)
})

test_that("median_legacy keeps the published medians", {
  s <- severity(p, "median_legacy")
  expect_equal(exp(s$mu_p), p$plm_p50 * p$size)
  expect_equal(exp(s$mu_s), p$slm_p50 * p$size)
})

test_that("components add to the total and zero years match the Poisson rate", {
  set.seed(1)
  x <- simulate_losses(2e5, 0.3, severity(p), 0.5)
  expect_equal(x$total, x$primary + x$secondary)
  expect_equal(mean(x$total == 0), dpois(0, 0.3), tolerance = 0.01)
  expect_equal(mean(x$total), 0.3 * mean_event_loss(severity(p)), tolerance = 0.03)
})

test_that("zero event rate gives zero loss", {
  x <- simulate_losses(100, 0, severity(p), 0.5)
  expect_true(all(x$total == 0))
})

test_that("the frequency prior in the parameter file matches the elicitation", {
  g <- elicit_gamma(0.30, 0.10, 0.60)
  expect_equal(unname(g), c(p$alpha, p$beta), tolerance = 0.001)
})

test_that("exceedance is the share of trials above each threshold", {
  expect_equal(exceedance(c(0, 1, 2, 3), c(0, 1.5, 3)), c(0.75, 0.5, 0))
})

test_that("a missing parameter stops with its ID", {
  f <- tempfile(fileext = ".csv")
  raw <- readr::read_csv(file.path(root, "data/parameters.csv"), show_col_types = FALSE)
  readr::write_csv(raw[raw$parameter_id != "PS_RHO", ], f)
  expect_error(read_params(f), "PS_RHO")
})
