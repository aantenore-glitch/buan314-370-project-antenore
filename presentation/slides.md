---
marp: true
theme: default
paginate: true
size: 16:9
title: Who Bears the Burden of Childbirth in New York State?
style: |
  section { font-size: 26px; }
  h1 { color: #0e3d7e; }
  h2 { color: #0e3d7e; }
  table { font-size: 20px; }
  .small { font-size: 18px; color: #555b63; }
  section.split { font-size: 21px; padding: 50px 40px 50px 50px; }
  section.split h2 { font-size: 30px; }
  section.split table { font-size: 15px; }
  section.dense { padding-top: 40px; }
  section.dense table { font-size: 15px; }
  section.dense table th, section.dense table td { padding: 2px 12px; }
---

<!-- Timing: 10 slides, about 8 to 10 minutes. Every number on these slides is taken from output/tables/ or documentation/model_notes.md. -->

# Who Bears the Burden of Childbirth in New York State?

**Charges, complications, and a $10M quality-improvement grant**
New York inpatient deliveries, 2022 · N = 197,979

BUAN 314/370 · Prepared for the NY State Medicaid Health Equity Director

<span class="small">Data: NYSDOH SPARCS De-Identified Hospital Inpatient Discharges 2022 (Health Data NY, 5dtw-tffi)</span>

<!--
Speaker notes (0:00–0:45):
- Our client is the State Medicaid Health Equity Director.
- She asked three questions. Who bears the highest financial and clinical burden at childbirth? Can we estimate charges and complication risk at admission? How should a fixed $10 million grant be split across regions?
- We used every inpatient delivery in New York in 2022: 197,979 of them.
-->

---

## The data and how we cleaned it

- **Source:** NYSDOH SPARCS de-identified inpatient file, 2022, downloaded by script with a SHA-256 checksum recorded
- **Scope:** 221,014 pregnancy-related discharges → **197,979 deliveries** (APR DRG 539, 540, 541, 542, 560)
- **Cleaning:** an approved 15-item plan, applied by `scripts/03_wrangle_data.R`; **33 of 33 automated checks pass**
- **Definitions:** every field verified against NYSDOH's official 2022 Data Dictionary
- **Outcomes:**
  - total charges (USD, raw scale)
  - Major/Extreme severity of illness (0/1)

<!--
Speaker notes (0:45–1:45):
- Everything is reproducible: numbered scripts 01 to 07, and the raw file is never edited.
- We removed 23,035 non-delivery stays, such as antepartum and postpartum admissions.
- We kept every delivery after that, including the 348 whose hospital NYSDOH redacts for confidentiality.
-->

---

## Finding 1 — Black mothers face higher charges and nearly twice the complication rate

| Race/ethnicity | Deliveries | Mean charges | Median charges | Major/Extreme |
|---|---|---|---|---|
| Non-Hispanic White | 86,041 | $28,461 | $24,401 | 8.93% |
| Hispanic (any race) | 39,656 | $36,631 | $31,742 | 14.64% |
| **Non-Hispanic Black** | **21,163** | **$37,425** | **$31,543** | **17.16%** |
| Non-Hispanic Other/Multi | 29,766 | $36,164 | $32,092 | 12.79% |
| Unknown ethnicity | 21,353 | $33,998 | $28,680 | 12.47% |

<!-- _class: split -->
![bg right:46% fit](../output/figures/fig03_severity_by_race_ethnicity.png)

<!--
Speaker notes (1:45–2:45):
- Chart: fig03_severity_by_race_ethnicity.png.
- Black deliveries average $37,425 against $28,461 for White deliveries.
- 17.2% are Major or Extreme severity, against 8.9%: nearly double.
- The confidence intervals do not overlap.
-->

---

## Finding 2 — Payer doesn't explain it

| Payer | Deliveries | Mean charges | Major/Extreme |
|---|---|---|---|
| Medicaid | 97,022 | $32,666 | 12.46% |
| Private | 95,643 | $33,476 | 11.46% |

**Within Medicaid:** Black 16.7% vs White 7.81% Major/Extreme
**Within Private:** Black 18.05% vs White 9.51%

<!-- _class: split -->
![bg right:46% fit](../output/figures/fig09_severity_race_by_payer.png)

<!--
Speaker notes (2:45–3:30):
- Charts: fig09_severity_race_by_payer.png (also fig04_charges_severity_by_payer.png).
- Medicaid and private deliveries look alike on charges and severity.
- The racial gap is just as large inside each payer, so this is not a Medicaid story.
-->

---

## Finding 3 — Where you deliver matters for cost

- **New York City:** $40,381 mean charges, 14.24% Major/Extreme
- **Long Island:** $38,697, 13.9%
- **Southern Tier:** $12,146, 6.37%
- **Cesarean vs vaginal:** $44,450 vs $26,746 mean charges
  - post-admission, so descriptive only

<!-- _class: split -->
![bg right:46% fit](../output/figures/fig05_regional_variation.png)

<!--
Speaker notes (3:30–4:15):
- Chart: fig05_regional_variation.png (also fig06_delivery_method.png).
- Downstate combines the highest charges with the highest severity.
- Delivery method and length of stay are decided after admission, so they never enter the models.
- The association heatmap, fig08_association_heatmap.png, shows why: the strongest correlates of charges are all post-admission.
-->

---

## Predictive models (all 197,979 rows; admission-time predictors only)

| Model | Outcome | R² | Black vs White |
|---|---|---|---|
| M1a: OLS, region | Total charges ($) | 0.170 | **+$5,779** |
| M1b: OLS, facility FE | Total charges ($) | 0.314 | **+$5,744** |
| M2a: LPM, region | Major/Extreme (0/1) | 0.016 | **+7.22 pp** |
| M2b: LPM, facility FE | Major/Extreme (0/1) | 0.042 | **+6.19 pp** |

- **Medicaid vs Private:** −$2,217 in charges (M1a); no significant severity difference (clustered p = 0.505)
- **Hispanic charge gap in M1a:** +$1,316, not significant with facility-clustered SEs (p = 0.387)

<!--
Speaker notes (4:15–5:15):
- Chart: fig14_model_coefficients_race_payer.png.
- Both models follow the course rules: OLS on raw charges and a linear probability model, using all rows, with no split and no class weights.
- Predictors are race/ethnicity, payer, age group, admission type, and region or facility.
- We report conventional and facility-clustered standard errors. The Black coefficients are significant under both.
-->

---

## Finding 4 — The Black–White gap persists inside the same hospital

| Gap vs Non-Hispanic White | Raw | Within hospital | Share within |
|---|---|---|---|
| Black — charges | $8,964 | $5,744 | **64%** |
| Black — severity | 8.23 pp | 6.19 pp | **75%** |
| Hispanic — charges | $8,169 | $3,440 | 42% |

<!-- _class: split -->
![bg right:46% fit](../output/figures/fig14_model_coefficients_race_payer.png)

<!--
Speaker notes (5:15–6:00):
- This is the key insight.
- If the gap came from Black mothers delivering at expensive or high-acuity hospitals, facility fixed effects would erase it. They don't.
- 64% of the charge gap and 75% of the severity gap remain between mothers in the same hospital.
- So any fix has to work inside hospitals, not just move money between them.
-->

---

## How well can we predict complications at admission?

| M2a cutoff | Accuracy | Recall | Precision |
|---|---|---|---|
| 0.50 | 88.1% | 0.0% | — (1 delivery flagged) |
| 0.1192 (prevalence) | 51.3% | 67.3% | 15.2% |

- **Highest fitted probability:** 0.540, and the AUC is only 0.612 (0.673 with facility FE)
- **The 62 deliveries over $500k:** 0.03% of rows but 22.5% of the residual sum of squares
  - dropping them barely moves the coefficients (Black: $5,779 → $5,751)

<!-- _class: split -->
![bg right:46% fit](../output/figures/fig13_m2a_fitted_probabilities.png)

<!--
Speaker notes (6:00–7:00):
- Chart: fig13_m2a_fitted_probabilities.png (influence: fig12_m1a_cooks_distance.png).
- At 0.50 the model flags a single delivery. Its 88% accuracy just reflects how rare the outcome is.
- At the prevalence cutoff it catches two-thirds of cases, but most of its flags are false alarms.
- Lesson: admission data are good for targeting groups and facilities, not individual patients.
-->

---

<!-- _class: dense -->

## Recommended $10M allocation

**Rule:**
- Funds follow predicted Major/Extreme volume
- ≥ 60% goes to the **44 of 125** priority facilities: ≥ 50% Medicaid and ≥ 50% women of color

| Region | Allocation | To priority facilities |
|---|---|---|
| New York City | $6,442,609 | $4,489,090 |
| Long Island | $1,603,230 | $855,368 |
| Hudson Valley | $723,216 | $436,115 |
| Finger Lakes | $427,915 | $143,369 |
| Central NY | $276,983 | $76,059 |
| Western NY | $262,246 | $0 |
| Capital/Adirondack | $223,078 | $0 |
| Southern Tier | $40,725 | $0 |
| **Total** | **$10,000,000** | **$6,000,000** |

<!--
Speaker notes (7:00–8:15):
- Source: prescriptive_region_allocation.csv.
- With no minimum, priority facilities would get only 34.4% of the grant. The 60% rule raises that to $6.0M.
- That shifts money toward NYC, home to 28 of the 44 priority facilities.
- The three regions with no priority facility get $259 per predicted case, against $475 in NYC.
- Demo the website simulator here: the slider moves the minimum between 50% and 80%.
-->

---

## Recommendations

1. **Adopt the 60% rule:** $6.0M to the 44 priority facilities, in proportion to predicted Major/Extreme volume
2. **Add a within-hospital equity review at funded facilities:**
   - 75% of the Black–White severity gap is inside hospitals
   - stratify maternal-safety metrics by race/ethnicity
3. **Protect upstate access:** a small floor for the 3 regions with no priority facility
4. **Target groups, not individual patients:** recall is 0.0% at 0.50; risk screening needs prenatal data
5. **Measure impact:** track complications avoided per dollar, so the next round can optimize rather than allocate by volume

<span class="small">Report: report/static/report.pdf · Interactive site: docs/index.html · Code: scripts/01–07</span>

<!--
Speaker notes (8:15–9:30):
- Close on the one-line recommendation: fund the 60% rule, and require the funded hospitals to look inside their own walls.
- Limitations to mention if asked:
  - charges are list prices, not payments;
  - severity is coded;
  - the evaluation is in-sample by course design;
  - the allocation is a rule, not an optimization.
-->
