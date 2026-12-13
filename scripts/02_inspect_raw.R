# 02_inspect_raw.R
# Read-only inspection of data/raw/ny_sparcs_2022_maternal.csv.
# Nothing in data/raw/ is written. Parsing (e.g. removing thousands separators
# from charges) happens in memory only, for profiling. Results go to
# output/tables/.
#
# Run from the repository root:  Rscript scripts/02_inspect_raw.R

raw_csv <- "data/raw/ny_sparcs_2022_maternal.csv"
out_dir <- "output/tables"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Read every column as text so the profile reflects the file as stored
raw <- read.csv(raw_csv, colClasses = "character", na.strings = "",
                check.names = FALSE)
cat("Rows:", nrow(raw), " Columns:", ncol(raw), "\n\n")

# ---- (b) column profile ------------------------------------------------------
num_pattern <- "^-?[0-9][0-9,]*(\\.[0-9]+)?$"
infer_type <- function(x) {
  v <- x[!is.na(x)]
  if (!length(v)) return("empty")
  if (all(grepl("^-?[0-9]+$", v))) return("integer")
  if (all(grepl(num_pattern, v))) return("numeric")
  share_num <- mean(grepl(num_pattern, v))
  if (share_num > 0.99) return(sprintf("mostly numeric (%.3f%% non-numeric)", 100 * (1 - share_num)))
  "character"
}
profile <- data.frame(
  column        = names(raw),
  inferred_type = vapply(raw, infer_type, ""),
  missing_n     = vapply(raw, function(x) sum(is.na(x)), 0L),
  missing_share = round(vapply(raw, function(x) mean(is.na(x)), 0), 4),
  distinct_n    = vapply(raw, function(x) length(unique(x[!is.na(x)])), 0L),
  example_values = vapply(raw, function(x) {
    t <- sort(table(x), decreasing = TRUE)
    paste(head(names(t), 4), collapse = " | ")
  }, ""),
  row.names = NULL
)
write.csv(profile, file.path(out_dir, "raw_column_profile.csv"), row.names = FALSE)
print(profile[, 1:5], row.names = FALSE)

# Non-numeric values in mostly-numeric columns (e.g. "120 +" length of stay)
for (col in profile$column[grepl("^mostly", profile$inferred_type)]) {
  bad <- raw[[col]][!is.na(raw[[col]]) & !grepl(num_pattern, raw[[col]])]
  cat("\nNon-numeric values in", col, ":", paste(unique(bad), collapse = ", "),
      "(n =", length(bad), ")\n")
}

# ---- in-memory numeric versions (raw file untouched) -------------------------
to_num <- function(x) suppressWarnings(as.numeric(gsub(",", "", sub(" \\+$", "", x))))
num_cols <- profile$column[profile$inferred_type %in% c("integer", "numeric") |
                           grepl("^mostly", profile$inferred_type)]
num <- as.data.frame(lapply(raw[num_cols], to_num), check.names = FALSE)

# Binary target: 1 = Major/Extreme, 0 = Minor/Moderate
sev <- raw$apr_severity_of_illness
num$major_extreme_severity <- ifelse(sev %in% c("Major", "Extreme"), 1,
                              ifelse(sev %in% c("Minor", "Moderate"), 0, NA))
cat("\nSeverity of illness counts:\n"); print(table(sev, useNA = "ifany"))
cat("Major/Extreme share:", round(mean(num$major_extreme_severity, na.rm = TRUE), 4), "\n")

# Drop constant columns (zero variance gives undefined correlations)
const <- names(num)[vapply(num, function(x) length(unique(na.omit(x))) <= 1, TRUE)]
if (length(const)) cat("\nConstant numeric columns left out of correlations:",
                       paste(const, collapse = ", "), "\n")
num <- num[setdiff(names(num), const)]

# ---- (c) correlation matrix --------------------------------------------------
cm <- cor(num, use = "pairwise.complete.obs")
write.csv(round(cm, 4), file.path(out_dir, "raw_correlation_matrix.csv"))
cat("\nCorrelation matrix (Pearson, pairwise complete):\n"); print(round(cm, 3))

top5 <- function(target) {
  r <- cm[target, setdiff(colnames(cm), target)]
  r <- r[order(-abs(r))][1:5]
  data.frame(target = target, variable = names(r), r = round(r, 4), row.names = NULL)
}
tops <- rbind(top5("total_charges"), top5("major_extreme_severity"))
write.csv(tops, file.path(out_dir, "raw_top5_correlations.csv"), row.names = FALSE)
cat("\nTop 5 correlations by absolute value:\n"); print(tops, row.names = FALSE)

# ---- extra evidence for the viability scorecard ------------------------------
cat("\nDuplicate rows (all columns identical):", sum(duplicated(raw)), "\n")
drg <- sort(table(raw$apr_drg_description), decreasing = TRUE)
cat("\nAPR DRG within MDC 14:\n"); print(drg)
delivery_drgs <- c("540", "541", "542", "560")  # cesarean and vaginal delivery DRGs
cat("Delivery discharges (APR DRG 540/541/542/560):",
    sum(raw$apr_drg_code %in% delivery_drgs), "\n")
cat("\nFacilities:", length(unique(raw$permanent_facility_id)),
    " Hospital service areas:", length(unique(raw$hospital_service_area)), "\n")
for (v in c("race", "ethnicity", "payment_typology_1", "hospital_service_area",
            "type_of_admission", "gender", "age_group")) {
  cat("\n", v, ":\n", sep = ""); print(sort(table(raw[[v]], useNA = "ifany"), decreasing = TRUE))
}
ch <- to_num(raw$total_charges)
cat("\nTotal charges summary:\n"); print(summary(ch))
cat("Length of stay summary:\n"); print(summary(to_num(raw$length_of_stay)))
