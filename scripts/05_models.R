# 05_models.R
# Milestone 4, Part 8: the two required predictive models, diagnostics and a
# simple prescriptive allocation summary.
#
# Course rules (CLAUDE.md): OLS on RAW total_charges; linear probability model
# (OLS) on major_extreme_severity (0/1); ALL processed rows; no train/test
# split; no class weights. Admission-time predictors only: race/ethnicity,
# primary payer, age group, admission type, health service area (region), and
# facility fixed effects in the comparison models. Never used as predictors:
# los_days, total_costs, delivery_method, drg_*, severity_level.
# A log-charge model and a refit without charges > $500k appear ONLY as
# labelled sensitivity checks (model_sensitivity.csv).
#
# Run from the repository root:  Rscript scripts/05_models.R
# Requires: ggplot2, scales, sandwich

suppressPackageStartupMessages({ library(ggplot2); library(scales); library(sandwich) })

in_csv  <- "data/processed/ny_sparcs_2022_deliveries_clean.csv"
tab_dir <- "output/tables"; fig_dir <- "output/figures"
d <- read.csv(in_csv, colClasses = c(facility_id = "character", drg_code = "character"))
stopifnot(nrow(d) == 197979, !anyNA(d))
N <- nrow(d)

# ---- Factor coding: reference = largest / conventional group ----------------
d$race_ethnicity <- relevel(factor(d$race_ethnicity), ref = "Non-Hispanic White")
d$payer          <- relevel(factor(d$payer), ref = "Private")
d$age_group      <- relevel(factor(d$age_group), ref = "30 to 49")
d$admission_type <- relevel(factor(d$admission_type), ref = "Elective")
d$region         <- relevel(factor(d$region), ref = "New York City")
d$facility_id    <- factor(d$facility_id)

base_rhs <- "race_ethnicity + payer + age_group + admission_type + region"
fe_rhs   <- "race_ethnicity + payer + age_group + admission_type + facility_id"  # region is nested in facility
forbidden <- c("los_days", "total_costs", "delivery_method", "drg_code", "drg_description",
               "severity_level", "apr_severity_of_illness_code")
stopifnot(!any(sapply(forbidden, grepl, x = paste(base_rhs, fe_rhs))))

fit <- function(y, rhs) lm(as.formula(paste(y, "~", rhs)), data = d)
models <- list(
  M1a_ols_charges          = fit("total_charges", base_rhs),
  M1b_ols_charges_facility = fit("total_charges", fe_rhs),
  M2a_lpm_severity         = fit("major_extreme_severity", base_rhs),
  M2b_lpm_severity_facility = fit("major_extreme_severity", fe_rhs)
)
# Unadjusted gaps (race/ethnicity only) for the within/between comparison
raw_models <- list(charges  = fit("total_charges", "race_ethnicity"),
                   severity = fit("major_extreme_severity", "race_ethnicity"))

# ---- Coefficient tables: conventional, HC1-robust and facility-clustered SEs --
coef_table <- function(m, name) {
  s  <- summary(m)$coefficients
  hc <- sqrt(diag(vcovHC(m, type = "HC1")))
  cl <- sqrt(diag(vcovCL(m, cluster = ~facility_id, type = "HC1")))
  df <- m$df.residual
  out <- data.frame(model = name, term = rownames(s), estimate = s[, 1], se = s[, 2], t = s[, 3], p = s[, 4],
                    se_hc1 = hc[rownames(s)], p_hc1 = 2 * pt(-abs(s[, 1] / hc[rownames(s)]), df),
                    se_cluster_facility = cl[rownames(s)],
                    p_cluster_facility = 2 * pt(-abs(s[, 1] / cl[rownames(s)]), length(unique(d$facility_id)) - 1),
                    row.names = NULL)
  out
}
coefs <- do.call(rbind, Map(coef_table, models, names(models)))
coefs_r <- coefs; num <- sapply(coefs_r, is.numeric); coefs_r[num] <- lapply(coefs_r[num], signif, 6)
write.csv(coefs_r[!grepl("^facility_id", coefs_r$term), ], file.path(tab_dir, "model_coefficients.csv"), row.names = FALSE)
write.csv(coefs_r[grepl("^facility_id", coefs_r$term), ], file.path(tab_dir, "model_facility_fixed_effects.csv"), row.names = FALSE)

# ---- Fit statistics ------------------------------------------------------------
fit_stats <- do.call(rbind, lapply(names(models), function(n) {
  m <- models[[n]]; s <- summary(m)
  data.frame(model = n, outcome = all.vars(formula(m))[1], n = nobs(m), parameters = length(coef(m)),
             r_squared = s$r.squared, adj_r_squared = s$adj.r.squared,
             rmse = sqrt(mean(residuals(m)^2)), f_statistic = unname(s$fstatistic[1]),
             f_p_value = pf(s$fstatistic[1], s$fstatistic[2], s$fstatistic[3], lower.tail = FALSE))
}))
write.csv(transform(fit_stats, r_squared = round(r_squared, 5), adj_r_squared = round(adj_r_squared, 5),
                    rmse = round(rmse, 4), f_statistic = round(f_statistic, 2)),
          file.path(tab_dir, "model_fit_stats.csv"), row.names = FALSE)
cat("Fit statistics:\n"); print(fit_stats[, c("model", "n", "parameters", "r_squared", "adj_r_squared", "rmse")], row.names = FALSE)

# Incremental F tests: does adding facility FE improve fit?
ftests <- rbind(
  data.frame(comparison = "M1b vs M1a (facility FE replaces region)", outcome = "total_charges",
             r2_base = summary(models$M1a_ols_charges)$r.squared, r2_fe = summary(models$M1b_ols_charges_facility)$r.squared,
             p_value = anova(models$M1a_ols_charges, models$M1b_ols_charges_facility)$`Pr(>F)`[2]),
  data.frame(comparison = "M2b vs M2a (facility FE replaces region)", outcome = "major_extreme_severity",
             r2_base = summary(models$M2a_lpm_severity)$r.squared, r2_fe = summary(models$M2b_lpm_severity_facility)$r.squared,
             p_value = anova(models$M2a_lpm_severity, models$M2b_lpm_severity_facility)$`Pr(>F)`[2]))
write.csv(ftests, file.path(tab_dir, "model_facility_fe_ftests.csv"), row.names = FALSE)

# ---- Racial gap: raw vs adjusted vs within-hospital ------------------------
re_terms <- grep("^race_ethnicity", names(coef(models$M1a_ols_charges)), value = TRUE)
gap <- function(y_raw, m_adj, m_fe, outcome) {
  data.frame(outcome = outcome, group = sub("^race_ethnicity", "", re_terms),
             raw_gap = coef(y_raw)[re_terms], adjusted_gap_region = coef(m_adj)[re_terms],
             within_hospital_gap = coef(m_fe)[re_terms], row.names = NULL)
}
gaps <- rbind(gap(raw_models$charges, models$M1a_ols_charges, models$M1b_ols_charges_facility, "total_charges ($)"),
              gap(raw_models$severity, models$M2a_lpm_severity, models$M2b_lpm_severity_facility, "major_extreme_severity (prob.)"))
gaps$share_within_hospital_pct <- round(100 * gaps$within_hospital_gap / gaps$raw_gap, 1)
gaps$share_between_hospital_pct <- round(100 - gaps$share_within_hospital_pct, 1)
write.csv(transform(gaps, raw_gap = signif(raw_gap, 6), adjusted_gap_region = signif(adjusted_gap_region, 6),
                    within_hospital_gap = signif(within_hospital_gap, 6)),
          file.path(tab_dir, "model_race_gap_within_between.csv"), row.names = FALSE)
cat("\nRace/ethnicity gaps vs Non-Hispanic White (raw / +controls & region / within hospital):\n"); print(gaps, row.names = FALSE)

# ---- LPM classification performance (all rows, in-sample) -------------------
y <- d$major_extreme_severity
prev <- mean(y)
auc <- function(score, y) { r <- rank(score); n1 <- as.numeric(sum(y)); n0 <- length(y) - n1; (sum(r[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0) }
class_metrics <- function(m, name) {
  p <- fitted(m)
  do.call(rbind, lapply(c(`0.50` = 0.5, prevalence = prev), function(cut) {
    pred <- as.integer(p >= cut)
    tp <- sum(pred == 1 & y == 1); fp <- sum(pred == 1 & y == 0)
    fn <- sum(pred == 0 & y == 1); tn <- sum(pred == 0 & y == 0)
    data.frame(model = name, cutoff = round(cut, 4), TP = tp, FP = fp, FN = fn, TN = tn,
               accuracy = (tp + tn) / length(y), recall = tp / (tp + fn),
               precision = if (tp + fp > 0) tp / (tp + fp) else NA, specificity = tn / (tn + fp),
               predicted_positive_share = mean(pred), auc = auc(p, y),
               fitted_below_0 = sum(p < 0), fitted_above_1 = sum(p > 1), min_fitted = min(p), max_fitted = max(p))
  }))
}
cls <- rbind(class_metrics(models$M2a_lpm_severity, "M2a_lpm_severity"),
             class_metrics(models$M2b_lpm_severity_facility, "M2b_lpm_severity_facility"))
cls_r <- cls; cls_r[, c("accuracy", "recall", "precision", "specificity", "predicted_positive_share", "auc", "min_fitted", "max_fitted")] <-
  round(cls_r[, c("accuracy", "recall", "precision", "specificity", "predicted_positive_share", "auc", "min_fitted", "max_fitted")], 4)
write.csv(cls_r, file.path(tab_dir, "model_lpm_classification.csv"), row.names = FALSE)
cat("\nLPM classification (in-sample, all rows):\n"); print(cls_r[, 1:12], row.names = FALSE)

# ---- Residual and influence diagnostics (Model 1a) ---------------------------
m1 <- models$M1a_ols_charges
res <- residuals(m1); cd <- cooks.distance(m1); hv <- hatvalues(m1); rs <- rstandard(m1)
big <- d$total_charges > 5e5
diag_summary <- data.frame(
  metric = c("Residual mean", "Residual SD", "Residual skewness", "Max |standardized residual|",
             "Standardized residuals beyond +/-3 (count)", "Cook's distance > 4/n (count)",
             "Max Cook's distance", "Max leverage", "Deliveries with charges > $500k",
             "> $500k: mean residual ($)", "> $500k: share of residual sum of squares (%)",
             "> $500k: count with Cook's distance > 4/n", "> $500k: max Cook's distance",
             "> $500k: share of all deliveries (%)"),
  value = c(mean(res), sd(res), mean(((res - mean(res)) / sd(res))^3), max(abs(rs)),
            sum(abs(rs) > 3), sum(cd > 4 / N), max(cd), max(hv), sum(big),
            mean(res[big]), 100 * sum(res[big]^2) / sum(res^2), sum(cd[big] > 4 / N), max(cd[big]),
            100 * mean(big)))
diag_summary$value <- signif(diag_summary$value, 6)
write.csv(diag_summary, file.path(tab_dir, "model_m1a_diagnostics_summary.csv"), row.names = FALSE)
cat("\nModel 1a diagnostics:\n"); print(diag_summary, row.names = FALSE)

top_inf <- order(cd, decreasing = TRUE)[1:25]
write.csv(data.frame(rank = 1:25, row = top_inf, facility_id = d$facility_id[top_inf], region = d$region[top_inf],
                     race_ethnicity = d$race_ethnicity[top_inf], payer = d$payer[top_inf],
                     total_charges = d$total_charges[top_inf], fitted = round(fitted(m1)[top_inf], 2),
                     residual = round(res[top_inf], 2), std_residual = round(rs[top_inf], 3),
                     cooks_distance = signif(cd[top_inf], 4), leverage = signif(hv[top_inf], 4),
                     over_500k = big[top_inf]),
          file.path(tab_dir, "model_m1a_top25_influential.csv"), row.names = FALSE)
write.csv(data.frame(row = which(big), facility_id = d$facility_id[big], region = d$region[big],
                     race_ethnicity = d$race_ethnicity[big], payer = d$payer[big], los_days = d$los_days[big],
                     severity_level = d$severity_level[big], delivery_method = d$delivery_method[big],
                     total_charges = d$total_charges[big], fitted = round(fitted(m1)[big], 2),
                     residual = round(res[big], 2), std_residual = round(rs[big], 3),
                     cooks_distance = signif(cd[big], 4))[order(-d$total_charges[big]), ],
          file.path(tab_dir, "model_m1a_charges_over_500k.csv"), row.names = FALSE)

# ---- Sensitivity checks (NOT the required models; notes only) ----------------
m_no_big <- lm(as.formula(paste("total_charges ~", base_rhs)), data = d[!big, ])
m_log    <- lm(as.formula(paste("log(total_charges) ~", base_rhs)), data = d)
key <- c(re_terms, "payerMedicaid")
sens <- data.frame(term = key,
  M1a_all_rows = coef(m1)[key], M1a_without_62_over_500k = coef(m_no_big)[key],
  log_model_pct_effect = 100 * (exp(coef(m_log)[key]) - 1), row.names = NULL)
sens <- rbind(sens, data.frame(term = "R-squared", M1a_all_rows = summary(m1)$r.squared,
  M1a_without_62_over_500k = summary(m_no_big)$r.squared, log_model_pct_effect = summary(m_log)$r.squared))
sens[, -1] <- signif(sens[, -1], 5)
write.csv(sens, file.path(tab_dir, "model_sensitivity.csv"), row.names = FALSE)
cat("\nSensitivity (notes only):\n"); print(sens, row.names = FALSE)

# ---- Diagnostic and coefficient plots --------------------------------------
BLUE <- "#257de0"; ORANGE <- "#f47230"; INK <- "#191919"; INK2 <- "#666666"
caption_txt <- paste0("Source: NYSDOH SPARCS De-Identified Hospital Inpatient Discharges, 2022 (Health Data NY, 5dtw-tffi).\n",
                      "Deliveries = APR DRG 539, 540, 541, 542, 560; N = ", comma(N), ". All rows, in-sample.")
theme_report <- function() theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold", colour = INK, size = 13), plot.subtitle = element_text(colour = INK2),
        plot.caption = element_text(colour = INK2, size = 7.5, hjust = 0), plot.caption.position = "plot",
        plot.title.position = "plot", axis.title = element_text(colour = INK2), panel.grid.minor = element_blank(),
        strip.text = element_text(face = "bold", colour = INK, hjust = 0), legend.position = "top", legend.justification = "left")
wrap <- function(x, w) paste(strwrap(x, w), collapse = "\n")
save_fig <- function(p, name, w = 8, h = 5) {
  p$labels$subtitle <- wrap(p$labels$subtitle, round(w * 12)); p$labels$title <- wrap(p$labels$title, round(w * 9))
  ggsave(file.path(fig_dir, name), p, width = w, height = h, dpi = 300, bg = "white"); cat("Saved", name, "\n")
}
dd <- data.frame(fitted = fitted(m1), resid = res, cd = cd, big = big, idx = seq_len(N))

g1 <- ggplot(dd, aes(fitted, resid)) +
  geom_bin2d(bins = 90) + scale_fill_gradient(low = "#cce3fd", high = "#0e3d7e", trans = "log10", labels = comma, name = "Deliveries") +
  geom_hline(yintercept = 0, colour = ORANGE, linewidth = 0.5) +
  scale_x_continuous(labels = label_dollar(scale = 1e-3, suffix = "k")) +
  scale_y_continuous(labels = label_dollar(scale = 1e-3, suffix = "k")) +
  coord_cartesian(ylim = c(-75000, 250000)) +
  labs(title = "Model 1a residuals fan out as fitted charges rise",
       subtitle = sprintf("Residuals vs fitted values, OLS on raw total charges. Y-axis cut at +$250k; %d residuals lie above it (max %s).",
                          sum(res > 250000), dollar(max(res))),
       x = "Fitted total charges", y = "Residual", caption = caption_txt) + theme_report() +
  theme(legend.position = "right")
save_fig(g1, "fig10_m1a_residuals_vs_fitted.png")

set.seed(2022); qs <- sample(N, 20000)
g2 <- ggplot(data.frame(r = rstandard(m1)[qs]), aes(sample = r)) +
  stat_qq(colour = BLUE, size = 0.6, alpha = 0.5) + stat_qq_line(colour = ORANGE, linewidth = 0.6) +
  labs(title = "Model 1a residuals have a long right tail, far from normal",
       subtitle = "Normal Q-Q plot of standardized residuals (random sample of 20,000 deliveries, seed 2022)",
       x = "Theoretical normal quantile", y = "Standardized residual", caption = caption_txt) + theme_report()
save_fig(g2, "fig11_m1a_qq_plot.png")

g3 <- ggplot(dd, aes(idx, cd)) +
  geom_point(data = subset(dd, !big), colour = "#9dc8f7", size = 0.4) +
  geom_point(data = subset(dd, big), colour = ORANGE, size = 1.8) +
  geom_hline(yintercept = 4 / N, linetype = "dashed", colour = INK2) +
  scale_y_log10(labels = label_scientific()) +
  labs(title = sprintf("The %d deliveries over $500k include the most influential points in Model 1a", sum(big)),
       subtitle = sprintf("Cook's distance by row (log scale); orange = charges over $500k; dashed line = 4/n. They are %.2f%% of deliveries but %.1f%% of the residual sum of squares.",
                          100 * mean(big), 100 * sum(res[big]^2) / sum(res^2)),
       x = "Row in processed file", y = "Cook's distance (log scale)", caption = caption_txt) + theme_report()
save_fig(g3, "fig12_m1a_cooks_distance.png")

lp <- data.frame(p = fitted(models$M2a_lpm_severity), y = factor(ifelse(y == 1, "Major/Extreme", "Minor/Moderate"),
                                                                 levels = c("Minor/Moderate", "Major/Extreme")))
g4 <- ggplot(lp, aes(p, after_stat(density), fill = y)) +
  geom_histogram(binwidth = 0.01, position = "identity", alpha = 0.55, colour = NA) +
  geom_vline(xintercept = prev, linetype = "dashed", colour = INK) +
  geom_vline(xintercept = 0.5, linetype = "dotted", colour = INK) +
  annotate("text", x = prev, y = Inf, vjust = 1.5, hjust = -0.05, size = 3, label = sprintf("Prevalence cutoff %.3f", prev)) +
  annotate("text", x = 0.5, y = Inf, vjust = 1.5, hjust = 1.05, size = 3, label = "0.50 cutoff") +
  scale_fill_manual(values = c(`Minor/Moderate` = BLUE, `Major/Extreme` = ORANGE), name = NULL) +
  labs(title = "Model 2a's predicted probabilities overlap heavily between outcomes",
       subtitle = sprintf("Distribution of LPM fitted probabilities by actual severity; max fitted = %.3f, and %d of %s deliveries reach the 0.50 cutoff",
                         max(lp$p), sum(lp$p >= 0.5), comma(N)),
       x = "Fitted probability of Major/Extreme severity", y = "Density", caption = caption_txt) + theme_report()
save_fig(g4, "fig13_m2a_fitted_probabilities.png")

# Coefficient plot: race/ethnicity and payer, base vs facility FE, both outcomes
cp <- subset(coefs, grepl("^(race_ethnicity|payer)", term))
cp$outcome <- ifelse(grepl("^M1", cp$model), "Model 1: total charges ($)", "Model 2: Major/Extreme probability (pp)")
cp$spec <- ifelse(grepl("facility", cp$model), "With facility fixed effects", "With region (no facility FE)")
scale_k <- ifelse(grepl("^M1", cp$model), 1, 100)
cp$est <- cp$estimate * scale_k; cp$lo <- (cp$estimate - 1.96 * cp$se_cluster_facility) * scale_k
cp$hi <- (cp$estimate + 1.96 * cp$se_cluster_facility) * scale_k
cp$label <- sub("^race_ethnicity", "Race: ", sub("^payer", "Payer: ", cp$term))
cp$label <- factor(cp$label, levels = rev(unique(cp$label)))
g5 <- ggplot(cp, aes(est, label, colour = spec)) +
  geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0, linewidth = 0.6, position = position_dodge(width = 0.6)) +
  geom_point(size = 2.2, position = position_dodge(width = 0.6)) +
  facet_wrap(~outcome, scales = "free_x") +
  scale_colour_manual(values = c(`With region (no facility FE)` = BLUE, `With facility fixed effects` = ORANGE), name = NULL) +
  labs(title = "The Black-White gaps in charges and severity mostly persist within the same hospital",
       subtitle = "Coefficients vs. Non-Hispanic White and vs. Private payer, with 95% CIs from facility-clustered standard errors",
       x = "Coefficient (charges in $; severity in percentage points)", y = NULL, caption = caption_txt) +
  theme_report()
save_fig(g5, "fig14_model_coefficients_race_payer.png", w = 10, h = 5.5)

# ---- Prescriptive allocation summary ($10M) ----------------------------------
# Predicted Major/Extreme volume = sum of Model 2a fitted probabilities, clipped
# to [0, 1]. Priority facility = Medicaid share >= 50% AND women-of-color share
# >= 50% (Hispanic, NH Black or NH Other/Multi among deliveries with known
# race/ethnicity). Redacted deliveries (no facility/region) cannot be funded.
budget <- 10e6; min_priority <- 0.60
d$p_hat <- pmin(pmax(fitted(models$M2a_lpm_severity), 0), 1)
f <- subset(d, facility_id != "Redacted")
woc <- f$race_ethnicity %in% c("Hispanic (any race)", "Non-Hispanic Black", "Non-Hispanic Other/Multi")
known <- f$race_ethnicity != "Unknown ethnicity"
fac <- data.frame(
  facility_id = levels(droplevels(f$facility_id)))
fac$facility_name <- tapply(f$facility_name, droplevels(f$facility_id), `[`, 1)[fac$facility_id]
# Region = the facility's majority region. One facility (001630, Long Island Jewish
# Medical Center) has 7,230 deliveries coded New York City and 15 coded Long Island.
fac$region <- as.character(tapply(as.character(f$region), droplevels(f$facility_id),
                                   function(r) names(which.max(table(r))))[fac$facility_id])
fac$regions_in_data <- as.integer(tapply(as.character(f$region), droplevels(f$facility_id),
                                         function(r) length(unique(r)))[fac$facility_id])
fac$deliveries <- as.integer(table(droplevels(f$facility_id))[fac$facility_id])
fac$medicaid_share <- tapply(f$payer == "Medicaid", droplevels(f$facility_id), mean)[fac$facility_id]
fac$woc_share <- tapply(woc[known], droplevels(f$facility_id)[known], mean)[fac$facility_id]
fac$woc_share[is.na(fac$woc_share)] <- 0
fac$observed_major_extreme <- tapply(f$major_extreme_severity, droplevels(f$facility_id), sum)[fac$facility_id]
fac$predicted_major_extreme <- tapply(f$p_hat, droplevels(f$facility_id), sum)[fac$facility_id]
fac$priority <- fac$medicaid_share >= 0.5 & fac$woc_share >= 0.5
w <- fac$predicted_major_extreme
fac$alloc_proportional <- budget * w / sum(w)
prop_priority_share <- sum(fac$alloc_proportional[fac$priority]) / budget
if (prop_priority_share >= min_priority) {
  fac$alloc_constrained <- fac$alloc_proportional
} else {
  fac$alloc_constrained <- ifelse(fac$priority,
    min_priority * budget * w / sum(w[fac$priority]),
    (1 - min_priority) * budget * w / sum(w[!fac$priority]))
}
stopifnot(abs(sum(fac$alloc_constrained) - budget) < 1e-6,
          sum(fac$alloc_constrained[fac$priority]) / budget >= min_priority - 1e-9)
fac_out <- fac[order(-fac$alloc_constrained), ]
num <- sapply(fac_out, is.numeric); fac_out[num] <- lapply(fac_out[num], function(x) round(x, 4))
write.csv(fac_out, file.path(tab_dir, "prescriptive_facility_allocation.csv"), row.names = FALSE)

reg <- do.call(rbind, lapply(split(fac, fac$region), function(r) data.frame(
  region = ifelse(r$region[1] == "Capital/Adirond", "Capital/Adirondack", r$region[1]),
  facilities = nrow(r), priority_facilities = sum(r$priority), deliveries = sum(r$deliveries),
  observed_major_extreme = sum(r$observed_major_extreme), predicted_major_extreme = sum(r$predicted_major_extreme),
  medicaid_share_pct = 100 * weighted.mean(r$medicaid_share, r$deliveries),
  alloc_proportional = sum(r$alloc_proportional), alloc_constrained = sum(r$alloc_constrained),
  alloc_to_priority = sum(r$alloc_constrained[r$priority]))))
reg$share_of_budget_pct <- 100 * reg$alloc_constrained / budget
reg$dollars_per_predicted_case <- reg$alloc_constrained / reg$predicted_major_extreme
reg <- reg[order(-reg$alloc_constrained), ]
tot <- data.frame(region = "Total", facilities = sum(reg$facilities), priority_facilities = sum(reg$priority_facilities),
  deliveries = sum(reg$deliveries), observed_major_extreme = sum(reg$observed_major_extreme),
  predicted_major_extreme = sum(reg$predicted_major_extreme),
  medicaid_share_pct = 100 * sum(fac$medicaid_share * fac$deliveries) / sum(fac$deliveries),
  alloc_proportional = sum(reg$alloc_proportional), alloc_constrained = sum(reg$alloc_constrained),
  alloc_to_priority = sum(reg$alloc_to_priority), share_of_budget_pct = 100,
  dollars_per_predicted_case = budget / sum(reg$predicted_major_extreme))
reg <- rbind(reg, tot)
num <- sapply(reg, is.numeric); reg[num] <- lapply(reg[num], function(x) round(x, 2))
write.csv(reg, file.path(tab_dir, "prescriptive_region_allocation.csv"), row.names = FALSE)
cat(sprintf("\nPriority facilities: %d of %d; proportional allocation gives them %.1f%% of funds; constrained gives %.1f%%\n",
            sum(fac$priority), nrow(fac), 100 * prop_priority_share,
            100 * sum(fac$alloc_constrained[fac$priority]) / budget))
print(reg, row.names = FALSE)
cat("\nModels complete.\n")
