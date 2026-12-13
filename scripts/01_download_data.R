# 01_download_data.R
# Downloads NY SPARCS Hospital Inpatient Discharges (De-Identified) 2022
# (Socrata dataset 5dtw-tffi, Health Data NY), restricted to MDC 14
# "Pregnancy, Childbirth and the Puerperium", and saves it unmodified to
# data/raw/ny_sparcs_2022_maternal.csv. Writes a metadata JSON alongside it.
#
# Run from the repository root:  Rscript scripts/01_download_data.R
# Requires: curl, digest, jsonlite

suppressPackageStartupMessages({
  library(curl)
  library(digest)
  library(jsonlite)
})

out_csv  <- "data/raw/ny_sparcs_2022_maternal.csv"
out_meta <- "data/raw/ny_sparcs_2022_maternal_metadata.json"

if (file.exists(out_csv)) {
  stop("Raw file already exists; raw data is never overwritten. ",
       "Delete it by hand first if a fresh download is really intended.")
}

base_url <- "https://health.data.ny.gov/resource/5dtw-tffi.csv"
params <- list(
  "$where" = "apr_mdc_code='14'",   # = 'PREGNANCY, CHILDBIRTH AND THE PUERPERIUM'
  "$order" = ":id",                 # stable row order
  "$limit" = "1000000"              # above the ~221k matching rows: one request
)
query   <- paste(names(params), vapply(params, curl_escape, ""), sep = "=", collapse = "&")
api_url <- paste0(base_url, "?", query)

dir.create(dirname(out_csv), recursive = TRUE, showWarnings = FALSE)
message("Downloading: ", api_url)
started <- Sys.time()
curl_download(api_url, out_csv, quiet = TRUE)
finished <- Sys.time()

# Count rows/columns without altering the file
hdr  <- read.csv(out_csv, nrows = 1, check.names = FALSE)
nrow_data <- length(readLines(out_csv, warn = FALSE)) - 1L  # minus header
# (embedded newlines are not expected in this dataset; checked in 02_inspect)

meta <- list(
  dataset          = "Hospital Inpatient Discharges (SPARCS De-Identified): 2022",
  dataset_id       = "5dtw-tffi",
  publisher        = "New York State Department of Health, Health Data NY",
  filter           = "apr_mdc_code = '14' (Pregnancy, Childbirth and the Puerperium)",
  api_url          = api_url,
  download_started_utc  = format(started,  "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
  download_finished_utc = format(finished, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
  file             = out_csv,
  file_size_bytes  = file.size(out_csv),
  file_size_mb     = round(file.size(out_csv) / 1024^2, 2),
  sha256           = digest(out_csv, algo = "sha256", file = TRUE),
  rows             = nrow_data,
  columns          = ncol(hdr),
  r_version        = R.version.string
)
write_json(meta, out_meta, auto_unbox = TRUE, pretty = TRUE)
Sys.chmod(out_csv, mode = "0444")  # read-only: raw data is never edited

str(meta)
if (meta$file_size_mb > 50) {
  message("NOTE: file exceeds 50 MB; it is listed in .gitignore and is ",
          "reproduced by running this script.")
}
