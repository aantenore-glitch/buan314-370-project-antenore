# Wrangling Log

| Date | Script | Step | Rows before → after | Rationale |
|---|---|---|---|---|
| 2026-12-13 | `03_wrangle_data.R` | First run, scope APR DRG 540, 541, 542, 560 | 221,014 → 190,312 rows; 33 → 20 cols | **Superseded** the same day by the 539 scope change below (output SHA-256 `9f7deca…1d94`, 45.2 MB) |
| 2026-12-13 | `03_wrangle_data.R` | Read raw file (all columns as text) | 221,014 rows × 33 cols | Raw SHA-256 checked against `data_provenance.md` |
| 2026-12-13 | `03_wrangle_data.R` | 1a (revised): keep APR DRG 539, 540, 541, 542, 560 | 221,014 → 197,979 rows | Delivery scope; 23,035 non-delivery stays removed |
| 2026-12-13 | `03_wrangle_data.R` | 2a, 3a, 6a: keep 7 duplicates, 44 non-female rows, 62 charges > $500k | 197,979 → 197,979 | Approved: keep all rows |
| 2026-12-13 | `03_wrangle_data.R` | 4a, 5a: LOS "120 +" → 120 (2 rows); charges and costs parsed to numbers | 197,979 → 197,979 | No NA introduced |
| 2026-12-13 | `03_wrangle_data.R` | 9a, 10a, 11a, 12a: race_ethnicity, binary target, "Redacted" (348 rows), payer and admission grouping | 197,979 → 197,979 | Counts match the expected values in the script |
| 2026-12-13 | `03_wrangle_data.R` | 7a, 8a, 13a, 14a, 15a: drop 17 columns, create 4 (race_ethnicity, payer, delivery_method, major_extreme_severity), rename and type | 33 → 20 cols | Output: 197,979 × 20, 49,393,136 bytes (47.1 MB), SHA-256 `cd5d14c0d79d16ee167d3b56da3615bee8e27b9e2a137fddb224c6657d689a4b`; under 50 MB, so tracked in git |

## Cleaning plan — APPROVED (all items option a, 2026-12-13)

**Status:** proposed and approved 2026-12-13; the author chose option (a) for all 15 items (1a–15a). Applied by `scripts/03_wrangle_data.R`; results are in the run log below.

**Input:** `data/raw/ny_sparcs_2022_maternal.csv` (read-only, 221,014 × 33).
**Output:** `data/processed/ny_sparcs_2022_deliveries_clean.csv`.

**Counts:** item 1 counts are on the full raw file. Counts in items 2–15 were computed when the plan was approved, on the original 190,312-row scope (without DRG 539). The actual counts on the final 197,979-row scope are in the run log and check table below. All counts come from `scripts/02b_admission_associations.R` and `02_inspect_raw.R`.

**Course constraint:** Part 8 fits OLS on raw `total_charges` and a linear probability model on `major_extreme_severity` with all processed rows, no class weights and no split. The recommendations therefore keep rows wherever possible.

| # | Problem | Evidence | Options (at least two) | Recommended option and why | Rows / values affected | My decision |
|---|---|---|---|---|---|---|
| 1 | Non-delivery stays in the file | MDC 14 includes antepartum, postpartum, abortion, invalid-diagnosis, ECMO, tracheostomy and transplant stays. The delivery DRGs are 539 and 540 (cesarean) and 541, 542 and 560 (vaginal) | (a) Keep rows where `apr_drg_code` ∈ {539, 540, 541, 542, 560}; (b) keep rows whose CCSR procedure is a delivery procedure (PGN001–PGN004); (c) keep all MDC 14 rows with a `delivery` flag | **(a)** APR DRG is NYSDOH's own grouping, matches the scope in `proposal.md`, and has no missing values (CCSR procedure is 4.4% missing). *Revised 2026-12-13: DRG 539 (Cesarean section with sterilization, 7,667 rows) added at the author's request; the original list (540, 541, 542, 560) gave 190,312 rows* | 23,035 rows dropped; 221,014 → **197,979** | **Approved: (a)**, 2026-12-13; **scope revised to add DRG 539**, 2026-12-13 |
| 2 | Exact duplicate rows | 11 identical rows in the raw file, 7 among deliveries; the file has no patient or record ID | (a) Keep all; (b) drop the repeats; (c) keep and add a `dup_flag` column | **(a) Keep.** De-identified rows are coarse (age band, zip3, no dates), so two different patients can share every value; dropping would remove real deliveries | 7 rows kept; noted in this log | **Approved: (a)**, 2026-12-13 |
| 3 | Non-female gender on delivery records | `gender` = M for 35 and U for 9 delivery rows; otherwise constant F | (a) Keep rows, drop the `gender` column; (b) drop the 44 rows; (c) recode them to F | **(a)** The DRG says a delivery happened, so the rows are real deliveries with a gender coding issue. Gender is ~constant and isn't an analysis variable, so dropping the column loses nothing | 44 rows kept; `gender` column dropped | **Approved: (a)**, 2026-12-13 |
| 4 | Top-coded length of stay | `length_of_stay` stored as text; "120 +" means 120 or more days | (a) Set "120 +" to 120 and convert to integer; (b) set it to NA; (c) drop the row | **(a)** Keeps the row with a conservative lower bound; LOS is descriptive only (not a model predictor) | 1 delivery row (5 in raw file) | **Approved: (a)**, 2026-12-13 |
| 5 | Charges and costs stored as text | `total_charges` and `total_costs` contain thousands separators ("23,876.78") | (a) Remove commas and convert with `as.numeric`, then check no new NAs; (b) `readr::parse_number()` | **(a)** Base R, no added dependency; the script stops if any value fails to parse | 190,312 values in each of 2 columns (190,304 with commas) | **Approved: (a)**, 2026-12-13 |
| 6 | Extreme charges | Delivery charges: median $28,497, mean $32,450, max $1,468,494; 51 deliveries over $500,000 | (a) Keep as is; (b) cap at the 99.9th percentile; (c) drop charges over $500,000 | **(a) Keep.** The course rule is OLS on raw charges with all rows; these are real high-cost deliveries. Their influence will be reported in Part 8 diagnostics | 51 rows over $500k kept | **Approved: (a)**, 2026-12-13 |
| 7 | Empty column | `birth_weight` is 100% missing (filled only on newborn records) | (a) Drop the column; (b) keep it | **(a)** Contains no information | 1 column | **Approved: (a)**, 2026-12-13 |
| 8 | Constant columns | `discharge_year` = 2022, `apr_mdc_code` = 14, `apr_mdc_description` constant | (a) Drop them, documenting the constants in the codebook; (b) keep them | **(a)** No variation; the scope is documented in `proposal.md` | 3 columns | **Approved: (a)**, 2026-12-13 |
| 9 | Race and ethnicity recorded separately | `race` has 4 values and "Other Race" is 65,409 deliveries (34.4%), 27,038 of them (41.3%) Spanish/Hispanic. `ethnicity` is Unknown for 20,656 deliveries | (a) One `race_ethnicity` variable: Hispanic (any race), Non-Hispanic White, Non-Hispanic Black, Non-Hispanic Other/Multi (including the Multi-ethnic group), Unknown ethnicity; (b) keep `race` and `ethnicity` separate only; (c) as (a) but put Multi-ethnic into Hispanic | **(a), keeping the original two columns too.** It is the standard health-equity grouping, separates Hispanic patients from "Other Race", and keeps Unknown visible rather than guessing | All 190,312 rows get a value. Hispanic 37,380; NH White 82,864; NH Black 20,401; NH Other/Multi 29,011 (28,723 + 288 Multi-ethnic); Unknown 20,656 | **Approved: (a)**, 2026-12-13 |
| 10 | Binary target not yet created | `apr_severity_of_illness`: Minor 88,831, Moderate 78,912, Major 21,668, Extreme 901; no missing among deliveries | (a) `major_extreme_severity` = 1 if Major/Extreme, 0 if Minor/Moderate, from the text label; (b) the same from `apr_severity_of_illness_code` ≥ 3 | **(a) using the label, with a check that it agrees with (b)** — they matched on every row in the audit | 190,312 rows: **22,569 = 1 (11.86%)**, 167,743 = 0 | **Approved: (a)**, 2026-12-13 |
| 11 | Redacted facility and region | 341 deliveries have blank facility ID, facility name, operating certificate, county and service area (NYSDOH redaction) | (a) Keep with the value "Redacted" for facility and region; (b) drop the 341 rows; (c) fill in from zip (not possible — zip is also blank) | **(a)** Keeps every delivery as the model rules require; "Redacted" becomes its own level. Note it has a 26.7% Major/Extreme rate, so dropping it would bias results | 341 rows | **Approved: (a)**, 2026-12-13 |
| 12 | Sparse categories | Admission type: Newborn 14, Trauma 39, Not Available 147. Payer: Dept. of Corrections 8, Miscellaneous/Other 642, Self-Pay 971, Medicare 1,258 | (a) Collapse: admission type → Elective / Emergency / Urgent / Other or not available; payer → Medicaid / Private (BCBS, Private Health Insurance, Managed Care) / Medicare / Other government (Federal/State/Local/VA, Corrections) / Self-pay or other; (b) keep the original levels | **(a), keeping the original payer as `payer_detail`.** With all-row OLS/LPM, levels of 8–39 rows give unstable coefficients. Age groups stay as they are — 0–17 (1,181) and 50–69 (133) are clinically meaningful | Admission type: 200 rows regrouped. Payer: 97,330 rows regrouped (Private 92,288; Other government 2,171; Self-pay/other 1,613; Medicare 1,258; Medicaid 92,982 unchanged) | **Approved: (a)**, 2026-12-13 |
| 13 | 3-digit zip | 2,510 blank and 4,918 "OOS" (out of state) among deliveries; 50 values; not in any problem statement | (a) Drop the column; (b) keep it as text with "OOS" and "Missing" levels | **(a)** Not needed for the three statements, and blanks follow privacy rules | 1 column | **Approved: (a)**, 2026-12-13 |
| 14 | Post-admission variables (leakage) | LOS, total costs, severity, risk of mortality, DRG / delivery method, CCSR procedure and disposition are known only during or after the stay; costs r = 0.84 with charges and the severity code is the target | (a) Keep LOS, costs, severity and delivery method for the descriptive analysis, mark them "not a predictor" in the codebook, and drop the rest; (b) drop all of them | **(a)** The descriptive statement needs LOS and severity, and delivery method is useful context; the codebook flag keeps them out of the Part 8 models | Drop `apr_risk_of_mortality`, `apr_medical_surgical`, `patient_disposition`, `apr_severity_of_illness_code`, CCSR diagnosis and procedure code/description (8 columns) | **Approved: (a)**, 2026-12-13 |
| 15 | Selection, names and types | 33 raw columns with long names; IDs have leading zeros ("001454"); `payment_typology_2/3` are 70%/90% blank; `operating_certificate_number` duplicates facility ID | (a) Keep 20 analysis columns in snake_case with correct types (list below); (b) keep all columns under their raw names | **(a)** A small, clearly named file that matches the codebook | 33 → 20 columns; all rows | **Approved: (a)**, 2026-12-13 |

**Columns proposed in item 15** (raw source in brackets):
- **Facility and geography:** `facility_id` [permanent_facility_id, text], `facility_name`, `region` [hospital_service_area], `county` [hospital_county]
- **Patient:** `age_group`, `race`, `ethnicity`, `race_ethnicity` (new)
- **Payer and admission:** `payer` (grouped, new), `payer_detail` [payment_typology_1], `admission_type` (grouped) [type_of_admission], `ed_indicator` [emergency_department_indicator, 0/1]
- **Stay and severity:** `drg_code` [apr_drg_code, text], `drg_description`, `delivery_method` (new: Cesarean = 539/540, Vaginal = 541/542/560 — corrected at implementation, see note), `severity_level` [apr_severity_of_illness, ordered factor Minor < Moderate < Major < Extreme], `major_extreme_severity` (new, 0/1)
- **Measures:** `los_days` [length_of_stay, integer], `total_charges` (numeric, USD), `total_costs` (numeric, USD)

**Planned checks in the script:**
- Expected row count after each step.
- No NA introduced by type conversion.
- `major_extreme_severity` agrees with severity code ≥ 3.
- The raw file's SHA-256 is unchanged at the end.

## Run log — `scripts/03_wrangle_data.R` (2026-12-13)

**Before:** `data/raw/ny_sparcs_2022_maternal.csv`, 221,014 rows × 33 columns, SHA-256 `c8c89044…39fd`.
**Scope:** APR DRG 539, 540, 541, 542, 560 (revised item 1a).
**After:** `data/processed/ny_sparcs_2022_deliveries_clean.csv`, **197,979 rows × 20 columns**, 49,393,136 bytes (47.1 MB), 0 missing values.
**Output SHA-256:** `cd5d14c0d79d16ee167d3b56da3615bee8e27b9e2a137fddb224c6657d689a4b`.
**Reproducibility:** run twice from scratch (output deleted first); both runs gave the same SHA-256.
**Raw file:** SHA-256 identical before and after the run; still read-only.

### Check results (33 of 33 PASS; saved to `output/tables/wrangle_checks.csv`)

| # | Check | Expected | Observed | Result |
|---|---|---|---|---|
| 1 | Raw file SHA-256 matches data_provenance.md | c8c89044d594b67bad61d97215b39df91bf41ebe3e70ff14ed91db4965f339fd | c8c89044d594b67bad61d97215b39df91bf41ebe3e70ff14ed91db4965f339fd | PASS |
| 2 | Raw rows | 221014 | 221014 | PASS |
| 3 | Raw columns | 33 | 33 | PASS |
| 4 | 1a Rows after delivery filter | 197979 | 197979 | PASS |
| 5 | 1a Non-delivery rows removed | 23035 | 23035 | PASS |
| 6 | 2a Exact duplicate delivery rows kept | 7 | 7 | PASS |
| 7 | 3a Non-female delivery rows kept (M, U) | 35; 9 | 35; 9 | PASS |
| 8 | 4a LOS values '120 +' recoded | 2 | 2 | PASS |
| 9 | 4a LOS NA after conversion | 0 | 0 | PASS |
| 10 | 5a Charges/costs NA after conversion | 0; 0 | 0; 0 | PASS |
| 11 | 5a Charges values with commas parsed | 197970 | 197970 | PASS |
| 12 | 6a Deliveries with charges > $500,000 kept | 62 | 62 | PASS |
| 13 | 7a birth_weight entirely empty | 0 | 0 | PASS |
| 14 | 8a Constant columns (year, MDC code, MDC description) have one value | 1; 1; 1 | 1; 1; 1 | PASS |
| 15 | 9a race_ethnicity counts (Hisp, NHW, NHB, NH Other/Multi, Unknown) | 39656; 86041; 21163; 29766; 21353 | 39656; 86041; 21163; 29766; 21353 | PASS |
| 16 | 10a Severity label missing | 0 | 0 | PASS |
| 17 | 10a Target agrees with severity code >= 3 on every row | 0 | 0 | PASS |
| 18 | 10a Target = 1 count | 23590 | 23590 | PASS |
| 19 | 11a Redacted rows (facility ID blank) | 348 | 348 | PASS |
| 20 | 11a Name 'Redacted for Confidentiality' and blank region/county on exactly the same rows | TRUE; TRUE; TRUE | TRUE; TRUE; TRUE | PASS |
| 21 | 12a Admission rows regrouped to 'Other or not available' | 205 | 205 | PASS |
| 22 | 12a Every payer value is mapped | TRUE | TRUE | PASS |
| 23 | 12a payer counts (Medicaid, Private, Medicare, Other gov, Self-pay/other) | 97022; 95643; 1379; 2247; 1688 | 97022; 95643; 1379; 2247; 1688 | PASS |
| 24 | 15a Delivery method matches DRG code (539/540 Cesarean; 541/542/560 Vaginal) | TRUE | TRUE | PASS |
| 25 | 15a Delivery method counts (Cesarean, Vaginal) | 67824; 130155 | 67824; 130155 | PASS |
| 26 | 15a ED indicator only Y/N | TRUE | TRUE | PASS |
| 27 | 15a Final rows | 197979 | 197979 | PASS |
| 28 | 15a Final columns | 20 | 20 | PASS |
| 29 | 15a No missing values in any column | 0 | 0 | PASS |
| 30 | 15a Facility IDs keep leading zeros (6 characters or 'Redacted') | TRUE | TRUE | PASS |
| 31 | 15a Charges sum unchanged by cleaning | 6495943381.99 | 6495943381.99 | PASS |
| 32 | Output re-reads with same dimensions | 197979; 20 | 197979; 20 | PASS |
| 33 | Raw file SHA-256 unchanged after run | c8c89044d594b67bad61d97215b39df91bf41ebe3e70ff14ed91db4965f339fd | c8c89044d594b67bad61d97215b39df91bf41ebe3e70ff14ed91db4965f339fd | PASS |

### Notes from implementation

1. **Facility name on redacted rows (item 11a).** The first run stopped at a check that expected `facility_name` to be blank on the 341 redacted rows. The source actually holds "Redacted for Confidentiality" on exactly those rows (and on no row that has a facility ID). The check was corrected to test for that label; the approved action — set facility ID, name, region and county to "Redacted" — is unchanged.
2. **Delivery method codes (item 15a).** The plan said "Cesarean = 540/541", which was wrong. NYSDOH's descriptions are 541 = *Vaginal delivery with sterilization and/or D&C* and 542 = *Vaginal delivery with O.R. procedure except sterilization and/or D&C*. The script derives `delivery_method` from the DRG description, checked against the codes: Cesarean 60,157 (540), Vaginal 130,155 (541, 542, 560) on the first run; after the scope change, Cesarean 67,824 (539, 540).
3. **Scope change — APR DRG 539 (resolved).** *Cesarean section with sterilization* is APR DRG 539 (7,667 discharges), which was missing from the approved list. On 2026-12-13 the author added it to item 1a. The script's filter and every expected count were updated from measured values, and the script was re-run twice from scratch: N = 197,979, 33 of 33 checks PASS, identical output SHA-256 both times. The output grew from 45.2 MB to 47.1 MB (49,393,136 bytes), still under 50 MB. `scripts/02b_admission_associations.R` was re-run on the same scope so the scorecard figures match.
