# Data Audit

Read-only inspection of `data/raw/ny_sparcs_2022_maternal.csv`, produced by `scripts/02_inspect_raw.R` (all columns read as text; numeric parsing done in memory only). Full outputs: `output/tables/raw_column_profile.csv`, `raw_correlation_matrix.csv`, `raw_top5_correlations.csv`.

## Dimensions

**221,014 rows × 33 columns.** 165 facilities, 8 named hospital service areas (plus a blank for redacted rows), one discharge year (2022), one MDC (14).

## Column profile

Missing = empty cell. Distinct = non-missing distinct values.

| Column | Type (as stored) | Missing share | Distinct values | Most common values |
|---|---|---|---|---|
| `hospital_service_area` | character | 1.52% | 8 | New York City / Long Island / Hudson Valley / Western NY |
| `hospital_county` | character | 1.52% | 48 | Manhattan / Kings / Queens / Nassau |
| `operating_certificate_number` | integer | 1.52% | 131 | 7002054 / 7002053 / 7003004 / 7002024 |
| `permanent_facility_id` | integer | 1.52% | 165 | 001630 / 001458 / 001456 / 000541 |
| `facility_name` | character | 0.00% | 165 | Long Island Jewish Medical Center / New York-Presbyterian Hospital ... |
| `age_group` | character | 0.00% | 4 | 30 to 49 / 18 to 29 / 0 to 17 / 50 to 69 |
| `zip_code_3_digits` | character | 2.61% | 50 | 112 / 104 / 117 / 100 |
| `gender` | character | 0.00% | 3 | F / M / U |
| `race` | character | 0.00% | 4 | White / Other Race / Black/African American / Multi-racial |
| `ethnicity` | character | 0.00% | 4 | Not Span/Hispanic / Spanish/Hispanic / Unknown / Multi-ethnic |
| `length_of_stay` | mostly numeric (0.002% non-numeric) | 0.00% | 81 | 2 / 3 / 1 / 4 |
| `type_of_admission` | character | 0.00% | 6 | Elective / Emergency / Urgent / Not Available |
| `patient_disposition` | character | 0.00% | 19 | Home or Self Care / Home w/ Home Health Services / Left Against Med... |
| `discharge_year` | integer | 0.00% | 1 | 2022 |
| `ccsr_diagnosis_code` | character | 0.00% | 26 | PRG023 / PRG016 / PRG020 / PRG022 |
| `ccsr_diagnosis_description` | character | 0.00% | 26 | Complications specified during childbirth / Previous C-section / Hy... |
| `ccsr_procedure_code` | character | 4.39% | 203 | PGN002 / PGN003 / PGN004 / PGN001 |
| `ccsr_procedure_description` | character | 4.39% | 203 | SPONTANEOUS VAGINAL DELIVERY / CESAREAN SECTION / ASSISTED VAGINAL ... |
| `apr_drg_code` | integer | 0.00% | 16 | 560 / 540 / 566 / 539 |
| `apr_drg_description` | character | 0.00% | 16 | VAGINAL DELIVERY / CESAREAN SECTION WITHOUT STERILIZATION / ANTEPAR... |
| `apr_mdc_code` | integer | 0.00% | 1 | 14 |
| `apr_mdc_description` | character | 0.00% | 1 | PREGNANCY, CHILDBIRTH AND THE PUERPERIUM |
| `apr_severity_of_illness_code` | integer | 0.00% | 5 | 1 / 2 / 3 / 4 |
| `apr_severity_of_illness` | character | 0.22% | 4 | Minor / Moderate / Major / Extreme |
| `apr_risk_of_mortality` | character | 0.22% | 4 | Minor / Moderate / Major / Extreme |
| `apr_medical_surgical` | character | 0.00% | 3 | Medical / Surgical / Not Applicable |
| `payment_typology_1` | character | 0.00% | 9 | Medicaid / Private Health Insurance / Blue Cross/Blue Shield / Mana... |
| `payment_typology_2` | character | 70.35% | 9 | Medicaid / Self-Pay / Private Health Insurance / Blue Cross/Blue Sh... |
| `payment_typology_3` | character | 90.23% | 9 | Self-Pay / Medicaid / Private Health Insurance / Blue Cross/Blue Sh... |
| `birth_weight` | empty | 100.00% | 0 |  |
| `emergency_department_indicator` | character | 0.00% | 2 | N / Y |
| `total_charges` | numeric | 0.00% | 214,712 | 5,062.50 / 13,767.00 / 8,577.00 / 10,565.00 |
| `total_costs` | numeric | 0.00% | 206,814 | 3,004.79 / 3,688.95 / 2,008.55 / 1,445.18 |

**Formatting found:** `total_charges` and `total_costs` are stored with thousands separators ("23,876.78"); `length_of_stay` is top-coded as "120 +" in 5 rows; `zip_code_3_digits` mixes digits with codes such as "OOS"; IDs keep leading zeros, so they must stay text. `birth_weight` is entirely empty (it is filled only for newborn records) and `discharge_year`, `apr_mdc_code`, `apr_mdc_description` are constant.

## Binary target

`major_extreme_severity` = 1 if `apr_severity_of_illness` is Major or Extreme, 0 if Minor or Moderate.

| Severity | Rows |
|---|---|
| Minor | 99,988 |
| Moderate | 91,760 |
| Major | 27,356 |
| Extreme | 1,434 |
| Missing (DRG "principal diagnosis invalid", severity code 0) | 476 |

Positive share: 13.05% across MDC 14; **11.86% (22,569 of 190,312) among delivery DRGs**.

## Correlation matrix

Pearson, pairwise complete, on every column stored as numbers plus the binary target (constant columns dropped). `operating_certificate_number`, `permanent_facility_id` and `apr_drg_code` are identifiers/codes, so their correlations have no numeric meaning and are shown only for completeness.

| | op_cert_no | facility_id | length_of_stay | apr_drg_code | severity_code | total_charges | total_costs | major_extreme |
|---|---|---|---|---|---|---|---|---|
| operating_certificate_number | 1.000 | 0.674 | 0.026 | 0.005 | 0.096 | 0.243 | 0.198 | 0.068 |
| permanent_facility_id | 0.674 | 1.000 | 0.026 | 0.002 | 0.065 | 0.190 | 0.147 | 0.044 |
| length_of_stay | 0.026 | 0.026 | 1.000 | -0.142 | 0.240 | 0.666 | 0.690 | 0.233 |
| apr_drg_code | 0.005 | 0.002 | -0.142 | 1.000 | -0.112 | -0.213 | -0.214 | -0.065 |
| apr_severity_of_illness_code | 0.096 | 0.065 | 0.240 | -0.112 | 1.000 | 0.242 | 0.227 | 0.746 |
| total_charges | 0.243 | 0.190 | 0.666 | -0.213 | 0.242 | 1.000 | 0.842 | 0.230 |
| total_costs | 0.198 | 0.147 | 0.690 | -0.214 | 0.227 | 0.842 | 1.000 | 0.214 |
| major_extreme_severity | 0.068 | 0.044 | 0.233 | -0.065 | 0.746 | 0.230 | 0.214 | 1.000 |

### Top 5 correlations (by absolute value)

| With `total_charges` | r | With `major_extreme_severity` | r |
|---|---|---|---|
| total_costs | 0.842 | apr_severity_of_illness_code | 0.746 |
| length_of_stay | 0.666 | length_of_stay | 0.233 |
| operating_certificate_number | 0.243 | total_charges | 0.230 |
| apr_severity_of_illness_code | 0.242 | total_costs | 0.214 |
| major_extreme_severity | 0.230 | operating_certificate_number | 0.068 |

**None of these is usable as an at-admission predictor.** `total_costs`, `length_of_stay` and the severity code are only known at or after discharge (the severity code *is* the target), and the certificate number is an ID. The at-admission predictors in the problem statement (race/ethnicity, payer, admission type, age, facility) are categorical and need a different association measure; see the group means, η² and Cramér's V in the scorecard section below.

## Other checks

- **Exact duplicate rows:** 11. In a de-identified file these may be different patients with identical coded values, so they are kept, not dropped.
- **Scope:** MDC 14 includes non-delivery stays. Delivery DRGs in the project scope (540 cesarean; 541, 542, 560 vaginal) = **190,312 rows**. The other 30,702 include **7,667 cesarean deliveries with sterilization (APR DRG 539)**, which are outside the approved code list (open question, see `wrangling_log.md`), plus antepartum, postpartum, abortion, invalid-diagnosis and a few transplant/ECMO/tracheostomy cases.
- **Redacted geography:** 3,349 rows lack hospital service area, county and facility IDs — mostly abortion and antepartum O.R. stays (NYSDOH redacts these). Only 341 are deliveries.
- **Race/ethnicity:** `race` has only four values and "Other Race" is 34.6% of rows, of which 32,843 are Spanish/Hispanic. A combined race/ethnicity variable (e.g. Hispanic any race, non-Hispanic Black, non-Hispanic White, other/multi, unknown) is needed. Ethnicity is "Unknown" for 10.9%.
- **Gender:** 39 "M" and 9 "U" on obstetric discharges — likely coding issues; flag, don't drop silently.
- **Payer:** Medicaid is the primary payer for 49.9% of rows.
- **Total charges:** median $27,885, mean $32,690, max $6,355,293 — strongly right-skewed. Per the course rules the Part 8 regression uses raw `total_charges` (no log transform).
- **Length of stay:** median 2 days, mean 2.69, max 120 (top-coded).
- **Region shares (MDC 14, rough):** Medicaid share ranges from 15.0% (Southern Tier) to 57.3% (NYC); share not "non-Hispanic White" ranges from 24.2% (Southern Tier) to 71.7% (NYC). These rough shares count Unknown ethnicity as not non-Hispanic White; refine in wrangling.

## Viability Scorecard (completed — course criteria)

Evidence is for the delivery scope (N = 190,312) unless noted. Association figures come from `scripts/02b_admission_associations.R` (read-only), saved in `output/tables/delivery_admission_associations.csv` and `delivery_group_means.csv`.

| # | Criterion | Rating | Evidence |
|---|---|---|---|
| 1 | Access | **Pass** | Public Socrata API on Health Data NY with no login or key; one scripted request (`01_download_data.R`) fetched all 221,014 MDC 14 rows in about 3 minutes. |
| 2 | License | **Concern** | Dataset metadata gives the license as "See Terms of Use" (Health Data NY terms), not a named open license; attribution is to the New York State Department of Health. Fine for coursework, but the terms text still needs to be read and quoted in `data_provenance.md`. |
| 3 | Relevance | **Pass** | Every variable the three problem statements need is present for 2022 NY deliveries: `total_charges`, `length_of_stay`, APR severity, race, ethnicity, primary payer, admission type, facility and hospital service area. |
| 4 | Granularity | **Pass** | One row per discharge (metadata "Granularity: Discharge"), so it can be summarised by patient group, facility (125 facilities with deliveries) or region (8 service areas). Limits: age comes in 4 bands only, zip is 3 digits, and 341 deliveries have facility and region redacted. |
| 5 | Size | **Concern** | 190,312 delivery rows is plenty, and the file loads in R in seconds. The raw CSV is 91.8 MB, over the 50 MB GitHub limit, so it is gitignored and rebuilt by script (SHA-256 recorded). |
| 6 | Variable mix | **Concern** | Two continuous outcomes (charges, LOS), one binary target and nine categorical admission-time predictors. No facility characteristics (bed size, teaching status, NICU level) beyond ID, county and region, so "facility characteristics" in the predictive statement means facility ID and region unless an external file is joined. |
| 7 | Correlation | **Concern** | Admission-time predictors are only weakly to moderately associated with the targets (table below). Facility explains 31.7% of charge variance (η²) and region 16.3%; patient-level fields explain 0.5–3.0% each. Cramér's V with Major/Extreme severity is 0.19 for facility and ≤ 0.10 for everything else. The strong correlates (`total_costs` r = 0.84, LOS r = 0.67 with charges) are only known after admission, so they can't be predictors. Expect a modest R², driven mostly by facility. |
| 8 | Documentation | **Pass** | All 33 columns have field descriptions in the dataset metadata. NYSDOH also publishes an official *SPARCS De-Identified Data Dictionary 2022* and *Overview 2022* (PDFs attached to the dataset), to be saved to the repo so no field is left UNVERIFIED. |
| 9 | Provenance | **Pass** | Exact API URL, download timestamps, size (96,223,390 bytes), SHA-256 and row/column counts are recorded in `data_provenance.md` and `data/raw/ny_sparcs_2022_maternal_metadata.json`. The raw file is read-only. |
| 10 | Privacy and ethics | **Concern** | NYSDOH states the file has no HIPAA PHI. Abortion and small-cell records have facility, region and zip redacted (341 deliveries). Still sensitive: race/ethnicity of patients, 1,181 deliveries to patients aged 0–17, and an allocation decision based on race could entrench bias if "Other Race" (34% of deliveries) and Unknown ethnicity (10.9%) are handled carelessly. Report results at group level only, and never single out facility–patient cells smaller than 10. |
| 11 | Room to grow | **Pass** | The same SPARCS de-identified file exists for earlier years (trend analysis), and facility IDs allow joins to NYSDOH facility, quality and maternity-level data to add facility characteristics and intervention-cost assumptions. |

**Overall: viable — 6 Pass, 5 Concern, 0 Fail.**

### Admission-time predictors vs. both targets (deliveries, N = 190,312)

η² = share of variance in raw `total_charges` explained by the group means. Charge and severity ranges exclude groups with fewer than 100 deliveries.

| Predictor | Levels | η² (charges) | Group-mean charges, min–max | Gap | Cramér's V (Major/Extreme) | Major/Extreme rate, min–max |
|---|---|---|---|---|---|---|
| Race/ethnicity (combined, provisional) | 6 | 0.020 | $28,309 – $37,948 | $9,639 | 0.090 | 8.9% – 17.1% |
| Race | 4 | 0.022 | $28,588 – $36,773 | $8,186 | 0.089 | 9.2% – 17.0% |
| Ethnicity | 4 | 0.005 | $31,275 – $37,948 | $6,673 | 0.043 | 11.0% – 14.5% |
| Primary payer | 9 | 0.015 | $17,781 – $36,341 | $18,560 | 0.032 | 6.2% – 16.9% |
| Type of admission | 6 | 0.027 | $27,174 – $41,392 | $14,218 | 0.055 | 10.1% – 14.5% |
| Age group | 4 | 0.010 | $27,800 – $72,047 | $44,247 | 0.030 | 11.0% – 36.1% |
| Hospital service area | 9 (incl. redacted) | 0.163 | $11,548 – $39,899 | $28,351 | 0.096 | 6.3% – 14.1% (named regions); redacted rows 26.7% |
| ED indicator | 2 | 0.030 | $29,833 – $40,472 | $10,639 | 0.034 | 11.2% – 13.8% |
| Facility | 126 (incl. redacted) | 0.317 | $5,716 – $109,741 | $104,025 | 0.192 | 2.4% – 28.3% |

Key group differences:
- **Race/ethnicity:** Non-Hispanic Black deliveries average $36,940 with a 17.1% Major/Extreme rate, against $28,309 and 8.9% for Non-Hispanic White.
- **Payer:** Medicaid deliveries average $32,239 (12.4% Major/Extreme) and private insurance $36,341 (12.0%).
- **Age:** 50–69 (n = 133) averages $72,047 with 36.1% Major/Extreme.
- **Region:** New York City averages $39,899 with 14.1% Major/Extreme, the highest of the named regions; Long Island is next ($38,078, 13.9%). Southern Tier is lowest ($11,548, 6.3%). The 341 redacted-region deliveries have a 26.7% Major/Extreme rate.
