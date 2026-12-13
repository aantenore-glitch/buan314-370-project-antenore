# Project Proposal

**Course:** BUAN 314/370  **Author:** Antenore  **Milestones:** 1–2
**Data:** NY SPARCS Hospital Inpatient Discharges (De-Identified), 2022 (Health Data NY dataset `5dtw-tffi`; see `data_provenance.md`)

**Analysis scope:** inpatient delivery discharges in New York State in calendar year 2022 — APR DRG delivery codes **539** (Cesarean section with sterilization), **540** (Cesarean section without sterilization), **541** (Vaginal delivery with sterilization and/or D&C), **542** (Vaginal delivery with O.R. procedure except sterilization and/or D&C) and **560** (Vaginal delivery); **N = 197,979 deliveries** out of 221,014 discharges in APR MDC 14 (Pregnancy, Childbirth and the Puerperium). The 23,035 non-delivery MDC 14 stays (antepartum, postpartum, abortion and other) are outside the scope. APR DRG 539 was added to the scope on 2026-12-13 (previously 540, 541, 542, 560; N = 190,312).

## Business problem statements

### 1. Descriptive
A State Medicaid Health Equity Director needs to evaluate how total inpatient delivery charges (in U.S. dollars) and hospital length of stay (in days) differed across patient race/ethnicity, expected primary insurance payer, and APR severity of illness levels across the 197,979 inpatient delivery discharges (APR DRG 539, 540, 541, 542, 560) in New York State SPARCS data for 2022, in order to identify which patient groups and hospital service areas bear the highest financial and clinical burden during childbirth.

### 2. Predictive
At the time of a patient's inpatient admission for delivery in New York State in 2022 (APR DRG 539, 540, 541, 542, 560; N = 197,979), the Health Equity Director wants two estimates based only on information available at admission — patient age group, race/ethnicity, expected primary payer, type of admission, emergency department indicator, and facility and hospital service area: (1) a linear regression estimate of total hospital delivery charges (in U.S. dollars), and (2) a linear probability estimate of whether the delivery has a Major or Extreme APR severity of illness (1 = yes, 0 = Minor/Moderate).

### 3. Prescriptive
Given those predicted major/extreme severity risks and expected delivery charges for New York State's 2022 delivery discharges (APR DRG 539, 540, 541, 542, 560; N = 197,979), how should the State Medicaid Director allocate a fixed $10 million maternal health quality-improvement grant across the state's hospital service areas to minimize expected statewide major/extreme severity deliveries, while ensuring at least 60% of funds go to facilities serving predominantly Medicaid-insured and women-of-color delivery populations?

## Modelling rules (course, Part 8)

- Regression: ordinary least squares on **raw** `total_charges` (no log transform unless requested).
- Classification: **linear probability model** on `major_extreme_severity` (0/1).
- Both models use **all processed rows**: no class weights, no train/test split.

## Viability Scorecard (course template)

Rate each of the course's 11 criteria **Pass**, **Concern** or **Fail** with evidence from the data. The completed scorecard is below and in `data_audit.md`.

| # | Criterion | Rating | Evidence |
|---|---|---|---|
| 1 | Access | | |
| 2 | License | | |
| 3 | Relevance | | |
| 4 | Granularity | | |
| 5 | Size | | |
| 6 | Variable mix | | |
| 7 | Correlation | | |
| 8 | Documentation | | |
| 9 | Provenance | | |
| 10 | Privacy and ethics | | |
| 11 | Room to grow | | |

## Viability Scorecard (completed)

Evidence is for the delivery scope (N = 197,979) unless noted. Association figures come from `scripts/02b_admission_associations.R` (read-only), saved in `output/tables/delivery_admission_associations.csv` and `delivery_group_means.csv`.

| # | Criterion | Rating | Evidence |
|---|---|---|---|
| 1 | Access | **Pass** | Public Socrata API on Health Data NY with no login or key; one scripted request (`01_download_data.R`) fetched all 221,014 MDC 14 rows in about 3 minutes. |
| 2 | License | **Concern** | Dataset metadata gives the license as "See Terms of Use" (Health Data NY terms), not a named open license; attribution is to the New York State Department of Health. Fine for coursework, but the terms text still needs to be read and quoted in `data_provenance.md`. |
| 3 | Relevance | **Pass** | Every variable the three problem statements need is present for 2022 NY deliveries: `total_charges`, `length_of_stay`, APR severity, race, ethnicity, primary payer, admission type, facility and hospital service area. |
| 4 | Granularity | **Pass** | One row per discharge (metadata "Granularity: Discharge"), so it can be summarised by patient group, facility (125 facilities with deliveries) or region (8 service areas). Limits: age comes in 4 bands only, zip is 3 digits, and 348 deliveries have facility and region redacted. |
| 5 | Size | **Concern** | 197,979 delivery rows is plenty, and the file loads in R in seconds. The raw CSV is 91.8 MB, over the 50 MB GitHub limit, so it is gitignored and rebuilt by script (SHA-256 recorded). |
| 6 | Variable mix | **Concern** | Two continuous outcomes (charges, LOS), one binary target and nine categorical admission-time predictors. No facility characteristics (bed size, teaching status, NICU level) beyond ID, county and region, so "facility characteristics" in the predictive statement means facility ID and region unless an external file is joined. |
| 7 | Correlation | **Concern** | Admission-time predictors are only weakly to moderately associated with the targets (table below). Facility explains 30.8% of charge variance (η²) and region 15.6%; patient-level fields explain 0.6–2.8% each. Cramér's V with Major/Extreme severity is 0.19 for facility and ≤ 0.10 for everything else. The strong correlates (`total_costs` r = 0.84, LOS r = 0.67 with charges) are only known after admission, so they can't be predictors. Expect a modest R², driven mostly by facility. |
| 8 | Documentation | **Pass** | All 33 columns have field descriptions in the dataset metadata. NYSDOH also publishes an official *SPARCS De-Identified Data Dictionary 2022* and *Overview 2022* (PDFs attached to the dataset), to be saved to the repo so no field is left UNVERIFIED. |
| 9 | Provenance | **Pass** | Exact API URL, download timestamps, size (96,223,390 bytes), SHA-256 and row/column counts are recorded in `data_provenance.md` and `data/raw/ny_sparcs_2022_maternal_metadata.json`. The raw file is read-only. |
| 10 | Privacy and ethics | **Concern** | NYSDOH states the file has no HIPAA PHI. Abortion and small-cell records have facility, region and zip redacted (348 deliveries). Still sensitive: race/ethnicity of patients, 1,183 deliveries to patients aged 0–17, and an allocation decision based on race could entrench bias if "Other Race" (34% of deliveries) and Unknown ethnicity (10.8%) are handled carelessly. Report results at group level only, and never single out facility–patient cells smaller than 10. |
| 11 | Room to grow | **Pass** | The same SPARCS de-identified file exists for earlier years (trend analysis), and facility IDs allow joins to NYSDOH facility, quality and maternity-level data to add facility characteristics and intervention-cost assumptions. |

**Overall: viable — 6 Pass, 5 Concern, 0 Fail.**

### Admission-time predictors vs. both targets (deliveries, N = 197,979)

η² = share of variance in raw `total_charges` explained by the group means. Charge and severity ranges exclude groups with fewer than 100 deliveries.

| Predictor | Levels | η² (charges) | Group-mean charges, min–max | Gap | Cramér's V (Major/Extreme) | Major/Extreme rate, min–max |
|---|---|---|---|---|---|---|
| Race/ethnicity (6 groups, Multi-ethnic separate) | 6 | 0.020 | $28,461 – $40,278 | $11,817 | 0.090 | 8.9% – 17.2% |
| Race | 4 | 0.022 | $28,771 – $37,224 | $8,454 | 0.089 | 9.3% – 17.1% |
| Ethnicity | 4 | 0.006 | $31,501 – $40,278 | $8,777 | 0.044 | 11.0% – 14.6% |
| Primary payer | 9 | 0.014 | $18,082 – $36,664 | $18,582 | 0.033 | 6.3% – 16.8% |
| Type of admission | 6 | 0.026 | $27,426 – $41,210 | $13,783 | 0.056 | 10.2% – 14.7% |
| Age group | 4 | 0.011 | $27,809 – $72,614 | $44,805 | 0.031 | 11.0% – 36.8% |
| Hospital service area | 9 (incl. redacted) | 0.156 | $12,146 – $40,381 | $28,235 | 0.096 | 6.4% – 14.2% (named regions); redacted rows 26.2% |
| ED indicator | 2 | 0.028 | $30,187 – $40,992 | $10,805 | 0.036 | 11.3% – 14.0% |
| Facility | 126 (incl. redacted) | 0.308 | $6,032 – $111,921 | $105,889 | 0.193 | 2.5% – 28.1% |

Key group differences:
- **Race/ethnicity:** Non-Hispanic Black deliveries average $37,425 with a 17.2% Major/Extreme rate, against $28,461 and 8.9% for Non-Hispanic White.
- **Payer:** Medicaid deliveries average $32,666 (12.5% Major/Extreme) and private insurance $36,664 (12.0%).
- **Age:** 50–69 (n = 136) averages $72,614 with 36.8% Major/Extreme.
- **Region:** New York City averages $40,381 with 14.2% Major/Extreme, the highest of the named regions; Long Island is next ($38,697, 13.9%). Southern Tier is lowest ($12,146, 6.4%). The 348 redacted-region deliveries have a 26.2% Major/Extreme rate.
