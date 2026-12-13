# 07_build_report_assets.R
# Generates the LaTeX tables (report/static/tables/*.tex) and inline-number
# macros (report/static/numbers.tex) used by report/static/report.tex, reading
# every value from output/tables/. Also copies the report's figures into
# report/static/figures/ so the folder compiles on its own (e.g. in Overleaf).
# No number in the report is typed by hand.
#
# Run from the repository root (after 05_models.R):  Rscript scripts/07_build_report_assets.R

tab <- function(f) read.csv(file.path("output/tables", f), check.names = FALSE, stringsAsFactors = FALSE)
out_dir <- "report/static"; tdir <- file.path(out_dir, "tables"); fdir <- file.path(out_dir, "figures")
dir.create(tdir, recursive = TRUE, showWarnings = FALSE); dir.create(fdir, recursive = TRUE, showWarnings = FALSE)

usd  <- function(x, d = 0) paste0("\\$", formatC(x, format = "f", digits = d, big.mark = ","))
num  <- function(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ",")
pct  <- function(x, d = 1) paste0(formatC(x, format = "f", digits = d), "\\%")
sgn  <- function(s, x) ifelse(x < 0, paste0("$-$", s(abs(x))), paste0("+", s(x)))
pval <- function(p) ifelse(p < 0.001, "$<$0.001", formatC(p, format = "f", digits = 3))
esc  <- function(x) gsub("&", "\\\\&", x)
write_tex <- function(lines, name) { writeLines(lines, file.path(tdir, name)); cat("Wrote", name, "\n") }

groups <- tab("eda_group_comparisons.csv"); rxp <- tab("eda_race_by_payer.csv")
numsum <- tab("eda_numeric_summary.csv"); fit <- tab("model_fit_stats.csv"); co <- tab("model_coefficients.csv")
gaps <- tab("model_race_gap_within_between.csv"); cls <- tab("model_lpm_classification.csv")
dg <- tab("model_m1a_diagnostics_summary.csv"); sens <- tab("model_sensitivity.csv")
ft <- tab("model_facility_fe_ftests.csv"); reg <- tab("prescriptive_region_allocation.csv")
chk <- tab("wrangle_checks.csv"); over <- tab("model_m1a_charges_over_500k.csv")
G <- function(v, l) groups[groups$variable == v & groups$level == l, ]
C <- function(m, t) co[co$model == m & co$term == t, ]
D <- function(m) dg$value[dg$metric == m]

# ---- Group comparison tables --------------------------------------------------
group_table <- function(var, caption, label) {
  g <- groups[groups$variable == var, ]
  rows <- sprintf("%s & %s & %s & %s & %s & %s--%s \\\\", esc(g$level), num(g$n), usd(g$mean_charges), usd(g$median_charges),
                  pct(g$severity_rate_pct, 2), formatC(g$severity_ci_low_pct, format = "f", digits = 2),
                  pct(g$severity_ci_high_pct, 2))
  a <- groups[groups$variable == "all", ]
  c("\\begin{table}[H]\\centering\\small", sprintf("\\caption{%s}\\label{%s}", caption, label),
    "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrr}\\toprule",
    "Group & Deliveries & Mean charges & Median charges & Major/Extreme & 95\\% CI \\\\ \\midrule", rows,
    "\\midrule", sprintf("All deliveries & %s & %s & %s & %s & \\\\", num(a$n), usd(a$mean_charges), usd(a$median_charges), pct(a$severity_rate_pct, 2)),
    "\\bottomrule\\end{tabular}\\end{adjustbox}", "\\par\\smallskip\\footnotesize Source: \\texttt{output/tables/eda\\_group\\_comparisons.csv}.", "\\end{table}")
}
write_tex(group_table("race_ethnicity", "Charges and severity by race/ethnicity", "tab:race"), "tab_race.tex")
write_tex(group_table("payer", "Charges and severity by expected primary payer", "tab:payer"), "tab_payer.tex")
write_tex(group_table("region_label", "Charges and severity by NY Health Service Area", "tab:region"), "tab_region.tex")

# Within-payer racial comparison
wp <- rxp[rxp$payer %in% c("Medicaid", "Private"), ]
lv <- c("Non-Hispanic White", "Hispanic (any race)", "Non-Hispanic Black", "Non-Hispanic Other/Multi", "Unknown ethnicity")
rows <- sapply(lv, function(l) { m <- wp[wp$race_ethnicity == l & wp$payer == "Medicaid", ]; p <- wp[wp$race_ethnicity == l & wp$payer == "Private", ]
  sprintf("%s & %s & %s & %s & %s & %s & %s \\\\", l, num(m$n), usd(m$mean_charges), pct(m$severity_rate_pct, 2), num(p$n), usd(p$mean_charges), pct(p$severity_rate_pct, 2)) })
write_tex(c("\\begin{table}[H]\\centering\\small", "\\caption{Race/ethnicity within the two main payers}\\label{tab:withinpayer}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrrr}\\toprule", " & \\multicolumn{3}{c}{Medicaid} & \\multicolumn{3}{c}{Private} \\\\ \\cmidrule(lr){2-4}\\cmidrule(lr){5-7}",
  "Race/ethnicity & Deliveries & Mean charges & Major/Extreme & Deliveries & Mean charges & Major/Extreme \\\\ \\midrule",
  rows, "\\bottomrule\\end{tabular}\\end{adjustbox}", "\\par\\smallskip\\footnotesize Source: \\texttt{output/tables/eda\\_race\\_by\\_payer.csv}.", "\\end{table}"),
  "tab_within_payer.tex")

# ---- Model fit ----------------------------------------------------------------
mname <- c(M1a_ols_charges = "M1a: OLS, region", M1b_ols_charges_facility = "M1b: OLS, facility FE",
           M2a_lpm_severity = "M2a: LPM, region", M2b_lpm_severity_facility = "M2b: LPM, facility FE")
rows <- sprintf("%s & %s & %s & %d & %s & %s & %s \\\\", mname[fit$model],
                ifelse(fit$outcome == "total_charges", "Total charges (\\$)", "Major/Extreme (0/1)"), num(fit$n), fit$parameters,
                formatC(fit$r_squared, format = "f", digits = 4), formatC(fit$adj_r_squared, format = "f", digits = 4),
                ifelse(fit$outcome == "total_charges", usd(fit$rmse), formatC(fit$rmse, format = "f", digits = 4)))
write_tex(c("\\begin{table}[H]\\centering\\small", "\\caption{Model fit (all deliveries, in-sample)}\\label{tab:fit}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{llrrrrr}\\toprule", "Model & Outcome & $n$ & Parameters & $R^2$ & Adj. $R^2$ & RMSE \\\\ \\midrule", rows,
  "\\bottomrule\\end{tabular}\\end{adjustbox}", sprintf("\\par\\smallskip\\footnotesize Adding facility fixed effects improves both models (incremental $F$-test $p$ %s). Source: \\texttt{model\\_fit\\_stats.csv}, \\texttt{model\\_facility\\_fe\\_ftests.csv}.",
  ifelse(max(ft$p_value) < 0.001, "$<$ 0.001", paste("=", signif(max(ft$p_value), 3)))), "\\end{table}"), "tab_fit.tex")

# ---- Coefficients (conventional and clustered SEs) ----------------------------
terms <- c("race_ethnicityNon-Hispanic Black" = "Non-Hispanic Black", "race_ethnicityHispanic (any race)" = "Hispanic (any race)",
           "race_ethnicityNon-Hispanic Other/Multi" = "Non-Hispanic Other/Multi", "race_ethnicityUnknown ethnicity" = "Unknown ethnicity",
           "payerMedicaid" = "Medicaid", "payerMedicare" = "Medicare", "payerOther government" = "Other government",
           "payerSelf-pay or other" = "Self-pay or other")
coef_block <- function(models, scale, fmt, unit) {
  rows <- unlist(lapply(names(terms), function(t) {
    cells <- sapply(models, function(m) { r <- C(m, t)
      sprintf("%s & (%s) [%s] & %s", sgn(fmt, r$estimate * scale), fmt(r$se * scale), fmt(r$se_cluster_facility * scale), pval(r$p_cluster_facility)) })
    sprintf("%s & %s \\\\", terms[[t]], paste(cells, collapse = " & "))
  }))
  rows
}
f_usd <- function(x) usd(x); f_pp <- function(x) formatC(x, format = "f", digits = 2)
write_tex(c("\\begin{table}[H]\\centering\\footnotesize", "\\caption{Model 1: OLS on raw total charges (\\$). Reference groups: Non-Hispanic White, Private payer.}\\label{tab:m1coef}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrrr}\\toprule", " & \\multicolumn{3}{c}{M1a: region} & \\multicolumn{3}{c}{M1b: facility FE} \\\\ \\cmidrule(lr){2-4}\\cmidrule(lr){5-7}",
  "Term & Estimate & (SE) [cluster SE] & $p$ (cluster) & Estimate & (SE) [cluster SE] & $p$ (cluster) \\\\ \\midrule",
  coef_block(c("M1a_ols_charges", "M1b_ols_charges_facility"), 1, f_usd), "\\bottomrule\\end{tabular}\\end{adjustbox}",
  "\\par\\smallskip\\footnotesize Conventional OLS standard errors in parentheses; facility-clustered (HC1) standard errors in brackets. Also controlled: age group, admission type, and region (M1a) or facility (M1b). Full table: \\texttt{model\\_coefficients.csv}.", "\\end{table}"),
  "tab_m1_coef.tex")
write_tex(c("\\begin{table}[H]\\centering\\footnotesize", "\\caption{Model 2: linear probability model on Major/Extreme severity, in percentage points. Reference groups: Non-Hispanic White, Private payer.}\\label{tab:m2coef}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrrr}\\toprule", " & \\multicolumn{3}{c}{M2a: region} & \\multicolumn{3}{c}{M2b: facility FE} \\\\ \\cmidrule(lr){2-4}\\cmidrule(lr){5-7}",
  "Term & Estimate & (SE) [cluster SE] & $p$ (cluster) & Estimate & (SE) [cluster SE] & $p$ (cluster) \\\\ \\midrule",
  coef_block(c("M2a_lpm_severity", "M2b_lpm_severity_facility"), 100, f_pp), "\\bottomrule\\end{tabular}\\end{adjustbox}",
  "\\par\\smallskip\\footnotesize Coefficients and standard errors multiplied by 100 (percentage points). Conventional SEs in parentheses; facility-clustered SEs in brackets. Full table: \\texttt{model\\_coefficients.csv}.", "\\end{table}"),
  "tab_m2_coef.tex")

# ---- Within vs between hospital ----------------------------------------------
gc <- gaps[grepl("^total", gaps$outcome), ]; gs <- gaps[grepl("^major", gaps$outcome), ]
rows <- sapply(seq_len(nrow(gc)), function(i) sprintf("%s & %s & %s & %s & %s & %s & %s & %s \\\\", gc$group[i],
  usd(gc$raw_gap[i]), sgn(usd, gc$adjusted_gap_region[i]), usd(gc$within_hospital_gap[i]), pct(gc$share_within_hospital_pct[i]),
  formatC(100 * gs$raw_gap[i], format = "f", digits = 2), formatC(100 * gs$within_hospital_gap[i], format = "f", digits = 2), pct(gs$share_within_hospital_pct[i])))
write_tex(c("\\begin{table}[H]\\centering\\footnotesize", "\\caption{Racial gaps vs.\\ Non-Hispanic White: raw, adjusted, and within the same hospital}\\label{tab:gaps}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrrrr}\\toprule", " & \\multicolumn{4}{c}{Total charges (\\$)} & \\multicolumn{3}{c}{Major/Extreme (pp)} \\\\ \\cmidrule(lr){2-5}\\cmidrule(lr){6-8}",
  "Group & Raw & Adjusted (M1a) & Within hospital (M1b) & Share within & Raw & Within (M2b) & Share within \\\\ \\midrule", rows,
  "\\bottomrule\\end{tabular}\\end{adjustbox}", "\\par\\smallskip\\footnotesize Raw = race/ethnicity only. Share within = within-hospital gap $\\div$ raw gap. Source: \\texttt{model\\_race\\_gap\\_within\\_between.csv}.", "\\end{table}"),
  "tab_gaps.tex")

# ---- Classification -----------------------------------------------------------
rows <- sprintf("%s & %s & %s & %s & %s & %s & %s & %s & %s & %s & %s \\\\", ifelse(grepl("M2a", cls$model), "M2a", "M2b"),
  formatC(cls$cutoff, format = "f", digits = 4), num(cls$TP), num(cls$FP), num(cls$FN), num(cls$TN),
  formatC(cls$accuracy, format = "f", digits = 3), formatC(cls$recall, format = "f", digits = 3),
  formatC(cls$precision, format = "f", digits = 3), formatC(cls$specificity, format = "f", digits = 3), formatC(cls$auc, format = "f", digits = 3))
write_tex(c("\\begin{table}[H]\\centering\\footnotesize", "\\caption{Confusion matrices and classification metrics for the linear probability models (all deliveries, in-sample)}\\label{tab:class}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrrrrrrr}\\toprule", "Model & Cutoff & TP & FP & FN & TN & Accuracy & Recall & Precision & Specificity & AUC \\\\ \\midrule", rows,
  "\\bottomrule\\end{tabular}\\end{adjustbox}", "\\par\\smallskip\\footnotesize Cutoff 0.1192 = prevalence of Major/Extreme severity. Source: \\texttt{model\\_lpm\\_classification.csv}.", "\\end{table}"),
  "tab_class.tex")

# ---- Influence and sensitivity -----------------------------------------------
st <- sens$term; lab <- c("race_ethnicityHispanic (any race)" = "Hispanic (any race)", "race_ethnicityNon-Hispanic Black" = "Non-Hispanic Black",
  "race_ethnicityNon-Hispanic Other/Multi" = "Non-Hispanic Other/Multi", "race_ethnicityUnknown ethnicity" = "Unknown ethnicity",
  "payerMedicaid" = "Medicaid", "R-squared" = "$R^2$")
rows <- sapply(seq_len(nrow(sens)), function(i) if (st[i] == "R-squared")
  sprintf("%s & %s & %s & %s (log scale) \\\\", lab[[st[i]]], formatC(sens$M1a_all_rows[i], format = "f", digits = 3),
          formatC(sens$M1a_without_62_over_500k[i], format = "f", digits = 3), formatC(sens$log_model_pct_effect[i], format = "f", digits = 3)) else
  sprintf("%s & %s & %s & %s \\\\", lab[[st[i]]], sgn(usd, sens$M1a_all_rows[i]), sgn(usd, sens$M1a_without_62_over_500k[i]),
          sgn(function(x) pct(x, 1), sens$log_model_pct_effect[i])))
write_tex(c("\\begin{table}[H]\\centering\\small", "\\caption{Sensitivity of Model 1a to the deliveries over \\$500{,}000 and to a log scale (checks only; not the required model)}\\label{tab:sens}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrr}\\toprule", "Term & M1a, all rows & M1a without charges $>$ \\$500k & Log-charge model (\\% effect) \\\\ \\midrule",
  rows, "\\bottomrule\\end{tabular}\\end{adjustbox}", "\\par\\smallskip\\footnotesize Source: \\texttt{model\\_sensitivity.csv}.", "\\end{table}"), "tab_sens.tex")

# ---- Allocation ---------------------------------------------------------------
r <- reg[reg$region != "Total", ]; t <- reg[reg$region == "Total", ]
rows <- sprintf("%s & %d (%d) & %s & %s & %s & %s & %s \\\\", r$region, r$facilities, r$priority_facilities,
  num(r$predicted_major_extreme, 0), usd(r$alloc_proportional), usd(r$alloc_constrained), usd(r$alloc_to_priority), usd(r$dollars_per_predicted_case))
write_tex(c("\\begin{table}[H]\\centering\\footnotesize", "\\caption{\\$10 million grant by region: proportional to predicted Major/Extreme volume, and with at least 60\\% to priority facilities}\\label{tab:alloc}",
  "\\begin{adjustbox}{max width=\\linewidth}\\begin{tabular}{lrrrrrr}\\toprule", "Region & Facilities (priority) & Predicted Major/Extreme & Proportional only & \\textbf{With 60\\% rule} & To priority facilities & \\$ per predicted case \\\\ \\midrule",
  rows, "\\midrule", sprintf("\\textbf{Total} & %d (%d) & %s & %s & \\textbf{%s} & %s & %s \\\\", t$facilities, t$priority_facilities,
  num(t$predicted_major_extreme, 0), usd(t$alloc_proportional), usd(t$alloc_constrained), usd(t$alloc_to_priority), usd(t$dollars_per_predicted_case)),
  "\\bottomrule\\end{tabular}\\end{adjustbox}", "\\par\\smallskip\\footnotesize Source: \\texttt{prescriptive\\_region\\_allocation.csv}. Facility detail: \\texttt{prescriptive\\_facility\\_allocation.csv}.", "\\end{table}"),
  "tab_alloc.tex")

# ---- Inline number macros -----------------------------------------------------
W <- G("race_ethnicity", "Non-Hispanic White"); B <- G("race_ethnicity", "Non-Hispanic Black"); H <- G("race_ethnicity", "Hispanic (any race)")
A <- groups[groups$variable == "all", ]
MC <- G("payer", "Medicaid"); PR <- G("payer", "Private")
NYC <- G("region_label", "New York City"); ST <- G("region_label", "Southern Tier"); RED <- G("region_label", "Redacted")
CES <- G("delivery_method", "Cesarean"); VAG <- G("delivery_method", "Vaginal")
gB <- gc[gc$group == "Non-Hispanic Black", ]; sB <- gs[gs$group == "Non-Hispanic Black", ]
c50 <- cls[cls$model == "M2a_lpm_severity" & cls$cutoff == 0.5, ]; cP <- cls[cls$model == "M2a_lpm_severity" & cls$cutoff != 0.5, ]
c50b <- cls[cls$model == "M2b_lpm_severity_facility" & cls$cutoff == 0.5, ]; cPb <- cls[cls$model == "M2b_lpm_severity_facility" & cls$cutoff != 0.5, ]
f1a <- fit[fit$model == "M1a_ols_charges", ]; f1b <- fit[fit$model == "M1b_ols_charges_facility", ]
f2a <- fit[fit$model == "M2a_lpm_severity", ]; f2b <- fit[fit$model == "M2b_lpm_severity_facility", ]
ck <- function(name) chk$observed[chk$check == name]
wpB <- function(p) rxp[rxp$race_ethnicity == "Non-Hispanic Black" & rxp$payer == p, ]
wpW <- function(p) rxp[rxp$race_ethnicity == "Non-Hispanic White" & rxp$payer == p, ]
ts <- numsum[numsum$variable == "total_charges", ]
vol <- tab("prescriptive_region_priority_volume.csv")
prop_share <- 100 * sum(vol$predicted_priority) / (sum(vol$predicted_priority) + sum(vol$predicted_nonpriority))
noprio <- r[r$priority_facilities == 0, ]
m <- list(
  NDeliveries = num(A$n), NRaw = num(as.numeric(ck("Raw rows"))), NNonDelivery = num(as.numeric(ck("1a Non-delivery rows removed"))),
  NChecks = nrow(chk), NChecksPass = sum(chk$result == "PASS"),
  AllMean = usd(A$mean_charges), AllMedian = usd(A$median_charges), AllSev = pct(A$severity_rate_pct),
  ChargesMax = usd(ts$max), ChargesSkew = formatC(ts$skewness, format = "f", digits = 1),
  WhiteMean = usd(W$mean_charges), WhiteMedian = usd(W$median_charges), WhiteSev = pct(W$severity_rate_pct), WhiteN = num(W$n),
  BlackMean = usd(B$mean_charges), BlackMedian = usd(B$median_charges), BlackSev = pct(B$severity_rate_pct), BlackN = num(B$n),
  HispMean = usd(H$mean_charges), HispSev = pct(H$severity_rate_pct),
  BlackWhiteMeanGap = usd(B$mean_charges - W$mean_charges), BlackWhiteSevRatio = formatC(B$severity_rate_pct / W$severity_rate_pct, format = "f", digits = 1),
  MedicaidMean = usd(MC$mean_charges), MedicaidSev = pct(MC$severity_rate_pct), MedicaidN = num(MC$n),
  PrivateMean = usd(PR$mean_charges), PrivateSev = pct(PR$severity_rate_pct), PrivateN = num(PR$n),
  BlackSevMedicaid = pct(wpB("Medicaid")$severity_rate_pct), WhiteSevMedicaid = pct(wpW("Medicaid")$severity_rate_pct),
  BlackSevPrivate = pct(wpB("Private")$severity_rate_pct), WhiteSevPrivate = pct(wpW("Private")$severity_rate_pct),
  NYCMean = usd(NYC$mean_charges), NYCSev = pct(NYC$severity_rate_pct), STMean = usd(ST$mean_charges), STSev = pct(ST$severity_rate_pct),
  RedactedN = num(RED$n), RedactedSev = pct(RED$severity_rate_pct, 2),
  CesMean = usd(CES$mean_charges), VagMean = usd(VAG$mean_charges), CesSev = pct(CES$severity_rate_pct), VagSev = pct(VAG$severity_rate_pct),
  ROneA = formatC(f1a$r_squared, format = "f", digits = 3), ROneB = formatC(f1b$r_squared, format = "f", digits = 3),
  RTwoA = formatC(f2a$r_squared, format = "f", digits = 3), RTwoB = formatC(f2b$r_squared, format = "f", digits = 3),
  BlackCoefOneA = usd(C("M1a_ols_charges", "race_ethnicityNon-Hispanic Black")$estimate),
  BlackCoefOneB = usd(C("M1b_ols_charges_facility", "race_ethnicityNon-Hispanic Black")$estimate),
  BlackCoefTwoA = formatC(100 * C("M2a_lpm_severity", "race_ethnicityNon-Hispanic Black")$estimate, format = "f", digits = 2),
  BlackCoefTwoB = formatC(100 * C("M2b_lpm_severity_facility", "race_ethnicityNon-Hispanic Black")$estimate, format = "f", digits = 2),
  HispCoefOneA = usd(C("M1a_ols_charges", "race_ethnicityHispanic (any race)")$estimate),
  HispCoefOneAp = formatC(C("M1a_ols_charges", "race_ethnicityHispanic (any race)")$p_cluster_facility, format = "f", digits = 2),
  HispCoefOneB = usd(C("M1b_ols_charges_facility", "race_ethnicityHispanic (any race)")$estimate),
  MedicaidCoefOneA = usd(abs(C("M1a_ols_charges", "payerMedicaid")$estimate)),
  MedicaidCoefTwoAp = formatC(C("M2a_lpm_severity", "payerMedicaid")$p_cluster_facility, format = "f", digits = 2),
  BlackRawCharges = usd(gB$raw_gap), BlackWithinCharges = usd(gB$within_hospital_gap),
  BlackShareWithinCharges = paste0(round(gB$share_within_hospital_pct), "\\%"),
  BlackShareWithinSev = paste0(round(sB$share_within_hospital_pct), "\\%"),
  BlackRawSev = formatC(100 * sB$raw_gap, format = "f", digits = 2), BlackWithinSev = formatC(100 * sB$within_hospital_gap, format = "f", digits = 2),
  MaxFittedTwoA = formatC(cP$max_fitted, format = "f", digits = 3), FlaggedFiftyTwoA = num(c50$TP + c50$FP),
  AccFiftyTwoA = pct(100 * c50$accuracy), RecallFiftyTwoA = pct(100 * c50$recall),
  AccPrevTwoA = pct(100 * cP$accuracy), RecallPrevTwoA = pct(100 * cP$recall), PrecPrevTwoA = pct(100 * cP$precision),
  RecallPrevTwoB = pct(100 * cPb$recall), PrecPrevTwoB = pct(100 * cPb$precision),
  AUCTwoA = formatC(cP$auc, format = "f", digits = 3), AUCTwoB = formatC(cPb$auc, format = "f", digits = 3),
  Prevalence = formatC(cP$cutoff, format = "f", digits = 4), BelowZeroTwoB = num(cPb$fitted_below_0),
  NOverFiveHundred = num(D("Deliveries with charges > $500k")), OverShareSSR = pct(D("> $500k: share of residual sum of squares (%)")),
  OverShareRows = pct(D("> $500k: share of all deliveries (%)"), 2), MaxCooks = formatC(D("Max Cook's distance"), format = "f", digits = 3),
  MaxLeverage = formatC(D("Max leverage"), format = "f", digits = 3), ResidSkew = formatC(D("Residual skewness"), format = "f", digits = 1),
  OverMajExt = num(sum(over$severity_level %in% c("Major", "Extreme"))), OverMedianLOS = num(median(over$los_days), 1),
  Budget = usd(10e6), PriorityFacilities = t$priority_facilities, Facilities = t$facilities,
  PriorityDollars = usd(t$alloc_to_priority), PropShare = pct(prop_share),
  NYCAlloc = usd(r$alloc_constrained[r$region == "New York City"]), NYCPriorityFac = r$priority_facilities[r$region == "New York City"],
  NYCPerCase = usd(r$dollars_per_predicted_case[r$region == "New York City"]),
  NoPriorityRegions = nrow(noprio), NoPriorityPerCase = usd(unique(round(noprio$dollars_per_predicted_case, 2)))
)
stopifnot(length(unique(round(noprio$dollars_per_predicted_case, 2))) == 1)
lines <- c("% Generated by scripts/07_build_report_assets.R from output/tables/ -- do not edit by hand.",
           sprintf("\\newcommand{\\%s}{%s}", names(m), unlist(m)))
writeLines(lines, file.path(out_dir, "numbers.tex")); cat("Wrote numbers.tex with", length(m), "macros\n")

# ---- Figures -------------------------------------------------------------------
figs <- c("fig01_total_charges_distribution.png", "fig02_charges_by_race_ethnicity.png", "fig03_severity_by_race_ethnicity.png",
          "fig04_charges_severity_by_payer.png", "fig05_regional_variation.png", "fig06_delivery_method.png",
          "fig08_association_heatmap.png", "fig09_severity_race_by_payer.png", "fig12_m1a_cooks_distance.png",
          "fig13_m2a_fitted_probabilities.png", "fig14_model_coefficients_race_payer.png")
stopifnot(all(file.copy(file.path("output/figures", figs), fdir, overwrite = TRUE)))
cat("Copied", length(figs), "figures to", fdir, "\n")
