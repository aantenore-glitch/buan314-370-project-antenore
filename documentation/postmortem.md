# Postmortem

**Project:** Who bears the burden of childbirth in New York State? Charges, complications and a $10M grant
**Data:** NYSDOH SPARCS De-Identified Inpatient Discharges 2022. Scope: 197,979 deliveries, APR DRG 539, 540, 541, 542 and 560.
**Deliverables:**
- report: `report/static/report.pdf`
- website: `docs/index.html`
- slides: `presentation/slides.md`
- pipeline: `scripts/01`–`07`

These notes are honest reflections written at the end of Milestones 5–6. They cover what worked, what went wrong and how each problem was resolved, and what I would change next time. Claude Code assisted throughout; every prompt is logged in `prompt_log.md`.

---

## What went well

1. **Approval gates kept me in control of the data.**
   - Rule: the cleaning plan had to be approved before `03_wrangle_data.R` existed (CLAUDE.md, Part 5).
   - Result: every row-level decision, such as dropping the 23,035 non-delivery stays or keeping the 348 deliveries with redacted facilities, was one I made in advance and can defend item by item.
   - The scope change (adding APR DRG 539) went through the same path: proposed, approved, then re-run.
2. **Reproducibility checks caught real problems.**
   - `03_wrangle_data.R` stops on any of its 33 checks; all 33 pass.
   - Two clean runs gave identical output (SHA-256 `cd5d14c…9a4b`).
   - The raw file's checksum is unchanged since download, and the file has never been edited.
3. **No hand-typed numbers in the final products.**
   - The report reads every statistic from generated LaTeX macros (`report/static/numbers.tex`, built by `scripts/07_build_report_assets.R`) and generated tables.
   - The website's charts and simulator read JSON that `scripts/06_build_web_data.R` builds from `output/tables/`.
   - A final script cross-checked every number in the report, website and slides against `output/tables/` and `model_notes.md`. It caught one rounding error ($855,367 should have been $855,368) and two derived values (a "1.9×" ratio and a three-region sum) that were not in any table. All three were removed or corrected.
4. **A clear storyline.** Each analysis answered one of the three problem statements:
   - Descriptive: Black mothers face higher charges and nearly double the complication rate.
   - Predictive: the gap persists within hospitals.
   - Prescriptive: a simple allocation rule, $6.0M to 44 priority facilities.

## Challenges and how they were resolved

### 1. Admission-time predictors vs post-admission leakage
- **Problem:**
  - The strongest correlates of `total_charges` in the raw inspection were length of stay, `total_costs` and the delivery method (cesarean vs vaginal).
  - All three are known only during or after the stay. Severity of illness is assigned from the whole stay, so it is the outcome of Model 2, not a predictor.
  - Using any of them would have given much higher R² but a model that cannot be used at admission, and that would partly explain away the racial gap with consequences of care.
- **Resolution:**
  - CLAUDE.md and the codebook tag each column as *admission-time predictor* or *post-admission*.
  - Models 1 and 2 use only race/ethnicity, payer, age group, admission type, and region or facility.
  - Post-admission variables appear only in descriptive charts: fig06 delivery method, fig07 LOS vs charges.
- **Cost:** honest but modest fit. R² is 0.170 for M1a and 0.016 for M2a. I chose to report that rather than inflate it.

### 2. Low LPM recall at the 0.50 cutoff
- **Problem:**
  - Only 11.92% of deliveries are Major/Extreme, and M2a's highest fitted probability is 0.540.
  - At the 0.50 cutoff the model flags exactly one delivery. Recall is 0.000 while accuracy looks impressive at 88.1%, which is simply the share of negatives.
- **Resolution:**
  - Following the course rules, I did not add class weights or resample.
  - I added a second cutoff at the prevalence (0.1192). There recall is 0.674, precision 0.152 and accuracy 0.513.
  - AUC is 0.612 (0.673 with facility FE). Both cutoffs are reported side by side.
- **What it means for the client:** admission records can target groups and facilities, but they cannot screen individual patients. The report and slides now say this explicitly.

### 3. Data-scope mistakes I caught (with Claude's help)
- **DRG 541 mislabelled.**
  - Early on, APR DRG 541 was treated as cesarean; it is a vaginal delivery.
  - `delivery_method` was fixed before any results were used.
- **DRG 539 missing.**
  - The first scope left out APR DRG 539 (cesarean with sterilization).
  - I approved adding it, which raised N to 197,979 and re-ran the whole pipeline.
- **Lesson:** check code lists against the official dictionary first, not after writing the filter.

### 4. Redacted facilities and a facility in two regions
- **Redacted facilities.**
  - 348 deliveries have a facility name "Redacted for Confidentiality".
  - A check comparing names against an assumed label failed. I investigated rather than loosening the check.
  - I kept all 348 rows in every descriptive result and model, as their own "Redacted" level for region and facility. I excluded them only from the allocation, since there is no facility to fund.
- **Facility 001630.**
  - It appears in two regions.
  - I assigned it to its majority region (New York City) and documented the choice.

### 5. Model results that were weaker than the headline
- **Clustered SEs remove the Hispanic charge gap.**
  - With facility-clustered standard errors, M1a's Hispanic charge coefficient (+$1,316) is not significant (p = 0.387).
  - The Black coefficients survive every SE choice.
  - I report conventional and clustered SEs together rather than picking the flattering one.
- **The 62 deliveries over $500k.**
  - They are 0.03% of rows but 22.5% of the residual sum of squares.
  - I checked whether they drive the results: refitting without them moves the Black coefficient only from $5,779 to $5,751.
  - They stay in the main model, as the rules require all rows, and the check is reported as sensitivity.

### 6. Smaller technical issues
- **AUC calculation.** It overflowed integer arithmetic on 197,979 rows; I fixed it by converting to double before multiplying.
- **Simulator rounding.**
  - The website simulator's reproduction check missed the official allocation by $0.16, because facility predicted volumes had been rounded to 4 decimals in `05_models.R`.
  - I raised that to 6 decimals and re-ran. The simulator now reproduces `prescriptive_region_allocation.csv` within one cent at 60% and with no minimum.
- **Chart titles.**
  - Several first-draft titles overstated the data, for example "no delivery reaches 0.50" when one does.
  - Every title was re-read against its table and three were corrected.
- **LaTeX layout.**
  - Wide tables overflowed the page; all tables are now wrapped in `adjustbox`.
  - The report compiles with 0 errors and 0 overfull boxes.

## What didn't go well

- **Fit.** The admission-time models explain little of the variation in individual outcomes, especially severity. This is a real limitation of administrative admission data, not something more tuning would fix.
- **No out-of-sample evaluation.** The course rules require all rows and no split, so every metric is in-sample. With R² this low overfitting is unlikely to matter much, but the classification metrics are optimistic estimates.
- **Charges are not costs or payments.**
  - `total_charges` are hospital list prices.
  - They overstate what Medicaid pays and vary with each hospital's chargemaster.
  - Facility fixed effects absorb much of that, but dollar gaps should be read as a gap in billed charges.
- **Race/ethnicity has gaps.** 21,353 deliveries have unknown ethnicity. The priority-facility definition uses only patients with known race/ethnicity, which could misclassify facilities that record race poorly.
- **The allocation is a rule, not an optimization.**
  - The $10M split follows predicted Major/Extreme volume with a priority floor.
  - It does not model how many complications each dollar prevents, because no outcome data link grant spending to results.

## What I would do differently

1. **Read the data dictionary before writing the filter.** Two scope errors (DRG 541 and 539) would never have happened.
2. **Build the "no hand-typed numbers" pipeline from day one.** Generating the macros and website JSON at the end worked, but earlier documents (`proposal.md`, `data_audit.md`) were typed by hand. They round the redacted-facility severity rate to 26.2%, where the report shows 26.15%.
3. **Add an out-of-time check if the rules allow it.** Fitting on 2022 and scoring 2023 SPARCS deliveries would test whether the facility and race effects are stable.
4. **Link to cost and outcome data.** Cost-to-charge ratios or Medicaid encounter payments would turn the dollar gaps into real spending. Severe maternal morbidity indicators would give a cleaner clinical outcome than APR severity.
5. **Pilot the allocation with an evaluation design.** Staggered funding across comparable priority facilities would let next year's grant measure complications avoided per dollar.
