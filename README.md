# Bayesian Cybersecurity Loss Forecasting

> A Bayesian FAIR Model with Parameter Uncertainty: a Monte Carlo model quantifying ransomware loss exposure for fintech firms — translating frequency and severity data from DBIR and IBM into a board-legible VaR distribution.

**Author:** Patrick Lefler

**Published:** 2026-05-18

**Rendered:** https://seeking-eureka.com/bayesian-cybersecurity-loss-forecasting/

---

## Introduction

Most fintech risk registers treat ransomware as a qualitative category. This model replaces the label with a loss curve — a full distribution of probable annual financial outcomes, expressed in dollars, with Value-at-Risk figures a CFO can act on.

---

## Overview

The model applies Factor Analysis of Information Risk (FAIR) to a ransomware scenario at a small- to mid-market fintech firm. Event frequency is Poisson with a Gamma prior that updates on a firm's own incident history. Primary loss (detection, response, restoration, notification) and secondary loss (lost business, post-breach support, fines, legal) are correlated log-normals whose means match IBM's 2024 financial industry breach cost. A two-dimensional Monte Carlo yields Value-at-Risk (VaR) with credible intervals. Ransom payments are out of scope.

The base case has no firm incident history, so its posterior equals its prior. The intervals express stated judgment, not learning from data.

---

## Key Findings

- **A median annual loss of zero is a warning.** 74.0% of simulated years have no event, yet mean annual loss is $1.9M, VaR 95 is $10.6M (80% interval $5.6M to $14.7M) and VaR 99 is $21.9M (80% interval $14.0M to $28.1M).

- **The far tail rests on the least observed assumption.** IBM publishes no percentiles. Scaling the assumed severity spread from 0.8 to 1.5 times, with the mean held, moves VaR 99 from $18.1M to $27.5M while VaR 95 barely responds.

- **Frequency is the management lever.** Cutting the event rate from 0.30 to 0.10 a year lowers expected annual loss by $1.2M and VaR 99 by $8.3M (point-estimate runs). The model does not show which controls achieve that.

---

## Reproduce

```bash
git clone https://github.com/seeking-eureka/bayesian-cybersecurity-loss-forecasting.git
cd bayesian-cybersecurity-loss-forecasting
Rscript -e "renv::restore()"
quarto render
```

---

## Tech Stack

- **Language:** R
- **Framework:** [Quarto](https://quarto.org/)
- **Primary Libraries:** tidyverse, plotly, kableExtra
- **Output:** Quarto website in `docs/` (Overview, Model, Results, Sensitivity, Reproducibility)

---

## Data Sources

| Source | Use | Year |
|--------|-----|------|
| [Verizon Data Breach Investigations Report](https://www.verizon.com/business/resources/reports/2024-dbir-data-breach-investigations-report.pdf) | Context for the frequency judgment | 2024 |
| [IBM Cost of a Data Breach Report](https://www.ibm.com/downloads/documents/us-en/107a02e94948f4ec) | Mean breach cost and cost components | 2024 |

IBM publishes averages, so the median anchors follow from matching those averages. The 90th percentile ratios (2.5x, 3.5x), the event rate, the dependence and the firm-size scalar are analyst assumptions. The event rate is informed by DBIR, not derived from it. Every input is labeled sourced, derived or assumption in `data/parameters.csv`.

---

## Repository Structure

```
.
├── index.qmd, model.qmd, results.qmd, sensitivity.qmd, reproducibility.qmd, license.qmd
├── R/                  # Setup, model functions, analysis
├── data/               # parameters.csv, the only parameter input
├── tests/              # testthat tests
├── scripts/            # Baseline, final and prior-elicitation checks
├── docs/               # Rendered website (GitHub Pages)
├── assets/, theme.scss, _brand.yml, _quarto.yml
├── images/             # Figure images from the earlier version
├── renv/, renv.lock    # Pinned packages
├── project_spec.md, INSTRUCTIONS.md, CHANGELOG.md
└── LICENSE
```

---

## Model Structure

| FAIR Component | Distribution | Base case |
|----------------|-------------|------------|
| Loss Event Frequency | Poisson, Gamma prior on the rate | Median 0.29 a year, 90% interval 0.10 to 0.62 |
| Primary loss | Log-normal | Mean $2.57M per event, P90/P50 = 2.5 |
| Secondary loss | Log-normal | Mean $3.51M per event, P90/P50 = 3.5 |
| Dependence | Gaussian copula | ρ = 0.5 |
| Simulation | Two-dimensional Monte Carlo | 1,000 parameter sets of 20,000 years, seed 42 |

---

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

## Contact

Patrick Lefler
[LinkedIn](https://www.linkedin.com/in/patricklefler/) | [GitHub Pages](https://patrick-lefler.github.io) | [Substack](https://substack.com/@pflefler)
