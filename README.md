# BUAN 314/370 Project — Antenore

Short description of the project, research question, and data source.

## Repository layout

| Path | Contents |
|---|---|
| `data/raw/` | Original, unmodified source data (never edited by hand) |
| `data/processed/` | Cleaned data produced by scripts in `scripts/` |
| `documentation/` | Proposal, provenance, audit, codebook, wrangling and prompt logs, postmortem |
| `scripts/` | Code that wrangles data and produces outputs, run in numbered order |
| `output/tables/`, `output/figures/` | Generated tables and figures |
| `report/` | Final written report (`report/static/` for its images and assets) |
| `presentation/` | Slides and presentation materials |
| `docs/` | GitHub Pages site (`docs/index.html`) |

## Reproducing the analysis

1. Put the source data in `data/raw/` (see `documentation/data_provenance.md`).
2. Run the scripts in `scripts/` in order.
3. Outputs appear in `output/`.
