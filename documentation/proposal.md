# Project Proposal

**Course:** BUAN 314/370  **Author:** Antenore  **Milestones:** 1–2
**Data:** NY SPARCS Hospital Inpatient Discharges (De-Identified), 2022 — pregnancy, childbirth and puerperium discharges (see `data_provenance.md`)

## Business problem statements

### 1. Descriptive
A State Medicaid Health Equity Director needs to evaluate how total inpatient delivery charges (in U.S. dollars) and hospital length of stay (in days) differed across patient race/ethnicity, expected insurance payer, and illness severity levels across inpatient hospital delivery discharges in New York State during 2022, in order to identify which patient groups and hospital regions bear the highest financial and clinical burden during childbirth.

### 2. Predictive
At the time of a patient's inpatient hospital admission for delivery in New York State during 2022, the Health Equity Director wants two estimates based on patient demographics, race/ethnicity, insurance payer, admission type, and facility characteristics: (1) a regression estimate of total hospital delivery charges (in U.S. dollars), and (2) a classification estimate of whether the delivery involves a major or extreme severity of illness/complication (yes or no).

### 3. Prescriptive
Given those predicted complication risks and expected delivery charges, how should the State Medicaid Director allocate a fixed $10 million maternal health quality-improvement grant across state hospital regions to minimize statewide major/extreme delivery complications while ensuring at least 60% of funds target facilities serving predominantly Medicaid and women-of-color populations?

## Viability Scorecard (template)

> **Note:** This template was drafted for the project because the course's own
> 11-point scorecard was not found in the repository. If the course rules
> define different criteria, replace this table with them.

Rate each criterion **Pass**, **Concern** or **Fail** and cite evidence from the data inspection. The completed scorecard is in `data_audit.md`.

| # | Criterion | What is checked | Rating | Evidence |
|---|---|---|---|---|
| 1 | Access and provenance | Public, documented source; reproducible download; license | | |
| 2 | Size and storage | Manageable in R; under 50 MB for GitHub, or ignored and scripted | | |
| 3 | Sample size | Enough rows overall and within key subgroups | | |
| 4 | Regression target | Continuous outcome present, complete and usable | | |
| 5 | Classification target | Binary outcome definable; class balance adequate | | |
| 6 | Predictor coverage | Variables named in the problem statements exist at the needed detail | | |
| 7 | Missingness | Missing shares on key variables acceptable; pattern understood | | |
| 8 | Scope fit | Unit of analysis and filters match the business question | | |
| 9 | Leakage and timing | Predictors would be known at the decision point (admission) | | |
| 10 | Data quality | Duplicates, formats, coded values, outliers | | |
| 11 | Prescriptive feasibility | Data supports the decision variables, objective and constraints | | |
