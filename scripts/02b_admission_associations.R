# 02b_admission_associations.R
# Read-only: associations between admission-time categorical predictors and
# the two targets, on the delivery subset (APR DRG 539, 540, 541, 542, 560), held
# in memory only. Nothing is written to data/. Results go to output/tables/.
# Also counts the rows each cleaning-plan item would affect (no changes made).
#
# Run from the repository root:  Rscript scripts/02b_admission_associations.R

raw <- read.csv("data/raw/ny_sparcs_2022_maternal.csv", colClasses = "character",
                na.strings = "", check.names = FALSE)
out_dir <- "output/tables"
to_num <- function(x) suppressWarnings(as.numeric(gsub(",", "", sub(" \\+$", "", x))))

d <- raw[raw$apr_drg_code %in% c("539", "540", "541", "542", "560"), ]
d$charges <- to_num(d$total_charges)
d$major_extreme <- as.integer(d$apr_severity_of_illness %in% c("Major", "Extreme"))

# Provisional combined race/ethnicity (definition is cleaning-plan item 9)
d$race_ethnicity <- with(d, ifelse(ethnicity == "Spanish/Hispanic", "Hispanic (any race)",
                    ifelse(ethnicity == "Unknown", "Unknown ethnicity",
                    ifelse(ethnicity == "Multi-ethnic", "Multi-ethnic",
                    ifelse(race == "White", "Non-Hispanic White",
                    ifelse(race == "Black/African American", "Non-Hispanic Black",
                           "Non-Hispanic Other/Multi-racial"))))))

predictors <- c("race_ethnicity", "race", "ethnicity", "payment_typology_1",
                "type_of_admission", "age_group", "hospital_service_area",
                "emergency_department_indicator", "permanent_facility_id")

cramers_v <- function(x, y) {
  tab <- table(x, y)
  tab <- tab[rowSums(tab) > 0, colSums(tab) > 0, drop = FALSE]
  chi <- suppressWarnings(chisq.test(tab, correct = FALSE)$statistic)
  as.numeric(sqrt(chi / (sum(tab) * (min(dim(tab)) - 1))))
}
eta_sq <- function(y, g) {   # share of variance in y explained by group means
  ok <- !is.na(y) & !is.na(g); y <- y[ok]; g <- g[ok]
  m <- ave(y, g)
  sum((m - mean(y))^2) / sum((y - mean(y))^2)
}

summary_rows <- list(); group_rows <- list()
for (p in predictors) {
  g <- ifelse(is.na(d[[p]]), "(missing)", d[[p]])
  gm  <- tapply(d$charges, g, mean)
  gr  <- tapply(d$major_extreme, g, mean)
  gn  <- table(g)
  big <- names(gn)[gn >= 100]      # ignore tiny groups when reporting the range
  summary_rows[[p]] <- data.frame(
    predictor = p, levels = length(gn),
    eta_sq_charges = round(eta_sq(d$charges, g), 4),
    charge_mean_min = round(min(gm[big])), charge_mean_max = round(max(gm[big])),
    charge_gap = round(max(gm[big]) - min(gm[big])),
    cramers_v_severity = round(cramers_v(g, d$major_extreme), 4),
    sev_rate_min = round(min(gr[big]), 4), sev_rate_max = round(max(gr[big]), 4))
  if (p != "permanent_facility_id")
    group_rows[[p]] <- data.frame(predictor = p, level = names(gn), n = as.integer(gn),
                                  mean_charges = round(as.numeric(gm[names(gn)])),
                                  major_extreme_rate = round(as.numeric(gr[names(gn)]), 4))
}
assoc  <- do.call(rbind, summary_rows); rownames(assoc) <- NULL
groups <- do.call(rbind, group_rows);   rownames(groups) <- NULL
write.csv(assoc,  file.path(out_dir, "delivery_admission_associations.csv"), row.names = FALSE)
write.csv(groups, file.path(out_dir, "delivery_group_means.csv"), row.names = FALSE)
cat("Delivery rows:", nrow(d), "\n\n"); print(assoc, row.names = FALSE)
cat("\n"); print(groups, row.names = FALSE)

# ---- counts for the cleaning plan (nothing is changed) ----------------------
cat("\n--- Cleaning-plan counts (delivery subset unless stated) ---\n")
cat("Non-delivery rows in raw file:", nrow(raw) - nrow(d), "\n")
cat("Exact duplicate rows, raw / delivery:", sum(duplicated(raw)), "/", sum(duplicated(d[names(raw)])), "\n")
cat("Gender:\n"); print(table(d$gender))
cat("LOS '120 +', raw / delivery:", sum(raw$length_of_stay == "120 +"), "/", sum(d$length_of_stay == "120 +"), "\n")
los <- to_num(d$length_of_stay); cat("Delivery LOS > 30:", sum(los > 30), " max:", max(los), "\n")
cat("Charges with comma, delivery:", sum(grepl(",", d$total_charges)), "\n")
cat("Charges summary:\n"); print(summary(d$charges))
cat("Charges > $500k:", sum(d$charges > 5e5), "\n")
cat("Missing region/county/facility ID, delivery:", sum(is.na(d$hospital_service_area)), "\n")
cat("Missing zip3 / 'OOS', delivery:", sum(is.na(d$zip_code_3_digits)), "/", sum(d$zip_code_3_digits %in% "OOS"), "\n")
cat("Missing severity, delivery:", sum(is.na(d$apr_severity_of_illness)), "\n")
cat("Severity:\n"); print(table(d$apr_severity_of_illness))
cat("Admission type:\n"); print(table(d$type_of_admission))
cat("Age group:\n"); print(table(d$age_group))
cat("Race x ethnicity combined:\n"); print(table(d$race_ethnicity))
cat("Payer:\n"); print(table(d$payment_typology_1))
