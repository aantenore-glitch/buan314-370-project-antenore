# 03_wrangle_data.R
# Applies the approved cleaning plan (documentation/wrangling_log.md, items
# 1a-15a, approved 2026-12-13; item 1a scope widened to add APR DRG 539 on
# 2026-12-13) to the raw SPARCS 2022 MDC 14 file and writes
# data/processed/ny_sparcs_2022_deliveries_clean.csv.
#
# The raw file is only read, never written. Every check stops the script if
# it fails; results are saved to output/tables/wrangle_checks.csv.
#
# Run from the repository root:  Rscript scripts/03_wrangle_data.R
# Requires: digest

suppressPackageStartupMessages(library(digest))

raw_csv   <- "data/raw/ny_sparcs_2022_maternal.csv"
out_csv   <- "data/processed/ny_sparcs_2022_deliveries_clean.csv"
check_csv <- "output/tables/wrangle_checks.csv"
prof_csv  <- "output/tables/processed_column_profile.csv"
raw_sha256_expected <- "c8c89044d594b67bad61d97215b39df91bf41ebe3e70ff14ed91db4965f339fd"

checks <- data.frame(check = character(), expected = character(),
                     observed = character(), result = character())
check <- function(name, expected, observed) {
  ok <- isTRUE(all.equal(expected, observed, check.attributes = FALSE))
  checks[nrow(checks) + 1, ] <<- list(name, paste(expected, collapse = "; "),
                                      paste(observed, collapse = "; "),
                                      if (ok) "PASS" else "FAIL")
  if (!ok) stop("Check failed: ", name, " (expected ", paste(expected, collapse = "; "),
                ", observed ", paste(observed, collapse = "; "), ")")
}

# ---- 0. Read raw file (all text, as stored) ---------------------------------
sha_before <- digest(raw_csv, algo = "sha256", file = TRUE)
check("Raw file SHA-256 matches data_provenance.md", raw_sha256_expected, sha_before)
raw <- read.csv(raw_csv, colClasses = "character", na.strings = "", check.names = FALSE)
check("Raw rows", 221014L, nrow(raw))
check("Raw columns", 33L, ncol(raw))
d <- raw

# ---- 1a. Keep delivery DRGs only ---------------------------------------------
delivery_drgs <- c("539", "540", "541", "542", "560")
d <- d[d$apr_drg_code %in% delivery_drgs, ]
check("1a Rows after delivery filter", 197979L, nrow(d))
check("1a Non-delivery rows removed", 23035L, nrow(raw) - nrow(d))

# ---- 2a. Keep exact duplicates (count only) ----------------------------------
check("2a Exact duplicate delivery rows kept", 7L, sum(duplicated(d)))

# ---- 3a. Keep non-female rows; gender column dropped in step 15 --------------
check("3a Non-female delivery rows kept (M, U)", c(35L, 9L),
      c(sum(d$gender == "M"), sum(d$gender == "U")))

# ---- 4a. Length of stay: "120 +" -> 120, integer -----------------------------
check("4a LOS values '120 +' recoded", 2L, sum(d$length_of_stay == "120 +"))
d$los_days <- as.integer(sub(" \\+$", "", d$length_of_stay))
check("4a LOS NA after conversion", 0L, sum(is.na(d$los_days)))

# ---- 5a. Charges and costs: strip commas, convert ----------------------------
d$total_charges_num <- as.numeric(gsub(",", "", d$total_charges))
d$total_costs_num   <- as.numeric(gsub(",", "", d$total_costs))
check("5a Charges/costs NA after conversion", c(0L, 0L),
      c(sum(is.na(d$total_charges_num)), sum(is.na(d$total_costs_num))))
check("5a Charges values with commas parsed", 197970L, sum(grepl(",", d$total_charges)))

# ---- 6a. Keep extreme charges (count only) -----------------------------------
check("6a Deliveries with charges > $500,000 kept", 62L, sum(d$total_charges_num > 5e5))

# ---- 7a / 8a. Empty and constant columns (dropped in step 15) ----------------
check("7a birth_weight entirely empty", 0L, sum(!is.na(d$birth_weight)))
check("8a Constant columns (year, MDC code, MDC description) have one value",
      c(1L, 1L, 1L), c(length(unique(d$discharge_year)), length(unique(d$apr_mdc_code)),
                       length(unique(d$apr_mdc_description))))

# ---- 9a. Combined race/ethnicity ---------------------------------------------
d$race_ethnicity <- with(d,
  ifelse(ethnicity == "Spanish/Hispanic", "Hispanic (any race)",
  ifelse(ethnicity == "Unknown", "Unknown ethnicity",
  ifelse(ethnicity == "Multi-ethnic", "Non-Hispanic Other/Multi",
  ifelse(race == "White", "Non-Hispanic White",
  ifelse(race == "Black/African American", "Non-Hispanic Black",
         "Non-Hispanic Other/Multi"))))))
re_levels <- c("Hispanic (any race)", "Non-Hispanic White", "Non-Hispanic Black",
               "Non-Hispanic Other/Multi", "Unknown ethnicity")
check("9a race_ethnicity counts (Hisp, NHW, NHB, NH Other/Multi, Unknown)",
      c(39656L, 86041L, 21163L, 29766L, 21353L),
      as.integer(table(factor(d$race_ethnicity, levels = re_levels))))

# ---- 10a. Binary target from severity label, checked against code ------------
check("10a Severity label missing", 0L, sum(is.na(d$apr_severity_of_illness)))
d$major_extreme_severity <- as.integer(d$apr_severity_of_illness %in% c("Major", "Extreme"))
check("10a Target agrees with severity code >= 3 on every row", 0L,
      sum(d$major_extreme_severity != as.integer(as.integer(d$apr_severity_of_illness_code) >= 3)))
check("10a Target = 1 count", 23590L, sum(d$major_extreme_severity))

# ---- 11a. Redacted facility and geography ------------------------------------
redacted <- is.na(d$permanent_facility_id)
check("11a Redacted rows (facility ID blank)", 348L, sum(redacted))
# In the source, facility_name already reads "Redacted for Confidentiality" on these rows
check("11a Name 'Redacted for Confidentiality' and blank region/county on exactly the same rows",
      c(TRUE, TRUE, TRUE),
      c(identical(redacted, d$facility_name == "Redacted for Confidentiality"),
        identical(redacted, is.na(d$hospital_service_area)),
        identical(redacted, is.na(d$hospital_county))))
for (v in c("permanent_facility_id", "facility_name", "hospital_service_area", "hospital_county"))
  d[[v]][redacted] <- "Redacted"

# ---- 12a. Group sparse categories --------------------------------------------
d$admission_type <- ifelse(d$type_of_admission %in% c("Elective", "Emergency", "Urgent"),
                           d$type_of_admission, "Other or not available")
check("12a Admission rows regrouped to 'Other or not available'", 205L,
      sum(d$admission_type == "Other or not available"))
payer_map <- c("Medicaid" = "Medicaid",
               "Blue Cross/Blue Shield" = "Private", "Private Health Insurance" = "Private",
               "Managed Care, Unspecified" = "Private",
               "Medicare" = "Medicare",
               "Federal/State/Local/VA" = "Other government",
               "Department of Corrections" = "Other government",
               "Self-Pay" = "Self-pay or other", "Miscellaneous/Other" = "Self-pay or other")
check("12a Every payer value is mapped", TRUE, all(d$payment_typology_1 %in% names(payer_map)))
d$payer <- unname(payer_map[d$payment_typology_1])
payer_levels <- c("Medicaid", "Private", "Medicare", "Other government", "Self-pay or other")
check("12a payer counts (Medicaid, Private, Medicare, Other gov, Self-pay/other)",
      c(97022L, 95643L, 1379L, 2247L, 1688L),
      as.integer(table(factor(d$payer, levels = payer_levels))))

# ---- 13a / 14a. Zip and post-admission columns are dropped in step 15 --------

# ---- 15a. Select, rename, type -----------------------------------------------
# Method from the NYSDOH DRG description (539, 540 = Cesarean; 541, 542, 560 = Vaginal)
d$delivery_method <- ifelse(grepl("^CESAREAN", d$apr_drg_description), "Cesarean",
                     ifelse(grepl("^VAGINAL", d$apr_drg_description), "Vaginal", NA))
check("15a Delivery method matches DRG code (539/540 Cesarean; 541/542/560 Vaginal)", TRUE,
      all(d$delivery_method == ifelse(d$apr_drg_code %in% c("539", "540"), "Cesarean", "Vaginal")))
check("15a Delivery method counts (Cesarean, Vaginal)", c(67824L, 130155L),
      c(sum(d$delivery_method == "Cesarean"), sum(d$delivery_method == "Vaginal")))
d$ed_indicator <- as.integer(d$emergency_department_indicator == "Y")
check("15a ED indicator only Y/N", TRUE, all(d$emergency_department_indicator %in% c("Y", "N")))

clean <- data.frame(
  facility_id            = d$permanent_facility_id,
  facility_name          = d$facility_name,
  region                 = d$hospital_service_area,
  county                 = d$hospital_county,
  age_group              = d$age_group,
  race                   = d$race,
  ethnicity              = d$ethnicity,
  race_ethnicity         = d$race_ethnicity,
  payer                  = d$payer,
  payer_detail           = d$payment_typology_1,
  admission_type         = d$admission_type,
  ed_indicator           = d$ed_indicator,
  drg_code               = d$apr_drg_code,
  drg_description        = d$apr_drg_description,
  delivery_method        = d$delivery_method,
  severity_level         = d$apr_severity_of_illness,
  major_extreme_severity = d$major_extreme_severity,
  los_days               = d$los_days,
  total_charges          = d$total_charges_num,
  total_costs            = d$total_costs_num,
  stringsAsFactors = FALSE
)
check("15a Final rows", 197979L, nrow(clean))
check("15a Final columns", 20L, ncol(clean))
check("15a No missing values in any column", 0L, sum(is.na(clean)))
check("15a Facility IDs keep leading zeros (6 characters or 'Redacted')", TRUE,
      all(nchar(clean$facility_id) == 6 | clean$facility_id == "Redacted"))
check("15a Charges sum unchanged by cleaning",
      round(sum(as.numeric(gsub(",", "", raw$total_charges[raw$apr_drg_code %in% delivery_drgs]))), 2),
      round(sum(clean$total_charges), 2))

# ---- Write output and confirm raw file untouched -----------------------------
dir.create(dirname(out_csv), recursive = TRUE, showWarnings = FALSE)
write.csv(clean, out_csv, row.names = FALSE)
reread <- read.csv(out_csv, colClasses = c(facility_id = "character", drg_code = "character"))
check("Output re-reads with same dimensions", c(197979L, 20L), dim(reread))
check("Raw file SHA-256 unchanged after run", raw_sha256_expected,
      digest(raw_csv, algo = "sha256", file = TRUE))

size_mb <- round(file.size(out_csv) / 1024^2, 2)
cat("Wrote", out_csv, ":", nrow(clean), "rows x", ncol(clean), "columns,", size_mb, "MB\n")
cat("Output SHA-256:", digest(out_csv, algo = "sha256", file = TRUE), "\n")
if (size_mb > 50) message("Output exceeds 50 MB: keep it in .gitignore.")

write.csv(checks, check_csv, row.names = FALSE)
cat("\nChecks:", sum(checks$result == "PASS"), "passed of", nrow(checks), "\n")
print(checks[, c("check", "result")], row.names = FALSE)

# ---- Column profile for the codebook -----------------------------------------
profile <- do.call(rbind, lapply(names(clean), function(v) {
  x <- clean[[v]]
  if (is.numeric(x)) {
    summ <- sprintf("min %s; median %s; max %s", format(min(x), big.mark = ",", scientific = FALSE),
                    format(median(x), big.mark = ",", scientific = FALSE),
                    format(max(x), big.mark = ",", scientific = FALSE))
    if (v %in% c("ed_indicator", "major_extreme_severity"))
      summ <- paste0(summ, sprintf("; mean %.4f", mean(x)))
  } else {
    t <- sort(table(x), decreasing = TRUE)
    summ <- paste(sprintf("%s (%s)", names(t)[1:min(5, length(t))],
                          format(as.integer(t)[1:min(5, length(t))], big.mark = ",")), collapse = "; ")
  }
  data.frame(column = v, r_type = class(x)[1], missing = sum(is.na(x)),
             distinct = length(unique(x)), summary = summ)
}))
write.csv(profile, prof_csv, row.names = FALSE)
