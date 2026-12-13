# CLAUDE.md

Guidance for AI assistants working in this repository.

- Never modify files in `data/raw/`; write cleaned data to `data/processed/` via scripts.
- Every wrangling step must be scripted in `scripts/` and recorded in `documentation/wrangling_log.md`.
- New or renamed variables must be added to `documentation/codebook.md`.
- Generated tables go in `output/tables/`, figures in `output/figures/`.
- Log substantive AI-assisted work in `documentation/prompt_log.md`.

## Course rules

- **Cleaning needs approval (Part 5, Prompt 5.2):** propose a numbered cleaning plan as a table (in `documentation/wrangling_log.md`) and wait for the author's approval before writing or running `scripts/03_wrangle_data.R`.
- **Models (Part 8):** ordinary linear regression on raw `total_charges` (no log transform unless the author asks) and a linear probability model on `major_extreme_severity` (0/1). Use all processed rows: no class weights, no train/test split.
- **Viability Scorecard:** use exactly the course's 11 criteria — Access, License, Relevance, Granularity, Size, Variable mix, Correlation, Documentation, Provenance, Privacy and ethics, Room to grow.
- **Field definitions:** take them from the official NYSDOH SPARCS 2022 Data Dictionary; mark anything not verified there as UNVERIFIED.
