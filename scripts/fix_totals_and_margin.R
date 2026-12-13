# Runs after add_elections.R and before impute.R; rewrites
# data/cleaned/full_disaster_dataset.csv in place. Safe to run more than once.
#
# 1. Approved loan totals. The FY2019 SBA file records a $0 total as 0; the
#    FY2020-FY2022 files leave it blank (no 0 totals at all in those years).
#    Every blank total has $0 approved for real estate and $0 for contents,
#    so the total is recoverable: where present, the total equals
#    real estate + contents + EIDL in about 94% of rows. A blank total is
#    filled with that sum (EIDL counted as 0 when blank) instead of being
#    imputed.
# 2. Percentage-point margin. relevant_d_margin is a raw vote count, which
#    mostly measures state size. d_margin_pct is the same Democratic minus
#    Republican margin as a share of all votes cast, in percentage points,
#    from the same election (2016 for FY2019-FY2020, 2020 for FY2021-FY2022).

pacman::p_load(tidyverse)

df <- read_csv("data/cleaned/full_disaster_dataset.csv")

df <- df |>
  mutate(
    `Total Approved Loan Amount` = if_else(
      is.na(`Total Approved Loan Amount`),
      `Approved Amount Real Estate` + `Approved Amount Content` +
        coalesce(`Approved Amount EIDL`, 0),
      `Total Approved Loan Amount`
    ),
    d_margin_pct = 100 * if_else(
      year %in% c(2019, 2020),
      -trump_margin_2016 / total_votes_2016,
      biden_margin_2020 / total_votes_2020
    )
  )

write_csv(df, "data/cleaned/full_disaster_dataset.csv")
