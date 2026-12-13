# Imputation for part 2 of the two-part model (report/two_part_model.qmd).
# Runs after fix_totals_and_margin.R.
#
# Part 2 models the approved amount for rows where a loan was approved, so
# only those rows are imputed. Territories are excluded: they have no
# presidential vote, so d_margin_pct is undefined there.
# Among approved rows the only gap is verified loss, missing for about
# 1,300 FY2019 rows.

pacman::p_load(tidyverse, mice)

territories <- c("PR", "GU", "VI", "AS", "MP")

approved <- read_csv("data/cleaned/full_disaster_dataset.csv", show_col_types = FALSE) |>
  filter(
    !is.na(`Damaged Property State Code`),
    !`Damaged Property State Code` %in% territories,
    `Total Approved Loan Amount` > 0
  ) |>
  transmute(
    state = `Damaged Property State Code`,
    disaster = `SBA Disaster Number`,
    year,
    loan_type = factor(loan_type),
    incidentType = factor(incidentType),
    GDP,
    Unemployment_rate,
    DisasterCount,
    d_margin_pct,
    log_approved = log(`Total Approved Loan Amount`),
    log_approved_re = log1p(`Approved Amount Real Estate`),
    log_approved_content = log1p(`Approved Amount Content`),
    log_loss = log1p(`Total Verified Loss`)
  )

# state and disaster are identifiers, not predictors
pred <- make.predictorMatrix(approved)
pred[, c("state", "disaster")] <- 0

set.seed(618)
imputed_approved <- mice(approved, m = 10, method = "rf", predictorMatrix = pred, printFlag = FALSE)

save(imputed_approved, file = "data/cleaned/imputed_approved_m10_rf.RData")
