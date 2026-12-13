# Who Bears the Burden of Childbirth in New York State?

**BUAN 314/370 project — Antenore.** This is an analysis of all 197,979 inpatient deliveries in New York State in 2022. It asks:
- who bears the highest financial and clinical burden at childbirth;
- whether hospital charges and Major/Extreme complication risk can be estimated from admission-time information;
- how a $10M Medicaid quality-improvement grant should be allocated across regions.

It is written for the NY State Medicaid Health Equity Director.

**Data:** NYSDOH SPARCS Hospital Inpatient Discharges (De-Identified), 2022.
- Source: Health Data NY, Socrata dataset [`5dtw-tffi`](https://health.data.ny.gov/d/5dtw-tffi)
- Rows: MDC 14 discharges, restricted to APR DRG 539, 540, 541, 542 and 560
- Provenance: [`documentation/data_provenance.md`](documentation/data_provenance.md)

## Final links

| What | Link |
|---|---|
| Interactive website (GitHub Pages) | <https://aantenore-glitch.github.io/buan314-370-project-antenore/>, served from [`docs/index.html`](docs/index.html) |
| Written report (PDF) | [`report/static/report.pdf`](report/static/report.pdf) |
| Report source (Overleaf-ready) | [`report/static/report.tex`](report/static/report.tex) |
| Slide deck (PDF, exported with Marp) | [`presentation/slides.pdf`](presentation/slides.pdf), from [`presentation/slides.md`](presentation/slides.md) |
| Model notes | [`documentation/model_notes.md`](documentation/model_notes.md) |
| Postmortem | [`documentation/postmortem.md`](documentation/postmortem.md) |
| Repository | <https://github.com/aantenore-glitch/buan314-370-project-antenore> |

> The website URL works once GitHub Pages is enabled for this repository: **Settings → Pages → Deploy from a branch → `main` / `/docs`**. The page loads Plotly from `cdn.plot.ly`.

## Deliverables

| # | Deliverable | File(s) | Produced by |
|---|---|---|---|
| 1 | Problem statements and Viability Scorecard (11 course criteria) | `documentation/proposal.md` | written; evidence from `02_inspect_raw.R`, `02b_admission_associations.R` |
| 2 | Data provenance (API URL, timestamp, SHA-256, size) | `documentation/data_provenance.md`, `data/raw/ny_sparcs_2022_maternal_metadata.json` | `01_download_data.R` |
| 3 | Raw data audit | `documentation/data_audit.md`, `output/tables/raw_*.csv` | `02_inspect_raw.R`, `02b_admission_associations.R` |
| 4 | Approved cleaning plan and run log (33 checks) | `documentation/wrangling_log.md`, `output/tables/wrangle_checks.csv` | `03_wrangle_data.R` |
| 5 | Processed data (197,979 × 20) | `data/processed/ny_sparcs_2022_deliveries_clean.csv` | `03_wrangle_data.R` |
| 6 | Codebook verified against the official 2022 Data Dictionary | `documentation/codebook.md`, `documentation/reference/` | written; dictionary PDFs saved |
| 7 | Exploratory analysis: tables and fig01–fig09 | `output/tables/eda_*.csv`, `output/figures/fig01–09_*.png` | `04_eda.R` |
| 8 | Models 1a/1b (OLS, raw charges) and 2a/2b (LPM, Major/Extreme); diagnostics; $10M allocation; fig10–fig14 | `output/tables/model_*.csv`, `output/tables/prescriptive_*.csv`, `output/figures/fig10–14_*.png`, `documentation/model_notes.md` | `05_models.R` |
| 9 | Website data and allocation simulator | `docs/index.html`, `output/tables/prescriptive_region_priority_volume.csv` | `06_build_web_data.R` |
| 10 | Report assets: generated number macros, LaTeX tables, figures | `report/static/numbers.tex`, `report/static/tables/`, `report/static/figures/` | `07_build_report_assets.R` |
| 11 | Final report (14 pages) | `report/static/report.tex`, `report/static/report.pdf` | `pdflatex` |
| 12 | Presentation (8–10 min, speaker notes) | `presentation/slides.md`, `presentation/slides.pdf` | written; numbers from `output/tables/`; PDF exported with Marp CLI |
| 13 | Postmortem | `documentation/postmortem.md` | written |
| 14 | AI prompt log | `documentation/prompt_log.md` | written |

## Reproducing the analysis

Every number in the report, website and slides is generated from `output/tables/`, so re-running the scripts reproduces all of them. Run every command from the repository root.

### 1. Requirements

- R 4.3 or later, with these packages:
  - `curl`, `digest`, `jsonlite` (download)
  - `ggplot2`, `scales`, `ggrepel` (charts)
  - `sandwich` (robust and clustered SEs)
  - modelling uses base R `lm`
- A TeX distribution with `pdflatex`, only for compiling the report. The report needs these packages:
  - `booktabs`, `adjustbox`, `graphicx`, `float`, `caption`
  - `xcolor`, `enumitem`, `microtype`, `hyperref`, `lmodern`

```bash
Rscript -e 'install.packages(c("curl","digest","jsonlite","ggplot2","scales","ggrepel","sandwich"), repos="https://cloud.r-project.org")'
```

On Debian/Ubuntu, this installs TeX:

```bash
sudo apt-get install -y texlive-latex-recommended texlive-latex-extra texlive-fonts-recommended
```

### 2. Download the raw data

The raw CSV is 91.8 MB, over GitHub's 50 MB limit, so it is **gitignored** and must be downloaded first:

```bash
Rscript scripts/01_download_data.R
```

- The script writes `data/raw/ny_sparcs_2022_maternal.csv` (221,014 MDC 14 rows) and its metadata JSON.
- It **refuses to overwrite** an existing raw file. Raw data is never edited.
- Compare the SHA-256 it prints with the one recorded in `documentation/data_provenance.md`.

### 3. Inspect, clean, explore and model

```bash
Rscript scripts/02_inspect_raw.R
```

```bash
Rscript scripts/02b_admission_associations.R
```

```bash
Rscript scripts/03_wrangle_data.R
```

```bash
Rscript scripts/04_eda.R
```

```bash
Rscript scripts/05_models.R
```

| Script | Does | Writes |
|---|---|---|
| `02_inspect_raw.R` | Read-only profile and correlation matrix of the raw file | `output/tables/raw_*.csv` |
| `02b_admission_associations.R` | Read-only associations of admission-time variables with both outcomes | `output/tables/delivery_*.csv` |
| `03_wrangle_data.R` | Applies the approved 15-item cleaning plan; stops if any of its 33 checks fails | `data/processed/ny_sparcs_2022_deliveries_clean.csv` (expected SHA-256 `cd5d14c…9a4b`), `output/tables/wrangle_checks.csv` |
| `04_eda.R` | Descriptive tables and charts | `output/tables/eda_*.csv`, `output/figures/fig01`–`fig09` |
| `05_models.R` | Models 1a/1b/2a/2b on all rows (no split, no class weights, admission-time predictors only), diagnostics, sensitivity and the $10M allocation | `output/tables/model_*.csv`, `output/tables/prescriptive_*.csv`, `output/figures/fig10`–`fig14` |

### 4. Rebuild the website data and report assets (optional)

```bash
Rscript scripts/06_build_web_data.R
```

```bash
Rscript scripts/07_build_report_assets.R
```

- `06` re-embeds the table data in `docs/index.html`. It stops unless the simulator reproduces `prescriptive_region_allocation.csv` within $0.01.
- `07` regenerates `report/static/numbers.tex`, `report/static/tables/` and `report/static/figures/`.

### 5. Compile the report

Run `pdflatex` twice so the table of contents and cross-references resolve:

```bash
cd report/static && pdflatex report.tex && pdflatex report.tex
```

`report/static/` is self-contained: figures are referenced as `figures/...`, so the folder can be uploaded to Overleaf as is.

### 6. Present the slides (optional)

`presentation/slides.md` is written for [Marp](https://marp.app/). Image paths point to `../output/figures/`. To export a PDF:

```bash
npx @marp-team/marp-cli presentation/slides.md --pdf --allow-local-files -o presentation/slides.pdf
```

If Marp cannot find Chrome, add `--browser-path /path/to/chrome`.

## Repository layout

| Path | Contents |
|---|---|
| `data/raw/` | Original, unmodified source data (CSV gitignored; re-download with `01`) |
| `data/processed/` | Cleaned data produced by `03_wrangle_data.R` |
| `documentation/` | Proposal, provenance, audit, codebook, wrangling log, model notes, postmortem, prompt log, official dictionary (`reference/`) |
| `scripts/` | Numbered pipeline `01`–`07` |
| `output/tables/`, `output/figures/` | Generated tables and figures |
| `report/static/` | Report source, generated macros and tables, figures, compiled PDF |
| `presentation/` | Slide deck |
| `docs/` | GitHub Pages site |

## Project rules

See [`CLAUDE.md`](CLAUDE.md). In short:
- the raw data is never modified;
- every wrangling step is scripted and logged;
- the cleaning plan needed the author's approval;
- the models are OLS on raw `total_charges` and an LPM on `major_extreme_severity`, using all rows, with no class weights and no split;
- predictors are admission-time only;
- field definitions come from the official NYSDOH SPARCS 2022 Data Dictionary.

AI assistance is logged in [`documentation/prompt_log.md`](documentation/prompt_log.md).
