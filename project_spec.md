# Project spec: Bayesian Cybersecurity Loss Forecasting

**Tier:** Medium (5 rendered pages, the top of the tier; `license.qmd` does not count). A further page needs approval.

**Audience:** board members, risk committee chairs, CISOs and CFOs.

| Page | Label | Contents |
|---|---|---|
| `index.qmd` | Overview | Introduction with headline results, three insights, conclusion |
| `model.qmd` | Model | FAIR, data and calibration, loss model, why Bayesian, references |
| `results.qmd` | Results | Loss distribution, exceedance curve, VaR table, uncertainty, firm history, prior strength |
| `sensitivity.qmd` | Sensitivity | Event frequency, severity spread, loss dependence |
| `reproducibility.qmd` | Reproducibility | Skill template, including scope and limits |

## Decisions

- Every table and plot has "How to read" and "What it tells you" notes, with numbers from inline R.
- Parameters stay in `data/parameters.csv` (not `params.yaml`), for its source and basis columns.
- Three existing charts stay interactive (plotly); other charts are static ggplot2.
- No `freeze`: a parameter-file edit must change every page on the next render.
- `code-tools` is off.

## Open

- Whether quoting IBM report figures needs Ponemon Institute permission (flagged on the Reproducibility page).
