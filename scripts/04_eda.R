# 04_eda.R
# Exploratory analysis of the cleaned delivery file (Milestone 4, Part 7).
# Reads data/processed/ny_sparcs_2022_deliveries_clean.csv (read only) and
# writes tables to output/tables/eda_*.csv and 300-dpi PNG charts to
# output/figures/fig0*_*.png.
#
# Run from the repository root:  Rscript scripts/04_eda.R
# Requires: ggplot2, scales, ggrepel

suppressPackageStartupMessages({ library(ggplot2); library(scales); library(ggrepel) })

in_csv  <- "data/processed/ny_sparcs_2022_deliveries_clean.csv"
tab_dir <- "output/tables"; fig_dir <- "output/figures"
dir.create(tab_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)

d <- read.csv(in_csv, colClasses = c(facility_id = "character", drg_code = "character"))
stopifnot(nrow(d) == 197979, ncol(d) == 20, !anyNA(d))
N <- nrow(d)

# ---- Shared style ------------------------------------------------------------
BLUE <- "#257de0"; ORANGE <- "#f47230"; INK <- "#191919"; INK2 <- "#666666"
caption_txt <- paste0("Source: NYSDOH SPARCS De-Identified Hospital Inpatient Discharges, 2022 (Health Data NY, dataset 5dtw-tffi).\n",
                      "Deliveries = APR DRG 539, 540, 541, 542, 560; N = ", comma(N), ".")
wrap <- function(x, width = 95) paste(strwrap(x, width), collapse = "\n")
theme_report <- function() {
  theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", colour = INK, size = 13),
          plot.subtitle = element_text(colour = INK2),
          plot.caption = element_text(colour = INK2, size = 7.5, hjust = 0),
          plot.caption.position = "plot", plot.title.position = "plot",
          axis.title = element_text(colour = INK2), axis.text = element_text(colour = INK),
          panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(colour = "#e6e6e6", linewidth = 0.3),
          strip.text = element_text(face = "bold", colour = INK, hjust = 0),
          legend.position = "top", legend.justification = "left")
}
save_fig <- function(p, name, w = 8, h = 5) {
  width_chars <- round(w * 12)
  if (!is.null(p$labels$subtitle)) p$labels$subtitle <- wrap(p$labels$subtitle, width_chars)
  if (!is.null(p$labels$title)) p$labels$title <- wrap(p$labels$title, round(w * 9))
  ggsave(file.path(fig_dir, name), p, width = w, height = h, dpi = 300, bg = "white")
  cat("Saved", name, "\n")
}

# Fixed level orders (by size, with residual levels last)
d$race_ethnicity <- factor(d$race_ethnicity, levels = c("Non-Hispanic White", "Hispanic (any race)",
  "Non-Hispanic Black", "Non-Hispanic Other/Multi", "Unknown ethnicity"))
d$payer <- factor(d$payer, levels = c("Medicaid", "Private", "Medicare", "Other government", "Self-pay or other"))
d$admission_type <- factor(d$admission_type, levels = c("Elective", "Emergency", "Urgent", "Other or not available"))
d$delivery_method <- factor(d$delivery_method, levels = c("Vaginal", "Cesarean"))
d$age_group <- factor(d$age_group, levels = c("0 to 17", "18 to 29", "30 to 49", "50 to 69"))
d$region_label <- ifelse(d$region == "Capital/Adirond", "Capital/Adirondack", d$region)

# ---- 1. Numeric summary ------------------------------------------------------
skew <- function(x) { m <- mean(x); s <- sd(x); n <- length(x); (n / ((n - 1) * (n - 2))) * sum(((x - m) / s)^3) }
num_vars <- c(total_charges = "Total charges (USD)", total_costs = "Total costs (USD)",
              los_days = "Length of stay (days)", major_extreme_severity = "Major/Extreme severity (0/1)",
              ed_indicator = "ED indicator (0/1)")
num_sum <- do.call(rbind, lapply(names(num_vars), function(v) {
  x <- d[[v]]; q <- quantile(x, c(.25, .5, .75), names = FALSE)
  data.frame(variable = v, label = num_vars[[v]], n = length(x), mean = mean(x), sd = sd(x),
             median = q[2], q1 = q[1], q3 = q[3], iqr = q[3] - q[1], min = min(x), max = max(x),
             skewness = skew(x))
}))
num_sum_out <- num_sum; num_sum_out[, 4:12] <- round(num_sum_out[, 4:12], 4)
write.csv(num_sum_out, file.path(tab_dir, "eda_numeric_summary.csv"), row.names = FALSE)
cat("\nNumeric summary:\n"); print(num_sum_out[, -2], row.names = FALSE)

# ---- 2. Categorical frequencies ----------------------------------------------
cat_vars <- c("region", "county", "age_group", "race", "ethnicity", "race_ethnicity", "payer",
              "payer_detail", "admission_type", "drg_description", "delivery_method", "severity_level",
              "facility_id")
freq <- do.call(rbind, lapply(cat_vars, function(v) {
  t <- sort(table(as.character(d[[v]])), decreasing = TRUE)
  data.frame(variable = v, level = names(t), n = as.integer(t), share_pct = round(100 * as.numeric(t) / N, 2))
}))
write.csv(freq, file.path(tab_dir, "eda_categorical_frequencies.csv"), row.names = FALSE)

# ---- 3. Group comparisons for both outcomes ----------------------------------
grp_vars <- c(race_ethnicity = "Race/ethnicity", payer = "Primary payer", region_label = "Health Service Area",
              delivery_method = "Delivery method", admission_type = "Admission type", age_group = "Age group")
group_summary <- function(v) {
  g <- d[[v]]; lv <- if (is.factor(g)) levels(g) else names(sort(table(g), decreasing = TRUE))
  do.call(rbind, lapply(lv, function(l) {
    x <- d$total_charges[g == l]; y <- d$major_extreme_severity[g == l]; n <- length(x)
    p <- mean(y); se <- sqrt(p * (1 - p) / n)
    data.frame(grouping = grp_vars[[v]], variable = v, level = l, n = n, share_pct = 100 * n / N,
               mean_charges = mean(x), sd_charges = sd(x), median_charges = median(x),
               iqr_charges = IQR(x), mean_los = mean(d$los_days[g == l]),
               severity_rate_pct = 100 * p, severity_ci_low_pct = 100 * max(0, p - 1.96 * se),
               severity_ci_high_pct = 100 * min(1, p + 1.96 * se))
  }))
}
groups <- do.call(rbind, lapply(names(grp_vars), group_summary))
overall <- data.frame(grouping = "All deliveries", variable = "all", level = "All", n = N, share_pct = 100,
  mean_charges = mean(d$total_charges), sd_charges = sd(d$total_charges),
  median_charges = median(d$total_charges), iqr_charges = IQR(d$total_charges),
  mean_los = mean(d$los_days), severity_rate_pct = 100 * mean(d$major_extreme_severity),
  severity_ci_low_pct = NA, severity_ci_high_pct = NA)
groups <- rbind(overall, groups)
groups_out <- groups; groups_out[, 5:13] <- round(groups_out[, 5:13], 2)
write.csv(groups_out, file.path(tab_dir, "eda_group_comparisons.csv"), row.names = FALSE)
cat("\nGroup comparisons:\n")
print(groups_out[, c("grouping", "level", "n", "mean_charges", "median_charges", "severity_rate_pct")], row.names = FALSE)

# Race/ethnicity x payer cross-tab (severity and mean charges)
rp <- aggregate(cbind(total_charges, major_extreme_severity) ~ race_ethnicity + payer, data = d, FUN = mean)
rp$n <- aggregate(total_charges ~ race_ethnicity + payer, data = d, FUN = length)$total_charges
names(rp)[3:4] <- c("mean_charges", "severity_rate")
rp$severity_rate_pct <- round(100 * rp$severity_rate, 2); rp$mean_charges <- round(rp$mean_charges, 2)
write.csv(rp[, c("race_ethnicity", "payer", "n", "mean_charges", "severity_rate_pct")],
          file.path(tab_dir, "eda_race_by_payer.csv"), row.names = FALSE)

# ---- 4. Association matrix ---------------------------------------------------
assoc_vars <- c(total_charges = "Total charges", major_extreme_severity = "Major/Extreme",
                los_days = "Length of stay", total_costs = "Total costs", race_ethnicity = "Race/ethnicity",
                payer = "Primary payer", age_group = "Age group", admission_type = "Admission type",
                region = "Health Service Area", ed_indicator = "ED indicator",
                delivery_method = "Delivery method")
is_cat <- function(v) !is.numeric(d[[v]]) || v %in% c("major_extreme_severity", "ed_indicator")
cramers_v <- function(x, y) {
  t <- table(x, y); chi <- suppressWarnings(chisq.test(t, correct = FALSE)$statistic)
  as.numeric(sqrt(chi / (sum(t) * (min(dim(t)) - 1))))
}
corr_ratio <- function(y, g) { m <- ave(y, g); sqrt(sum((m - mean(y))^2) / sum((y - mean(y))^2)) }
assoc_fun <- function(a, b) {
  if (a == b) return(1)
  ca <- is_cat(a); cb <- is_cat(b)
  if (!ca && !cb) return(abs(cor(d[[a]], d[[b]])))
  if (ca && cb) return(cramers_v(d[[a]], d[[b]]))
  if (ca) corr_ratio(d[[b]], d[[a]]) else corr_ratio(d[[a]], d[[b]])
}
av <- names(assoc_vars)
am <- outer(av, av, Vectorize(assoc_fun)); dimnames(am) <- list(av, av)
write.csv(round(am, 4), file.path(tab_dir, "eda_association_matrix.csv"))
cat("\nAssociation matrix:\n"); print(round(am, 3))

# ---- 5. Charts ---------------------------------------------------------------
dollar0 <- label_dollar(accuracy = 1)
dollar_k <- label_dollar(scale = 1e-3, suffix = "k", accuracy = 1)

# Fig 1: distribution of total charges
p99 <- quantile(d$total_charges, 0.99)
share_cut <- mean(d$total_charges > 150000)
p1 <- ggplot(d, aes(total_charges)) +
  geom_histogram(binwidth = 2500, boundary = 0, fill = BLUE, colour = "white", linewidth = 0.2) +
  geom_vline(xintercept = median(d$total_charges), colour = INK, linewidth = 0.4, linetype = "dashed") +
  geom_vline(xintercept = mean(d$total_charges), colour = ORANGE, linewidth = 0.6) +
  annotate("text", x = median(d$total_charges), y = Inf, vjust = 1.5, hjust = 1.05, size = 3.2, colour = INK,
           label = paste0("Median ", dollar0(median(d$total_charges)))) +
  annotate("text", x = mean(d$total_charges), y = Inf, vjust = 3.3, hjust = -0.05, size = 3.2, colour = INK,
           label = paste0("Mean ", dollar0(mean(d$total_charges)))) +
  coord_cartesian(xlim = c(0, 150000)) +
  scale_x_continuous(labels = dollar_k, breaks = seq(0, 150000, 25000)) +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.05))) +
  labs(title = "Delivery charges are right-skewed: the mean sits above the median",
       subtitle = sprintf("Total charges per delivery, $2,500 bins. Axis cut at $150k: %s of deliveries (max %s) lie beyond it; skewness = %.1f.",
                          percent(share_cut, 0.1), dollar0(max(d$total_charges)),
                          num_sum$skewness[num_sum$variable == "total_charges"]),
       x = "Total charges (USD)", y = "Deliveries", caption = caption_txt) +
  theme_report() + theme(panel.grid.major.y = element_line(colour = "#e6e6e6", linewidth = 0.3),
                         panel.grid.major.x = element_blank())
save_fig(p1, "fig01_total_charges_distribution.png")

# Helper: horizontal bar chart of one measure by group, with direct labels
bar_by <- function(df, measure, label_fun, xlab, title, subtitle, fill = BLUE, ci = FALSE) {
  df$lvl <- factor(df$level, levels = rev(df$level))
  p <- ggplot(df, aes(x = .data[[measure]], y = lvl)) +
    geom_col(fill = fill, width = 0.68)
  if (ci) p <- p + geom_errorbarh(aes(xmin = severity_ci_low_pct, xmax = severity_ci_high_pct),
                                  height = 0.25, colour = INK2, linewidth = 0.4)
  lab_x <- if (ci) "severity_ci_high_pct" else measure
  p + geom_text(aes(x = .data[[lab_x]], label = label_fun(.data[[measure]])), hjust = -0.25, size = 3.2, colour = INK) +
    scale_x_continuous(expand = expansion(mult = c(0, 0.18)), labels = if (ci) function(x) paste0(x, "%") else dollar_k) +
    labs(title = title, subtitle = subtitle, x = xlab, y = NULL, caption = caption_txt) + theme_report()
}

# Fig 2: mean and median charges by race/ethnicity (two series, legend + direct labels)
re <- subset(groups, variable == "race_ethnicity")
re_long <- rbind(data.frame(level = re$level, stat = "Mean", value = re$mean_charges, n = re$n),
                 data.frame(level = re$level, stat = "Median", value = re$median_charges, n = re$n))
re_long$lvl <- factor(paste0(re_long$level, "\n(n = ", comma(re_long$n), ")"),
                      levels = rev(paste0(re$level, "\n(n = ", comma(re$n), ")")))
re_long$stat <- factor(re_long$stat, levels = c("Median", "Mean"))
p2 <- ggplot(re_long, aes(x = value, y = lvl, fill = stat)) +
  geom_col(position = position_dodge(width = 0.78), width = 0.72, colour = "white", linewidth = 0.5) +
  geom_text(aes(label = dollar0(value)), position = position_dodge(width = 0.78), hjust = -0.12,
            size = 3, colour = INK) +
  scale_fill_manual(values = c(Mean = BLUE, Median = ORANGE), breaks = c("Mean", "Median"), name = NULL) +
  scale_x_continuous(labels = dollar_k, expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Non-Hispanic White deliveries have the lowest charges",
       subtitle = "Mean and median total charges per delivery by race/ethnicity",
       x = "Total charges (USD)", y = NULL, caption = caption_txt) + theme_report()
save_fig(p2, "fig02_charges_by_race_ethnicity.png", h = 5.5)

# Fig 3: Major/Extreme severity rate by race/ethnicity (with 95% CI)
p3 <- bar_by(re, "severity_rate_pct", function(x) sprintf("%.1f%%", x), "Major/Extreme severity rate",
             "Non-Hispanic Black deliveries have nearly twice the White severity rate",
             "Share of deliveries with Major or Extreme APR severity of illness, with 95% confidence intervals", ci = TRUE) +
  geom_vline(xintercept = 100 * mean(d$major_extreme_severity), linetype = "dashed", colour = INK2, linewidth = 0.4) +
  annotate("text", x = 100 * mean(d$major_extreme_severity), y = 5.55, hjust = -0.05, size = 3, colour = INK2,
           label = sprintf("All deliveries %.1f%%", 100 * mean(d$major_extreme_severity)))
save_fig(p3, "fig03_severity_by_race_ethnicity.png")

# Fig 4: charges and severity by payer (small multiples, one measure per panel)
py <- subset(groups, variable == "payer")
py_long <- rbind(
  data.frame(level = py$level, n = py$n, panel = "Mean total charges", value = py$mean_charges,
             lab = dollar0(py$mean_charges)),
  data.frame(level = py$level, n = py$n, panel = "Major/Extreme severity rate", value = py$severity_rate_pct,
             lab = sprintf("%.1f%%", py$severity_rate_pct)))
py_long$lvl <- factor(paste0(py_long$level, " (n = ", comma(py_long$n), ")"),
                      levels = rev(paste0(py$level, " (n = ", comma(py$n), ")")))
p4 <- ggplot(py_long, aes(value, lvl)) + geom_col(fill = BLUE, width = 0.68) +
  geom_text(aes(label = lab), hjust = -0.12, size = 3.1, colour = INK) +
  facet_wrap(~panel, scales = "free_x") +
  scale_x_continuous(expand = expansion(mult = c(0, 0.3)), labels = NULL) +
  labs(title = "Medicaid and private deliveries look alike; the payer gaps sit in the small groups",
       subtitle = "By expected primary payer (Private = Blue Cross/Blue Shield, private insurance, managed care)",
       x = NULL, y = NULL, caption = caption_txt) + theme_report() +
  theme(panel.grid.major.x = element_blank(), plot.title = element_text(size = 12))
save_fig(p4, "fig04_charges_severity_by_payer.png", w = 9, h = 4.5)

# Fig 5: regional variation - charges vs severity (scatter, labelled, size = volume)
rg <- subset(groups, variable == "region_label" & level != "Redacted")
p5 <- ggplot(rg, aes(mean_charges, severity_rate_pct)) +
  geom_point(aes(size = n), colour = BLUE, alpha = 0.85, stroke = 0) +
  geom_point(aes(size = n), shape = 21, colour = "white", fill = NA, stroke = 0.6) +
  geom_text_repel(aes(label = level), size = 3.2, colour = INK, point.padding = 0.6, box.padding = 0.7,
                  min.segment.length = 0.3, segment.colour = INK2, seed = 1) +
  scale_size_area(max_size = 16, labels = comma, name = "Deliveries") +
  scale_x_continuous(labels = dollar_k, expand = expansion(mult = 0.12)) +
  scale_y_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = 0.18)) +
  labs(title = "New York City and Long Island combine the highest charges with the highest severity",
       subtitle = "NY Health Service Areas: mean total charges vs. Major/Extreme severity rate (348 redacted deliveries excluded)",
       x = "Mean total charges per delivery", y = "Major/Extreme severity rate", caption = caption_txt) +
  theme_report() + theme(panel.grid.major.y = element_line(colour = "#e6e6e6", linewidth = 0.3))
save_fig(p5, "fig05_regional_variation.png", h = 5.5)

# Fig 6: delivery method comparison (boxplot of charges, severity in subtitle and labels)
dm <- subset(groups, variable == "delivery_method")
p6 <- ggplot(d, aes(x = total_charges, y = delivery_method)) +
  geom_boxplot(fill = BLUE, alpha = 0.25, colour = BLUE, outlier.shape = NA, width = 0.5, linewidth = 0.5) +
  stat_summary(fun = mean, geom = "point", shape = 23, size = 3, fill = ORANGE, colour = "white") +
  geom_text(data = dm, aes(x = 118000, y = level,
                           label = sprintf("n = %s\nmedian %s, mean %s\nMajor/Extreme %.1f%%",
                                           comma(n), dollar0(median_charges), dollar0(mean_charges), severity_rate_pct)),
            hjust = 0, size = 3, colour = INK, lineheight = 0.95) +
  coord_cartesian(xlim = c(0, 165000)) +
  scale_x_continuous(labels = dollar_k, breaks = seq(0, 100000, 25000)) +
  labs(title = "Cesarean deliveries average 66% higher charges than vaginal deliveries",
       subtitle = "Total charges by delivery method: box = IQR, line = median, diamond = mean (whiskers 1.5 x IQR; outliers not drawn)",
       x = "Total charges (USD)", y = NULL, caption = caption_txt) + theme_report()
save_fig(p6, "fig06_delivery_method.png", h = 4.5)

# Fig 7: length of stay vs charges (median and IQR band by LOS, 1-14 days)
lv <- aggregate(total_charges ~ los_days, data = subset(d, los_days <= 14), FUN = function(x)
  c(q1 = quantile(x, .25, names = FALSE), med = median(x), q3 = quantile(x, .75, names = FALSE), n = length(x)))
lv <- data.frame(los_days = lv$los_days, lv$total_charges)
r_los <- cor(d$los_days, d$total_charges)
p7 <- ggplot(lv, aes(los_days, med)) +
  geom_ribbon(aes(ymin = q1, ymax = q3), fill = BLUE, alpha = 0.18) +
  geom_line(colour = BLUE, linewidth = 0.8) + geom_point(colour = BLUE, size = 2.4) +
  scale_x_continuous(breaks = 1:14) + scale_y_continuous(labels = dollar_k) +
  labs(title = "Charges rise steadily with each additional day in hospital",
       subtitle = sprintf("Median total charges (line) and interquartile range (band) by length of stay, 1-14 days (%s of deliveries). Pearson r = %.2f over all stays.",
                          percent(mean(d$los_days <= 14), 0.1), r_los),
       x = "Length of stay (days)", y = "Total charges (USD)",
       caption = paste0(caption_txt, " Length of stay is post-admission: descriptive only, not a model predictor.")) +
  theme_report() + theme(panel.grid.major.y = element_line(colour = "#e6e6e6", linewidth = 0.3))
save_fig(p7, "fig07_los_vs_charges.png")

# Fig 8: association heatmap (sequential blue)
am_long <- expand.grid(a = av, b = av, stringsAsFactors = FALSE)
am_long$value <- am[cbind(am_long$a, am_long$b)]
am_long$a <- factor(assoc_vars[am_long$a], levels = assoc_vars)
am_long$b <- factor(assoc_vars[am_long$b], levels = rev(assoc_vars))
p8 <- ggplot(am_long, aes(a, b, fill = value)) +
  geom_tile(colour = "white", linewidth = 1) +
  geom_text(aes(label = sprintf("%.2f", value), colour = value > 0.5), size = 2.8) +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = INK), guide = "none") +
  scale_fill_gradient(low = "#eef5fe", high = "#0e3d7e", limits = c(0, 1), name = "Association") +
  labs(title = "Strong associations with charges come only from post-admission variables",
       subtitle = "|Pearson r| for numeric pairs, Cramer's V for categorical pairs, correlation ratio (eta) for numeric-categorical pairs",
       x = NULL, y = NULL, caption = caption_txt) + theme_report() +
  theme(axis.text.x = element_text(angle = 40, hjust = 1), panel.grid = element_blank(),
        legend.position = "right")
save_fig(p8, "fig08_association_heatmap.png", w = 8.5, h = 7)

# Fig 9: severity rate by race/ethnicity within payer (Medicaid vs Private)
rp2 <- subset(rp, payer %in% c("Medicaid", "Private"))
rp2$race_ethnicity <- factor(rp2$race_ethnicity, levels = rev(levels(d$race_ethnicity)))
rp2$payer <- factor(rp2$payer, levels = c("Medicaid", "Private"))
p9 <- ggplot(rp2, aes(severity_rate_pct, race_ethnicity, fill = payer)) +
  geom_col(position = position_dodge(width = 0.78), width = 0.72, colour = "white", linewidth = 0.5) +
  geom_text(aes(label = sprintf("%.1f%%", severity_rate_pct)), position = position_dodge(width = 0.78),
            hjust = -0.15, size = 3, colour = INK) +
  scale_fill_manual(values = c(Medicaid = BLUE, Private = ORANGE), name = NULL) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.15))) +
  labs(title = "The racial severity gap holds within both Medicaid and private insurance",
       subtitle = "Major/Extreme severity rate by race/ethnicity and primary payer (the two payers covering 97% of deliveries)",
       x = "Major/Extreme severity rate", y = NULL, caption = caption_txt) + theme_report()
save_fig(p9, "fig09_severity_race_by_payer.png", h = 5.5)

cat("\nEDA complete.\n")
