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

## Field definitions and documentation (fetched 2026-12-13)

Official NYSDOH documentation, saved unmodified in `documentation/reference/`. The codebook's definitions are verified against these files, and no field is UNVERIFIED.

| Document | File | Source URL | Downloaded (UTC) | Size | SHA-256 |
|---|---|---|---|---|---|
| *Hospital Inpatient Discharges (SPARCS De-Identified): 2022 — Data Dictionary* (NYSDOH OHSQA, Sept 2024, 3 pages) | `reference/NYSDOH_SPARCS_De-Identified_Data_Dictionary_2022.pdf` | `https://health.data.ny.gov/api/views/5dtw-tffi/files/e6d93a8d-6ecd-419f-a282-f7c3e3537b17?download=true` | 2026-12-13T07:40Z | 175,936 bytes | `0f1f86a636d41e095851da51c933dfe5c94265de8fa5e60ae6167b2cb6d2ebd9` |
| *… 2022 — Overview* (NYSDOH OHSQA, Sept 2024, 5 pages) | `reference/NYSDOH_SPARCS_De-Identified_Overview_2022.pdf` | `https://health.data.ny.gov/api/views/5dtw-tffi/files/21cf8192-0170-4b4a-bad3-190b4ab9a09c?download=true` | 2026-12-13T07:40Z | 162,234 bytes | `3b2946b0f99290de01bc005c47e510a74411f40792cca9eec51084dee68a054b` |
| Socrata dataset metadata (33 column descriptions, license field, attachments) | `reference/socrata_metadata_5dtw-tffi_2026-12-13.json` | `https://health.data.ny.gov/api/views/5dtw-tffi.json` | 2026-12-13T07:40Z | 56,969 bytes | — (metadata changes over time) |

Points confirmed from these documents:
- **Publisher:** NYSDOH Office of Health Services Quality and Analytics, Center for Applied Research and Evaluation.
- **Data status:** provisional and subject to change (Overview p.4).
- **Public availability:** the de-identified file contains no HIPAA PHI and "is public under the Freedom of Information Law (FOIL)" (Overview p.3).
- **Age group** is age at **admission**/visit (Dictionary p.2). The web metadata says "discharge"; the dictionary is followed.
- **"Other Race"** includes Native Americans and Asian/Pacific Islander (Dictionary p.2).
- **Length of stay** of 120 days or more is aggregated to "120+" (Dictionary p.2).
- **Total costs** are estimated as charges × the facility's ratio of cost to charges, using 2019 audited RCCs for 2022 (Overview p.3).
- **APR-DRG** grouper version 39 and CCSR version 2023.1 for 2022 (Overview p.2).
- **Field lengths:** Health Service Area is 15 characters, which is why the file stores "Capital/Adirond" for Capital/Adirondack.

Still open: the Health Data NY Terms of Use page referenced by the dataset's license field ("See Terms of Use") has not been saved. The FOIL statement above confirms the file is public.
