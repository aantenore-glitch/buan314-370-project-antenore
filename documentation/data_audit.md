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

**None of these is usable as an at-admission predictor.** `total_costs`, `length_of_stay` and the severity code are only known at or after discharge (the severity code *is* the target), and the certificate number is an ID. The at-admission predictors in the problem statement (race/ethnicity, payer, admission type, age, facility) are categorical and need a different association measure (e.g. group means, Cramér's V, or model-based importance) in Milestone 3.

## Other checks

- **Exact duplicate rows:** 11. In a de-identified file these may be different patients with identical coded values, so they are kept, not dropped.
- **Scope:** MDC 14 includes non-delivery stays. Delivery DRGs (540, 541, 542, 560: cesarean and vaginal delivery) = **190,312 rows**; the other 30,702 are antepartum, postpartum, abortion, invalid-diagnosis and a few transplant/ECMO/tracheostomy cases.
- **Redacted geography:** 3,349 rows lack hospital service area, county and facility IDs — mostly abortion and antepartum O.R. stays (NYSDOH redacts these). Only 341 are deliveries.
- **Race/ethnicity:** `race` has only four values and "Other Race" is 34.6% of rows, of which 32,843 are Spanish/Hispanic. A combined race/ethnicity variable (e.g. Hispanic any race, non-Hispanic Black, non-Hispanic White, other/multi, unknown) is needed. Ethnicity is "Unknown" for 10.9%.
- **Gender:** 39 "M" and 9 "U" on obstetric discharges — likely coding issues; flag, don't drop silently.
- **Payer:** Medicaid is the primary payer for 49.9% of rows.
- **Total charges:** median $27,885, mean $32,690, max $6,355,293 — strongly right-skewed; model `log(total_charges)`.
- **Length of stay:** median 2 days, mean 2.69, max 120 (top-coded).
- **Region shares (MDC 14, rough):** Medicaid share ranges from 15.0% (Southern Tier) to 57.3% (NYC); share not "non-Hispanic White" ranges from 24.2% (Southern Tier) to 71.7% (NYC). These rough shares count Unknown ethnicity as not non-Hispanic White; refine in wrangling.

## Viability Scorecard (completed)

> Criteria drafted for this project (see the note in `proposal.md`); swap in the course's official 11 points if they differ.

| # | Criterion | Rating | Evidence |
|---|---|---|---|
| 1 | Access and provenance | **Pass** | Public NYSDOH Health Data NY dataset `5dtw-tffi`; exact API URL, timestamp, size and SHA-256 recorded; scripted download (`01_download_data.R`). |
| 2 | Size and storage | **Concern** | 91.8 MB CSV loads in R in seconds, but exceeds GitHub's 50 MB guidance → gitignored and reproduced by script; checksum may change if NYSDOH revises the source. |
| 3 | Sample size | **Pass** | 221,014 rows; 190,312 deliveries; smallest main race group (Multi-racial) 3,373 rows; 165 facilities across 8 regions. |
| 4 | Regression target | **Pass** | `total_charges` 0% missing, 214,712 distinct values; stored as text with commas (easy parse); heavy right skew (max $6.36M) → log transform. |
| 5 | Classification target | **Concern** | Major/Extreme derivable from `apr_severity_of_illness`; 11.9% positive among deliveries (22,569 cases) — enough events, but imbalanced: use stratified splits, class weights, and PR-AUC/recall, not accuracy. 476 missing (invalid-DRG rows, outside delivery scope). |
| 6 | Predictor coverage | **Concern** | Present: race, ethnicity, primary, secondary and tertiary payer, admission type, age group (4 bands only), facility ID/name, county, region, ED indicator. Missing: facility characteristics (bed size, teaching status, NICU level) — need an external facility file joined on `permanent_facility_id`; race must be combined with ethnicity ("Other Race" = 34.6%). |
| 7 | Missingness | **Pass** | Core fields ≤ 4.4% missing (procedure 4.4%, zip 2.6%, region 1.5%, severity 0.2%); secondary/tertiary payer 70%/90% missing is structural (no second payer); `birth_weight` 100% empty → drop. |
| 8 | Scope fit | **Concern** | MDC 14 ≠ deliveries: 30,702 non-delivery stays must be filtered out (keep APR DRG 540/541/542/560 → 190,312 rows). After filtering, only 341 rows lack region. |
| 9 | Leakage and timing | **Concern** | Strongest correlates (`total_costs`, `length_of_stay`, severity code, risk of mortality, DRG/procedure incl. C-section, disposition) are only known after admission → must be excluded from the at-admission models; expect modest accuracy from admission-time fields. |
| 10 | Data quality | **Pass** | 11 exact duplicates (plausibly distinct patients); LOS top-coded "120 +" (5 rows); 48 non-female gender codes; charges stored as text — all small and documented, fixable in wrangling. |
| 11 | Prescriptive feasibility | **Concern** | Regions (8), facility Medicaid share and women-of-color share are all computable to define the 60% constraint and region-level risk. Not in the data: intervention cost and effectiveness (complications avoided per $) → must come from literature or stated assumptions, with sensitivity analysis. |

**Overall: viable — 5 Pass, 6 Concern, 0 Fail.** All concerns have a planned mitigation; none blocks Milestone 3.
