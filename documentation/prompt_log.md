# Prompt Log

| Date | Tool | Prompt (summary) | What was used | Verification |
|---|---|---|---|---|
| 2026-12-13 | Claude Code (Claude Opus 5.5) | Milestones 1–2: save the three problem statements (descriptive, predictive, prescriptive) and an 11-point Viability Scorecard template to `proposal.md`; write and run `scripts/01_download_data.R` to download SPARCS 2022 (`5dtw-tffi`) MDC 14 discharges to `data/raw/ny_sparcs_2022_maternal.csv`; record provenance; run a read-only inspection (dimensions, column profile, correlation matrix with Major/Extreme severity target, completed scorecard); keep raw CSV under 50 MB or gitignore it; commit and push to main. | `proposal.md` (statements verbatim; scorecard criteria drafted by Claude because no course scorecard was in the repo); `01_download_data.R`, `02_inspect_raw.R`; `data_provenance.md`; `data_audit.md`; `.gitignore` (CSV is 91.8 MB). | Row count checked against API `count(*)` (221,014) before download; SHA-256 recorded; raw file set read-only and never written after download; delivery subset, region shares and race×ethnicity cross-tab re-run separately to confirm audit figures. Scorecard criteria still to be checked against the course rules. |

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
