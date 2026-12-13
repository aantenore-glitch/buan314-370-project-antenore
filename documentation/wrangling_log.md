# Wrangling Log

| Date | Script | Step | Rows before → after | Rationale |
|---|---|---|---|---|
| — | — | No cleaning has been run yet; the plan below is awaiting approval. | — | — |

## Proposed cleaning plan — AWAITING APPROVAL

**Status:** proposed 2026-12-13. `scripts/03_wrangle_data.R` will not be written or run until the author fills in "My decision" for every item. No data has been dropped or changed.

**Input:** `data/raw/ny_sparcs_2022_maternal.csv` (read-only, 221,014 × 33).
**Output:** `data/processed/ny_sparcs_2022_deliveries_clean.csv`.

**Counts:** item 1 counts are on the full raw file. All later counts are on the 190,312 delivery rows that remain after item 1. All counts come from `scripts/02b_admission_associations.R` and `02_inspect_raw.R`.

**Course constraint:** Part 8 fits OLS on raw `total_charges` and a linear probability model on `major_extreme_severity` with all processed rows, no class weights and no split. The recommendations therefore keep rows wherever possible.

| # | Problem | Evidence | Options (at least two) | Recommended option and why | Rows / values affected | My decision |
|---|---|---|---|---|---|---|
| 1 | Non-delivery stays in the file | MDC 14 includes antepartum, postpartum, abortion, invalid-diagnosis, ECMO, tracheostomy and transplant stays; only APR DRG 540/541/542/560 are deliveries | (a) Keep rows where `apr_drg_code` ∈ {540, 541, 542, 560}; (b) keep rows whose CCSR procedure is a delivery procedure (PGN001–PGN004); (c) keep all MDC 14 rows with a `delivery` flag | **(a)** APR DRG is NYSDOH's own grouping, matches the scope in `proposal.md`, and has no missing values (CCSR procedure is 4.4% missing) | 30,702 rows dropped; 221,014 → **190,312** | |
| 2 | Exact duplicate rows | 11 identical rows in the raw file, 7 among deliveries; the file has no patient or record ID | (a) Keep all; (b) drop the repeats; (c) keep and add a `dup_flag` column | **(a) Keep.** De-identified rows are coarse (age band, zip3, no dates), so two different patients can share every value; dropping would remove real deliveries | 7 rows kept; noted in this log | |
| 3 | Non-female gender on delivery records | `gender` = M for 35 and U for 9 delivery rows; otherwise constant F | (a) Keep rows, drop the `gender` column; (b) drop the 44 rows; (c) recode them to F | **(a)** The DRG says a delivery happened, so the rows are real deliveries with a gender coding issue. Gender is ~constant and isn't an analysis variable, so dropping the column loses nothing | 44 rows kept; `gender` column dropped | |
| 4 | Top-coded length of stay | `length_of_stay` stored as text; "120 +" means 120 or more days | (a) Set "120 +" to 120 and convert to integer; (b) set it to NA; (c) drop the row | **(a)** Keeps the row with a conservative lower bound; LOS is descriptive only (not a model predictor) | 1 delivery row (5 in raw file) | |
| 5 | Charges and costs stored as text | `total_charges` and `total_costs` contain thousands separators ("23,876.78") | (a) Remove commas and convert with `as.numeric`, then check no new NAs; (b) `readr::parse_number()` | **(a)** Base R, no added dependency; the script stops if any value fails to parse | 190,312 values in each of 2 columns (190,304 with commas) | |
| 6 | Extreme charges | Delivery charges: median $28,497, mean $32,450, max $1,468,494; 51 deliveries over $500,000 | (a) Keep as is; (b) cap at the 99.9th percentile; (c) drop charges over $500,000 | **(a) Keep.** The course rule is OLS on raw charges with all rows; these are real high-cost deliveries. Their influence will be reported in Part 8 diagnostics | 51 rows over $500k kept | |
| 7 | Empty column | `birth_weight` is 100% missing (filled only on newborn records) | (a) Drop the column; (b) keep it | **(a)** Contains no information | 1 column | |
| 8 | Constant columns | `discharge_year` = 2022, `apr_mdc_code` = 14, `apr_mdc_description` constant | (a) Drop them, documenting the constants in the codebook; (b) keep them | **(a)** No variation; the scope is documented in `proposal.md` | 3 columns | |
| 9 | Race and ethnicity recorded separately | `race` has 4 values and "Other Race" is 65,409 deliveries (34.4%), 27,038 of them (41.3%) Spanish/Hispanic. `ethnicity` is Unknown for 20,656 deliveries | (a) One `race_ethnicity` variable: Hispanic (any race), Non-Hispanic White, Non-Hispanic Black, Non-Hispanic Other/Multi (including the Multi-ethnic group), Unknown ethnicity; (b) keep `race` and `ethnicity` separate only; (c) as (a) but put Multi-ethnic into Hispanic | **(a), keeping the original two columns too.** It is the standard health-equity grouping, separates Hispanic patients from "Other Race", and keeps Unknown visible rather than guessing | All 190,312 rows get a value. Hispanic 37,380; NH White 82,864; NH Black 20,401; NH Other/Multi 29,011 (28,723 + 288 Multi-ethnic); Unknown 20,656 | |
| 10 | Binary target not yet created | `apr_severity_of_illness`: Minor 88,831, Moderate 78,912, Major 21,668, Extreme 901; no missing among deliveries | (a) `major_extreme_severity` = 1 if Major/Extreme, 0 if Minor/Moderate, from the text label; (b) the same from `apr_severity_of_illness_code` ≥ 3 | **(a) using the label, with a check that it agrees with (b)** — they matched on every row in the audit | 190,312 rows: **22,569 = 1 (11.86%)**, 167,743 = 0 | |
| 11 | Redacted facility and region | 341 deliveries have blank facility ID, facility name, operating certificate, county and service area (NYSDOH redaction) | (a) Keep with the value "Redacted" for facility and region; (b) drop the 341 rows; (c) fill in from zip (not possible — zip is also blank) | **(a)** Keeps every delivery as the model rules require; "Redacted" becomes its own level. Note it has a 26.7% Major/Extreme rate, so dropping it would bias results | 341 rows | |
| 12 | Sparse categories | Admission type: Newborn 14, Trauma 39, Not Available 147. Payer: Dept. of Corrections 8, Miscellaneous/Other 642, Self-Pay 971, Medicare 1,258 | (a) Collapse: admission type → Elective / Emergency / Urgent / Other or not available; payer → Medicaid / Private (BCBS, Private Health Insurance, Managed Care) / Medicare / Other government (Federal/State/Local/VA, Corrections) / Self-pay or other; (b) keep the original levels | **(a), keeping the original payer as `payer_detail`.** With all-row OLS/LPM, levels of 8–39 rows give unstable coefficients. Age groups stay as they are — 0–17 (1,181) and 50–69 (133) are clinically meaningful | Admission type: 200 rows regrouped. Payer: 97,330 rows regrouped (Private 92,288; Other government 2,171; Self-pay/other 1,613; Medicare 1,258; Medicaid 92,982 unchanged) | |
| 13 | 3-digit zip | 2,510 blank and 4,918 "OOS" (out of state) among deliveries; 50 values; not in any problem statement | (a) Drop the column; (b) keep it as text with "OOS" and "Missing" levels | **(a)** Not needed for the three statements, and blanks follow privacy rules | 1 column | |
| 14 | Post-admission variables (leakage) | LOS, total costs, severity, risk of mortality, DRG / delivery method, CCSR procedure and disposition are known only during or after the stay; costs r = 0.84 with charges and the severity code is the target | (a) Keep LOS, costs, severity and delivery method for the descriptive analysis, mark them "not a predictor" in the codebook, and drop the rest; (b) drop all of them | **(a)** The descriptive statement needs LOS and severity, and delivery method is useful context; the codebook flag keeps them out of the Part 8 models | Drop `apr_risk_of_mortality`, `apr_medical_surgical`, `patient_disposition`, `apr_severity_of_illness_code`, CCSR diagnosis and procedure code/description (8 columns) | |
| 15 | Selection, names and types | 33 raw columns with long names; IDs have leading zeros ("001454"); `payment_typology_2/3` are 70%/90% blank; `operating_certificate_number` duplicates facility ID | (a) Keep 20 analysis columns in snake_case with correct types (list below); (b) keep all columns under their raw names | **(a)** A small, clearly named file that matches the codebook | 33 → 20 columns; all rows | |

**Columns proposed in item 15** (raw source in brackets):
- **Facility and geography:** `facility_id` [permanent_facility_id, text], `facility_name`, `region` [hospital_service_area], `county` [hospital_county]
- **Patient:** `age_group`, `race`, `ethnicity`, `race_ethnicity` (new)
- **Payer and admission:** `payer` (grouped, new), `payer_detail` [payment_typology_1], `admission_type` (grouped) [type_of_admission], `ed_indicator` [emergency_department_indicator, 0/1]
- **Stay and severity:** `drg_code` [apr_drg_code, text], `drg_description`, `delivery_method` (new: Cesarean = 540/541, Vaginal = 542/560), `severity_level` [apr_severity_of_illness, ordered factor Minor < Moderate < Major < Extreme], `major_extreme_severity` (new, 0/1)
- **Measures:** `los_days` [length_of_stay, integer], `total_charges` (numeric, USD), `total_costs` (numeric, USD)

**Planned checks in the script:**
- Expected row count after each step.
- No NA introduced by type conversion.
- `major_extreme_severity` agrees with severity code ≥ 3.
- The raw file's SHA-256 is unchanged at the end.
