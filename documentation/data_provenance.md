# Data Provenance

| Dataset | Source / URL | Accessed on (UTC) | License / terms | File in `data/raw/` |
|---|---|---|---|---|
| Hospital Inpatient Discharges (SPARCS De-Identified): 2022, MDC 14 only | Health Data NY, NYS Department of Health — dataset `5dtw-tffi` | 2026-12-13 06:56:40 – 06:59:45 | Health Data NY open data terms of use; de-identified public use file | `ny_sparcs_2022_maternal.csv` |

## ny_sparcs_2022_maternal.csv

| Field | Value |
|---|---|
| Publisher | New York State Department of Health (Statewide Planning and Research Cooperative System, SPARCS), via Health Data NY |
| Dataset page | https://health.data.ny.gov/d/5dtw-tffi |
| Exact API URL | `https://health.data.ny.gov/resource/5dtw-tffi.csv?$where=apr_mdc_code%3D%2714%27&$order=%3Aid&$limit=1000000` |
| Decoded query | `$where=apr_mdc_code='14'` (APR MDC 14 = "PREGNANCY, CHILDBIRTH AND THE PUERPERIUM"), `$order=:id`, `$limit=1000000` |
| Download started (UTC) | 2026-12-13T06:56:40Z |
| Download finished (UTC) | 2026-12-13T06:59:45Z |
| File size | 96,223,390 bytes (91.77 MB) |
| SHA-256 | `c8c89044d594b67bad61d97215b39df91bf41ebe3e70ff14ed91db4965f339fd` |
| Rows | 221,014 (excluding header) |
| Columns | 33 |
| Script | `scripts/01_download_data.R` (R 4.3.3) |
| Machine-readable record | `data/raw/ny_sparcs_2022_maternal_metadata.json` |

**Filter note.** The dataset has no field literally named "MDC Description"; the matching field is `apr_mdc_description`, whose value is upper case. The script filters on the equivalent code, `apr_mdc_code = '14'`, which matched all 221,014 rows labelled "PREGNANCY, CHILDBIRTH AND THE PUERPERIUM" (checked with a `count(*)` query before download). MDC 14 also includes non-delivery stays (antepartum, postpartum, abortion); delivery-only analysis needs a further filter — see `data_audit.md`.

**GitHub note.** At 91.8 MB the CSV is over GitHub's 50 MB guidance, so it is listed in `.gitignore` and not committed. Run `Rscript scripts/01_download_data.R` from the repository root to reproduce it, then compare its SHA-256 with the value above (the source can be revised by NYSDOH, which would change the checksum).

**Integrity.** The raw file is set read-only after download and is never edited; the script refuses to overwrite an existing copy.

## Field definitions and documentation (to fetch)

We will fetch NYSDOH's official field definitions and save them under `documentation/reference/`, so every variable used in this project is defined from the source and **nothing is marked UNVERIFIED**:

| Document | Where | Status |
|---|---|---|
| *NYSDOH SPARCS De-Identified Data Dictionary 2022* (PDF) | Attachment on https://health.data.ny.gov/d/5dtw-tffi | To fetch |
| *NYSDOH SPARCS De-Identified Overview 2022* (PDF) | Attachment on the same dataset page | To fetch |
| Column descriptions (33 of 33 fields) | Dataset metadata, `https://health.data.ny.gov/api/views/5dtw-tffi.json` | Available; to save as a dated copy |
| Health Data NY Terms of Use (dataset license reads "See Terms of Use") | Health Data NY site | To fetch and quote |

Until then, the codebook should mark any definition not taken from these documents as **UNVERIFIED**.

Facts already confirmed from the dataset metadata (checked 2026-12-13):
- Publisher: New York State Department of Health, Office of Health Services Quality and Analytics.
- Granularity: one row per discharge.
- The file contains no HIPAA protected health information.
- Abortion records have facility name, PFI, health service area, county and operating certificate redacted.
- The 3-digit zip is blank when the zip's population is under 20,000, when a cell is smaller than 10, or for abortion records.
