# Milestone 4 — EDA and model notes (Parts 7 and 8)

**Data:** `data/processed/ny_sparcs_2022_deliveries_clean.csv`, all 197,979 deliveries (APR DRG 539, 540, 541, 542, 560).
**Scripts:** `scripts/04_eda.R` (tables `output/tables/eda_*.csv`, figures `fig01`–`fig09`) and `scripts/05_models.R` (tables `model_*.csv`, `prescriptive_*.csv`, figures `fig10`–`fig14`). Both are read-only on the data and reproducible top to bottom.
**Course rules followed:**
- OLS on **raw** `total_charges`, and a linear probability model on `major_extreme_severity`.
- **All rows**, no train/test split, no class weights, so every fit statistic below is in-sample.
- Admission-time predictors only.

## 1. Headline disparities (EDA, `eda_group_comparisons.csv`)

| Group | Deliveries | Mean charges | Median charges | Major/Extreme rate |
|---|---|---|---|---|
| **All deliveries** | 197,979 | $32,811 | $28,620 | 11.92% |
| Non-Hispanic White | 86,041 | $28,461 | $24,401 | 8.93% |
| Hispanic (any race) | 39,656 | $36,631 | $31,742 | 14.64% |
| Non-Hispanic Black | 21,163 | $37,425 | $31,543 | 17.16% |
| Non-Hispanic Other/Multi | 29,766 | $36,164 | $32,092 | 12.79% |
| Unknown ethnicity | 21,353 | $33,998 | $28,680 | 12.47% |
| Medicaid | 97,022 | $32,666 | $28,238 | 12.46% |
| Private | 95,643 | $33,476 | $29,786 | 11.46% |
| Medicare | 1,379 | $29,158 | $18,873 | 16.82% |
| Other government | 2,247 | $18,393 | $12,784 | 6.45% |
| Self-pay or other | 1,688 | $25,686 | $17,972 | 9.60% |

Other descriptive findings:
- **Race/ethnicity:** Non-Hispanic Black deliveries have 1.9× the White Major/Extreme rate and $8,964 higher mean charges. The gap holds within Medicaid (16.7% vs 7.8%) and within Private (18.1% vs 9.5%) (`eda_race_by_payer.csv`, fig09).
- **Region:** New York City averages $40,381 per delivery against $12,146 in Southern Tier (fig05).
- **Delivery method:** cesarean averages $44,450 against $26,746 for vaginal deliveries (fig06). Delivery method is post-admission and is not a model predictor.
- **Charges distribution:** skewness 8.7, maximum $1,468,494 (fig01).

## 2. Models (`model_fit_stats.csv`, `model_coefficients.csv`)

**Specifications:**
- **Predictors** in Models 1a and 2a: `race_ethnicity` (reference Non-Hispanic White), `payer` (reference Private), `age_group` (reference 30–49), `admission_type` (reference Elective) and `region` (reference New York City, plus a "Redacted" level).
- **Models 1b and 2b** replace region with `facility_id` fixed effects (126 levels including Redacted). Region is nested in facility, so the two can't both be in a model.
- **Never used as predictors:** LOS, total costs, delivery method, DRG and severity variables. The script checks the formulas for these.

| Model | Outcome | Parameters | R² | Adj. R² | RMSE |
|---|---|---|---|---|---|
| M1a OLS | total charges ($) | 23 | 0.1697 | 0.1696 | $25,127 |
| M1b OLS + facility FE | total charges ($) | 140 | 0.3144 | 0.3139 | $22,833 |
| M2a LPM | Major/Extreme (0/1) | 23 | 0.0164 | 0.0163 | 0.321 |
| M2b LPM + facility FE | Major/Extreme (0/1) | 140 | 0.0421 | 0.0414 | 0.317 |

Facility fixed effects significantly improve both models (incremental F-test p < 0.001, `model_facility_fe_ftests.csv`).

### Key coefficients (vs. Non-Hispanic White, vs. Private)

**Columns:** "p" uses conventional OLS SEs; "p (cluster)" uses facility-clustered SEs (`se_cluster_facility`), which allow for correlation among deliveries at the same hospital and for LPM heteroskedasticity. All three SE types are in `model_coefficients.csv`.

| Term | M1a charges ($) | p | p (cluster) | M1b charges, facility FE ($) | M2a LPM (pp) | p (cluster) | M2b LPM, facility FE (pp) |
|---|---|---|---|---|---|---|---|
| Hispanic (any race) | +1,316 | <0.001 | 0.387 | +3,440 | +4.09 | <0.001 | +3.38 |
| Non-Hispanic Black | **+5,779** | <0.001 | <0.001 | **+5,744** | **+7.22** | <0.001 | **+6.19** |
| Non-Hispanic Other/Multi | +1,570 | <0.001 | 0.199 | +2,177 | +2.30 | <0.001 | +1.82 |
| Unknown ethnicity | −159 | 0.427 | 0.915 | +2,035 | +2.42 | 0.001 | +1.60 |
| Medicaid | **−2,217** | <0.001 | 0.018 | −713 | −0.34 | 0.505 | +0.73 |
| Medicare | +3,076 | <0.001 | 0.071 | +4,184 | +6.24 | <0.001 | +5.80 |

Interpretation:
- **Black deliveries:** about $5,800 higher in charges and 7.2 percentage points more likely to be Major/Extreme, holding payer, age, admission type and region fixed. Both gaps are large and robust to clustering.
- **Hispanic and Other/Multi charge gaps:** not distinguishable from zero once SEs are clustered by facility.
- **Medicaid deliveries** are charged about $2,200 less than privately insured ones at similar hospitals in the same region. They have the same severity rate.

### Within-hospital vs. between-hospital racial gap (`model_race_gap_within_between.csv`)

**Gap measures:**
- **Raw gap:** race/ethnicity only, no other controls.
- **Adjusted gap:** Model 1a/2a, which adds payer, age, admission type and region.
- **Within-hospital gap:** Model 1b/2b, with facility fixed effects.
- **"Share within"** = within-hospital gap ÷ raw gap.

| Group | Charges: raw | adjusted | within-hospital | share within | Severity: raw (pp) | within (pp) | share within |
|---|---|---|---|---|---|---|---|
| Hispanic | $8,169 | $1,316 | $3,440 | 42% | 5.71 | 3.38 | 59% |
| Non-Hispanic Black | $8,964 | $5,779 | $5,744 | **64%** | 8.23 | 6.19 | **75%** |
| NH Other/Multi | $7,703 | $1,570 | $2,177 | 28% | 3.86 | 1.82 | 47% |
| Unknown ethnicity | $5,537 | −$159 | $2,035 | 37% | 3.54 | 1.60 | 45%|

Reading:
- **Black–White charge gap:** about two-thirds remains *within the same hospital*. It is not explained by Black patients delivering at higher-charging hospitals.
- **Black–White severity gap:** three-quarters remains within the same hospital.
- **Hispanic and Other/Multi charge gaps:** mostly *between* hospitals, because these patients deliver more often at high-charge NYC hospitals.
- **Hispanic, read with Model 1a:** the gap with facility FE ($3,440) is larger than with region only ($1,316). Within a region, Hispanic patients tend to use lower-charging hospitals, but within a given hospital they are charged more.

### LPM classification (`model_lpm_classification.csv`, in-sample)

| Model | Cutoff | TP | FP | FN | TN | Accuracy | Recall | Precision | Specificity |
|---|---|---|---|---|---|---|---|---|---|
| M2a | 0.50 | 1 | 0 | 23,589 | 174,389 | 0.881 | 0.000 | 1.000 | 1.000 |
| M2a | 0.1192 (prevalence) | 15,888 | 88,769 | 7,702 | 85,620 | 0.513 | 0.674 | 0.152 | 0.491 |
| M2b | 0.50 | 15 | 4 | 23,575 | 174,385 | 0.881 | 0.001 | 0.790 | 1.000 |
| M2b | 0.1192 (prevalence) | 15,538 | 71,800 | 8,052 | 102,589 | 0.597 | 0.659 | 0.178 | 0.588 |

- **The 0.50 cutoff:** M2a's highest fitted probability is 0.540, so the cutoff flags 1 delivery. The 88.1% accuracy is just the share of negatives; the model is useless at this cutoff.
- **The prevalence cutoff:** recall rises to about 67%, but precision is only 15–18%.
- **Ranking ability:** AUC is 0.612 (M2a) and 0.673 (M2b). Admission-time information alone predicts complications only weakly.
- **Fitted values outside [0, 1]:** M2a has none. M2b has 320 below 0, a known LPM limitation.

## 3. Residual and influence diagnostics (Model 1a)

Files: `model_m1a_diagnostics_summary.csv`, `model_m1a_top25_influential.csv`, `model_m1a_charges_over_500k.csv`; fig10–fig13.

- **Residual shape:** skewed (skewness 10.9) and heteroskedastic, fanning out with fitted charges (fig10). The Q-Q plot shows a long right tail (fig11). OLS coefficients are still unbiased means, but conventional SEs are too small, which is why the HC1 and facility-clustered SEs are reported.
- **The 62 deliveries over $500k** are 0.03% of rows but carry **22.5% of the residual sum of squares**, and all 62 exceed the Cook's distance 4/n threshold.
  - They include the single most influential delivery (Cook's D 0.096, fig12). No single point dominates: maximum leverage is 0.010.
  - They are clinically extreme: 48 of 62 are Major or Extreme severity, and the median stay is 45.5 days.
  - By region: 38 in NYC, 15 in Hudson Valley, 8 in Long Island, 1 in Finger Lakes.
  - They were kept, per plan item 6a.

## 4. Sensitivity checks (notes only; not the required models)

From `model_sensitivity.csv`:

| Term | M1a, all rows | M1a without the 62 over $500k | Log-charge model (% effect) |
|---|---|---|---|
| Hispanic | +$1,316 | +$1,382 | +3.7% |
| Non-Hispanic Black | +$5,779 | +$5,751 | +15.9% |
| NH Other/Multi | +$1,570 | +$1,703 | +5.3% |
| Unknown ethnicity | −$159 | −$310 | −0.6% |
| Medicaid | −$2,217 | −$2,233 | −6.0% |
| R² | 0.170 | 0.205 | 0.451 (log scale) |

**The race and payer coefficients barely move** when the 62 extreme-charge deliveries are dropped. Their direction is the same on the log scale. The required raw-scale model is therefore not driven by the outliers, though they lower its R².

## 5. Prescriptive allocation summary (`prescriptive_region_allocation.csv`, `prescriptive_facility_allocation.csv`)

This is a simple rule-based allocation for illustration, not an optimization.

### Assumptions (project definitions, change as needed)

1. **Predicted Major/Extreme volume:** for each facility, the sum of Model 2a fitted probabilities, clipped to [0, 1].
   - Because Model 2a contains region dummies, region totals of predicted volume equal observed counts.
   - Region-level weights are therefore effectively observed complication volume.
2. **Priority facility:** at least 50% of deliveries are Medicaid, **and** at least 50% of deliveries with known race/ethnicity are to women of color (Hispanic, NH Black or NH Other/Multi). 44 of 125 facilities qualify.
3. **Excluded:** the 348 redacted deliveries, since they have no facility to fund.
4. **Facility 001630** (Long Island Jewish Medical Center), which appears in two regions, is assigned to its majority region, New York City.
5. **Allocation rule:** $10M is allocated in proportion to predicted volume.
   - That gives priority facilities only 34.4%, below the 60% target.
   - So $6.0M is allocated across priority facilities and $4.0M across the others, each in proportion to predicted volume.

| Region | Facilities (priority) | Predicted Major/Extreme | Proportional only | **With ≥ 60% priority rule** | To priority facilities | $ per predicted case |
|---|---|---|---|---|---|---|
| New York City | 41 (28) | 13,575 | $5,776,932 | **$6,442,609** | $4,489,090 | $475 |
| Long Island | 13 (6) | 4,035 | $1,717,004 | **$1,603,230** | $855,368 | $397 |
| Hudson Valley | 19 (8) | 1,694 | $720,882 | **$723,216** | $436,115 | $427 |
| Finger Lakes | 10 (1) | 1,290 | $548,960 | **$427,915** | $143,369 | $332 |
| Central NY | 14 (1) | 877 | $373,207 | **$276,983** | $76,059 | $316 |
| Western NY | 14 (0) | 1,011 | $430,231 | **$262,246** | $0 | $259 |
| Capital/Adirondack | 11 (0) | 860 | $365,973 | **$223,078** | $0 | $259 |
| Southern Tier | 3 (0) | 157 | $66,811 | **$40,725** | $0 | $259 |
| **Total** | 125 (44) | 23,499 | $10,000,000 | **$10,000,000** | **$6,000,000 (60.0%)** | $426 |

Limitations:
- **Where the money goes:** the 60% rule moves funds toward New York City, where 28 of the 44 priority facilities are. Upstate regions with no priority facility get $259 per predicted case, against $475 in NYC.
- **What a full optimization needs:** complications *avoided* per dollar (intervention effectiveness), which is not in SPARCS. That is the input still required for the Part 9 prescriptive model.
