# Shows how LAMBDA_ALPHA and LAMBDA_BETA in data/parameters.csv were derived.
source("R/model.R")
g <- elicit_gamma(median = 0.30, p05 = 0.10, p95 = 0.60)
print(round(g, 3))
cat("fitted 5/50/95:", round(qgamma(c(.05, .5, .95), g["alpha"], g["beta"]), 3),
    " mean:", round(g["alpha"] / g["beta"], 3), "\n")
