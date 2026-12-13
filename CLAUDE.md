# CLAUDE.md

Guidance for AI assistants working in this repository.

- Never modify files in `data/raw/`; write cleaned data to `data/processed/` via scripts.
- Every wrangling step must be scripted in `scripts/` and recorded in `documentation/wrangling_log.md`.
- New or renamed variables must be added to `documentation/codebook.md`.
- Generated tables go in `output/tables/`, figures in `output/figures/`.
- Log substantive AI-assisted work in `documentation/prompt_log.md`.
