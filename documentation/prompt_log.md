# Prompt Log

| Date | Tool | Prompt (summary) | What was used | Verification |
|---|---|---|---|---|
| 2026-12-13 | Claude Code (Claude Opus 5.5) | Milestones 1–2: save the three problem statements (descriptive, predictive, prescriptive) and an 11-point Viability Scorecard template to `proposal.md`; write and run `scripts/01_download_data.R` to download SPARCS 2022 (`5dtw-tffi`) MDC 14 discharges to `data/raw/ny_sparcs_2022_maternal.csv`; record provenance; run a read-only inspection (dimensions, column profile, correlation matrix with Major/Extreme severity target, completed scorecard); keep raw CSV under 50 MB or gitignore it; commit and push to main. | `proposal.md` (statements verbatim; scorecard criteria drafted by Claude because no course scorecard was in the repo); `01_download_data.R`, `02_inspect_raw.R`; `data_provenance.md`; `data_audit.md`; `.gitignore` (CSV is 91.8 MB). | Row count checked against API `count(*)` (221,014) before download; SHA-256 recorded; raw file set read-only and never written after download; delivery subset, region shares and race×ethnicity cross-tab re-run separately to confirm audit figures. Scorecard criteria still to be checked against the course rules. |
| 2026-12-13 | Claude Code (Claude Opus 5.5) | Pre-cleaning: replace the drafted scorecard with the course's 11 criteria (Access, License, Relevance, Granularity, Size, Variable mix, Correlation, Documentation, Provenance, Privacy and ethics, Room to grow) with evidence, including group means / Cramér's V for admission-time predictors against both targets; rewrite problem statements to the APR DRG 540/541/542/560 delivery scope (N = 190,312); note in provenance that the official SPARCS 2022 Data Dictionary will be fetched; propose a numbered cleaning plan with a blank "My decision" column; do not write or run `03_wrangle_data.R`; course model rules (raw-charge OLS, LPM, all rows, no class weights or split). | `proposal.md` (scope-specific statements, model rules, scorecard); `data_audit.md` (course scorecard and association table; log-transform note removed); `data_provenance.md` (documentation to fetch); `wrangling_log.md` (15-item plan, awaiting approval); `CLAUDE.md` (course rules); new read-only `scripts/02b_admission_associations.R` with outputs in `output/tables/`. | No data dropped or changed; raw file still read-only. η², Cramér's V, group means and plan row counts produced by `02b` on the delivery subset held in memory. License and documentation evidence read from the dataset's Socrata metadata. Two figures corrected while checking: the 26.7% region rate belongs to the redacted rows, not Central NY; Hispanic share of "Other Race" deliveries is 41.3%, not half. `03_wrangle_data.R` not created. |
| 2026-12-13 | Claude Code (Claude Opus 5.5) | Cleaning: author approved option (a) for all 15 plan items; record decisions; write and run `scripts/03_wrangle_data.R` (raw file untouched, fully reproducible) to `data/processed/ny_sparcs_2022_deliveries_clean.csv`; gitignore it only if over 50 MB; update the wrangling log with counts and check results; fill the codebook with every processed column and its predictor/post-admission role. | `03_wrangle_data.R` (33 stop-on-failure checks); processed CSV 190,312 × 20, 45.2 MB, tracked; `wrangling_log.md` (decisions, run log, check table, notes); `codebook.md` (20 columns); `output/tables/wrangle_checks.csv`, `processed_column_profile.csv`. | All 33 checks PASS; two clean runs gave identical output SHA-256 (`9f7deca…1d94`); raw SHA-256 unchanged. A failed check on redacted facility names was investigated and corrected (source label is "Redacted for Confidentiality"). Claude caught its own earlier error: APR DRG 541 is a vaginal delivery, not cesarean — `delivery_method` fixed and plan, proposal and audit text corrected. APR DRG 539 (Cesarean with sterilization, 7,667) is outside the approved scope; flagged for the author, not changed. |

## Prompt text (2026-12-13)

> Context: We are completing Milestone 1 and Milestone 2 of my BUAN 314-370 project (aantenore-glitch/buan314-370-project-antenore). My three business problem statements are: [Descriptive, Predictive and Prescriptive statements as saved in `proposal.md`].
>
> Ask:
> 1. Save these three problem statements into documentation/proposal.md along with the 11-point Viability Scorecard template from our project rules.
> 2. Write and run scripts/01_download_data.R to query the New York State Health Data NY Socrata API for Hospital Inpatient Discharges (SPARCS De-Identified): 2022 (5dtw-tffi), filtering specifically to maternal/delivery discharges (MDC Description = 'Pregnancy, Childbirth and the Puerperium') so the file stays well under 50 MB and manageable in R. Save the raw CSV into data/raw/ny_sparcs_2022_maternal.csv.
> 3. Record the exact API URL, download timestamp, file size, SHA-256 checksum, and row/column counts in documentation/data_provenance.md.
> 4. Run a read-only inspection on data/raw/ny_sparcs_2022_maternal.csv and give me: (a) total rows and columns, (b) every column's name, data type, missing share, and distinct values, (c) the correlation matrix of all numeric variables plus our binary target (APR Severity of Illness Description coded 1 for Major/Extreme and 0 for Minor/Moderate), and (d) the completed 11-point Viability Scorecard with pass/concern/fail and evidence.
>
> Constraints: Never edit the raw file after saving it. Keep the downloaded CSV under 50 MB so GitHub accepts it (if it exceeds 50 MB, add it to .gitignore and keep the download script in scripts/). Remember to log this prompt in documentation/prompt_log.md and commit/push to main when done.
>
> Verify: Show me the row and column count, the top 5 correlations with Total Charges and with Major/Extreme Severity, and the completed 11-point Viability Scorecard table.

## Prompt text (2026-12-13, pre-cleaning)

> Context: Milestones 1 and 2 are complete, and you have audited the raw data in documentation/data_audit.md. Two important course rules before we clean anything:
> 1. For the 11-point Viability Scorecard in documentation/proposal.md, my course defines these exact 11 criteria: Access, License, Relevance, Granularity, Size, Variable mix, Correlation, Documentation, Provenance, Privacy and ethics, and Room to grow.
> 2. Under Part 5 (Prompt 5.2) and CLAUDE.md, you must propose a numbered cleaning plan as a table and wait for my approval before writing or running scripts/03_wrangle_data.R. Also remember: our models in Part 8 must be ordinary linear regression on raw total_charges (no log transforms unless I ask) and a linear probability model on major_extreme_severity (0/1), using all processed rows with no class weights or data splitting.
>
> Ask:
> 1. Update documentation/proposal.md and documentation/data_audit.md so the Viability Scorecard uses the exact 11 criteria from my course (Access, License, Relevance, Granularity, Size, Variable mix, Correlation, Documentation, Provenance, Privacy and ethics, Room to grow) with pass/concern/fail and evidence from our dataset (including group-mean differences / Cramer's V for our categorical admission-time predictors against both targets).
> 2. Also rewrite the three problem statements in documentation/proposal.md slightly so they reflect the exact NY SPARCS 2022 delivery scope (APR DRG delivery codes 540, 541, 542, 560; N = 190,312 deliveries) and note in data_provenance.md that we will fetch the official NY SPARCS 2022 Data Dictionary / field definitions so nothing is marked UNVERIFIED.
> 3. Propose a numbered cleaning plan as a table for my approval covering all issues found in data_audit.md (non-delivery rows, 11 exact duplicates, 48 non-female rows, "120 +" top-coded LOS, text-formatted total_charges, 100% empty birth_weight, combining race and ethnicity, creating the binary major_extreme_severity target, and selecting/renaming variables). Include: Problem, Evidence, At least two ways to handle it, Recommended option and why, Rows/values affected, and a blank "My decision" column.
>
> Constraints: Do NOT write or run scripts/03_wrangle_data.R yet. Do not drop or modify any data yet. Log this prompt in documentation/prompt_log.md and commit/push the updated documentation to main.
>
> Verify: Show me the updated 11-point Viability Scorecard table and the numbered Cleaning Plan table with the blank "My decision" column.

## Prompt text (2026-12-13, cleaning)

> Context: I have reviewed all 15 items in your Cleaning Plan table in documentation/wrangling_log.md.
>
> Ask:
> 1. I approve option (a) for all 15 items (1a, 2a, 3a, 4a, 5a, 6a, 7a, 8a, 9a, 10a, 11a, 12a, 13a, 14a, 15a). Record my decisions in the "My decision" column of the cleaning plan table in documentation/wrangling_log.md.
> 2. Write and run scripts/03_wrangle_data.R to apply these exact steps to data/raw/ny_sparcs_2022_maternal.csv (without modifying the raw file) and save the cleaned dataset to data/processed/ny_sparcs_2022_deliveries_clean.csv (check its file size and add it to .gitignore if over 50 MB, or keep it tracked if under 50 MB).
> 3. Update documentation/wrangling_log.md with the before/after row and column counts and exact check results from running scripts/03_wrangle_data.R, and populate documentation/codebook.md with every column in the processed file (name, type, description, units/levels, missing count, min/median/max or top categories, and whether it is an allowed admission-time predictor vs. post-admission outcome/descriptive variable).
> 4. Log this prompt in documentation/prompt_log.md and commit/push everything to main.
>
> Constraints: Never modify data/raw/ny_sparcs_2022_maternal.csv. Ensure scripts/03_wrangle_data.R is completely reproducible from top to bottom.
>
> Verify: Show me the final row and column count of the cleaned dataset, the file size of data/processed/ny_sparcs_2022_deliveries_clean.csv, and confirm that all cleaning checks passed and were pushed to main.
