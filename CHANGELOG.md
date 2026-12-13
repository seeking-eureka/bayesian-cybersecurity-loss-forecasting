# Changelog

## 2026-12-13: multi-page website (branch `feature/multipage`)

- The single report is now five pages: Overview, Model, Results, Sensitivity, Reproducibility, plus a license page. No headline figure changed.
- "How to read" and "What it tells you" notes under every table and plot.
- New: reproducibility page, `testthat` tests, standard footer and license page, sidebar, logo and favicon.
- New table: what would change the conclusions, including a firm size scalar of 0.5 and 2.
- `LICENSE.md` renamed to `LICENSE`. Publication date set to May 18, 2026.
- Open: whether quoting IBM report figures needs Ponemon Institute permission.

## 2026-12-13: review fixes (branch `fix/review-2026-12`)

### Headline figures ($M)

| Figure | Old | New | Why |
|---|---|---|---|
| Mean ALE | 2.72 | 1.91 | Severity now matches the IBM mean |
| VaR 95 | 14.87 | 10.64 (80% CI 5.6 to 14.7) | Mean matching; parameter uncertainty added |
| VaR 99 | 28.58 | 21.93 (80% CI 14.0 to 28.1) | Mean matching; dependence and parameter uncertainty added |
| VaR 99 minus VaR 95 | 13.7 | 11.3 | As above |
| Primary / secondary VaR 95 | 5.73 / 9.54 | 4.53 / 6.19 | As above; same draws as the total |
| Primary / secondary VaR 99 | 10.96 / 22.02 | 8.90 / 14.55 | As above |
| VaR 95 / 99 drawn on charts | 26.02 / 43.11 | 10.64 / 21.93 | Charts conditioned on loss years; now one definition |
| Mean loss per event | 8.98 | 6.08 | IBM mean had been used as a median |
| Primary share of mean loss | 42.6% stated | 42.2% | IBM's components are 1.63 + 0.43 of 4.88; 2.08 was wrong |
| Secondary share of mean ALE | "57%" (actually 62%) | 57.8% | Computed inline |
| Years with no loss | 74.1% | 74.0% | Posterior predictive instead of a fixed rate |
| VaR 99 / mean | 10.6x | 11.5x | No longer presented as a finding about cyber risk |

### Claims withdrawn or corrected

- "Secondary loss dominates at every percentile": false at the 75th percentile.
- "Sigma matters more than lambda": with the mean held at the IBM figure, lambda moves VaR 99 more over the tested ranges. It holds only if the median is held fixed. Both are now shown.
- The claims that severity was back-solved from IBM percentiles and that nothing was assumed without documentation: IBM publishes averages. Lambda and both P90 multipliers are analyst assumptions.
- Credit-portfolio and operational-risk capital comparisons: removed (uncited).
- "100,000 trials is FAIR best practice": removed (uncited).
- Ransom payment as part of primary loss: removed; IBM's figures exclude it.
- FAIR reference now points to The Open Group O-RT 3.0.1.

### Model and code

- Bayesian layer: Gamma prior and conjugate update on event frequency, log-normal priors on both sigmas, two-dimensional Monte Carlo, credible intervals.
- Vectorised simulator in `R/model.R`. The draw order changed, so individual trials differ from the old code under the same seed. With the old calibration, VaR 99 is within 0.27 of the old value.
- Primary and secondary loss joined by a Gaussian copula (rho = 0.5); notification is primary loss.
- All inputs read from `data/parameters.csv`; render stops if consistency checks fail.
- `renv` lockfile; unused packages, `cache: true` and the committed cache removed.
- Abstract removed; headline results are in the Introduction.
