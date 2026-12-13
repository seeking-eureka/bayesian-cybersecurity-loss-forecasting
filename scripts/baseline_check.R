# Reproduces Table 3 of the pre-review model (commit d0e53e9) from data/parameters.csv.
# Self-contained copy of the original loop order, so it stays valid after the refactor.
# The parameter rows it reads are unchanged by the review.
p <- read.csv("data/parameters.csv")
g <- function(id) p$value_numeric[p$parameter_id == id]

lambda <- g("LEF_LAMBDA"); n <- as.integer(g("MC_TRIALS"))
z90 <- qnorm(0.90)
pmu <- log(g("PLM_P50")); psig <- (log(g("PLM_P90")) - pmu) / z90
smu <- log(g("SLM_P50")); ssig <- (log(g("SLM_P90")) - smu) / z90

set.seed(g("MC_SEED"))
ale_base <- vapply(seq_len(n), function(i) {
  k <- rpois(1, lambda)
  if (k == 0L) return(0)
  a <- rlnorm(k, pmu, psig); b <- rlnorm(k, smu, ssig)
  sum(a + b)
}, numeric(1))
decomp <- vapply(seq_len(n), function(i) {
  k <- rpois(1, lambda)
  if (k == 0L) return(c(0, 0))
  c(sum(rlnorm(k, pmu, psig)), sum(rlnorm(k, smu, ssig)))
}, numeric(2))

stats <- function(x) c(mean = mean(x), quantile(x, c(.50, .75, .95, .99))) / 1e6
cat("Baseline ($M), lambda =", lambda, ", n =", n, "\n\n")
print(round(rbind(total = stats(ale_base), primary = stats(decomp[1, ]),
                  secondary = stats(decomp[2, ])), 2))
cat("\nConditional VaR 95/99 (loss-event years):",
    round(quantile(ale_base[ale_base > 0], c(.95, .99)) / 1e6, 2), "\n")
cat("Zero-year share:", round(mean(ale_base == 0), 4), "\n")
