# 06_build_web_data.R
# Builds the data behind the GitHub Pages site (docs/index.html) from the
# tables written by 04_eda.R and 05_models.R. No new analysis: every number is
# read from output/tables/. It also
#   - writes output/tables/prescriptive_region_priority_volume.csv (predicted
#     Major/Extreme volume per region, split by priority status), which the
#     allocation simulator needs, and
#   - checks that the simulator formula reproduces
#     prescriptive_region_allocation.csv exactly at the approved 60% rule.
# The JSON is embedded in docs/index.html between the /*DATA_START*/ and
# /*DATA_END*/ markers, so the page stays self-contained.
#
# Run from the repository root (after 05_models.R):  Rscript scripts/06_build_web_data.R
# Requires: jsonlite

suppressPackageStartupMessages(library(jsonlite))
tab <- function(f) read.csv(file.path("output/tables", f), check.names = FALSE, stringsAsFactors = FALSE)

groups  <- tab("eda_group_comparisons.csv")
rxp     <- tab("eda_race_by_payer.csv")
fitst   <- tab("model_fit_stats.csv")
coefs   <- tab("model_coefficients.csv")
gaps    <- tab("model_race_gap_within_between.csv")
cls     <- tab("model_lpm_classification.csv")
diagn   <- tab("model_m1a_diagnostics_summary.csv")
sens    <- tab("model_sensitivity.csv")
reg     <- tab("prescriptive_region_allocation.csv")
fac     <- read.csv("output/tables/prescriptive_facility_allocation.csv", colClasses = c(facility_id = "character"))

# ---- Region x priority predicted volume (simulator input) --------------------
regions <- reg$region[reg$region != "Total"]
fac$region_label <- ifelse(fac$region == "Capital/Adirond", "Capital/Adirondack", fac$region)
vol <- data.frame(
  region = regions,
  facilities = sapply(regions, function(r) sum(fac$region_label == r)),
  priority_facilities = sapply(regions, function(r) sum(fac$region_label == r & fac$priority)),
  predicted_priority = sapply(regions, function(r) sum(fac$predicted_major_extreme[fac$region_label == r & fac$priority])),
  predicted_nonpriority = sapply(regions, function(r) sum(fac$predicted_major_extreme[fac$region_label == r & !fac$priority])),
  row.names = NULL)
write.csv(transform(vol, predicted_priority = round(predicted_priority, 4),
                    predicted_nonpriority = round(predicted_nonpriority, 4)),
          "output/tables/prescriptive_region_priority_volume.csv", row.names = FALSE)

budget <- 10e6
P <- sum(vol$predicted_priority); NP <- sum(vol$predicted_nonpriority)
proportional_share <- P / (P + NP)
simulate <- function(s) {           # same rule as 05_models.R
  s_eff <- max(s, proportional_share)
  s_eff * budget * vol$predicted_priority / P + (1 - s_eff) * budget * vol$predicted_nonpriority / NP
}
check <- simulate(0.60)
target <- reg$alloc_constrained[match(vol$region, reg$region)]
stopifnot(max(abs(check - target)) < 0.01)   # table values are rounded to cents
stopifnot(max(abs(simulate(0) - reg$alloc_proportional[match(vol$region, reg$region)])) < 0.01)
cat("Simulator reproduces prescriptive_region_allocation.csv at 60% and at proportional.\n")
cat(sprintf("Proportional priority share = %.4f\n", proportional_share))

# ---- Assemble site data -----------------------------------------------------
g <- function(v) { x <- groups[groups$variable == v, c("level", "n", "mean_charges", "median_charges",
                                                         "severity_rate_pct", "severity_ci_low_pct", "severity_ci_high_pct")]; x }
key_terms <- c("race_ethnicityHispanic (any race)", "race_ethnicityNon-Hispanic Black",
               "race_ethnicityNon-Hispanic Other/Multi", "race_ethnicityUnknown ethnicity",
               "payerMedicaid", "payerMedicare", "payerOther government", "payerSelf-pay or other")
kc <- coefs[coefs$term %in% key_terms, c("model", "term", "estimate", "se", "p", "se_cluster_facility", "p_cluster_facility")]
site <- list(
  generated_from = "output/tables/ (scripts 04_eda.R, 05_models.R, 06_build_web_data.R)",
  overall = groups[groups$variable == "all", c("n", "mean_charges", "median_charges", "severity_rate_pct")],
  race = g("race_ethnicity"), payer = g("payer"), region = g("region_label"),
  method = g("delivery_method"), admission = g("admission_type"),
  race_by_payer = rxp[rxp$payer %in% c("Medicaid", "Private"), ],
  fit = fitst[, c("model", "outcome", "n", "parameters", "r_squared", "adj_r_squared", "rmse")],
  coefficients = kc, gaps = gaps, classification = cls,
  diagnostics = diagn, sensitivity = sens,
  allocation = list(budget = budget, proportional_share = proportional_share,
                    approved_share = 0.60, regions = vol, table = reg)
)
json <- toJSON(site, dataframe = "rows", digits = NA, auto_unbox = TRUE, na = "null")

html_path <- "docs/index.html"
html <- paste(readLines(html_path, warn = FALSE), collapse = "\n")
pattern <- "/\\*DATA_START\\*/.*?/\\*DATA_END\\*/"
stopifnot(grepl(pattern, html, perl = TRUE))
html <- sub(pattern, paste0("/*DATA_START*/", json, "/*DATA_END*/"), html, perl = TRUE)
writeLines(html, html_path)
cat("Embedded", nchar(json), "characters of data in", html_path, "\n")
