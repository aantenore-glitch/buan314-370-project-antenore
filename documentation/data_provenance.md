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
