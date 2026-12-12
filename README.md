# SBA Disaster Loans: Economic, Political, and Geographic Factors

## Follow-up: state partisanship × presidency

**Report: [`report/two_part_model.pdf`](report/two_part_model.pdf)** (source: [`report/two_part_model.qmd`](report/two_part_model.qmd))

After the course, we asked whether a state's partisan lean relates to its disaster loans differently under Trump and under Biden. The answer is no: in this data the relationship is about the same under both presidents.

An earlier version of this follow-up ([`report/model_postclass_refit.pdf`](report/model_postclass_refit.pdf)) found a strong difference. That result came from an outcome that had been imputed for 54% of rows, and it does not survive the fixes below.

### Data fixes

- **Approved totals.** The FY2019 SBA file records a $0 approved total as 0. The FY2020 to FY2022 files leave it blank instead: there are no 0 totals in those years at all, and every blank total has $0 approved for real estate, $0 for contents and no EIDL. The blanks were being imputed as positive loan amounts. [`scripts/fix_totals_and_margin.R`](scripts/fix_totals_and_margin.R) fills them from those components.
- **Margin.** The state's Democratic minus Republican presidential vote margin, as a percentage of all votes cast (`d_margin_pct`). The earlier models used the raw vote count, which mostly measured state size. The 2016 election is used for FY2019 to FY2020 and the 2020 election for FY2021 to FY2022.
- **Presidency.** Trump for FY2019 to FY2020, Biden for FY2021 to FY2022. `year` is the SBA fiscal year, October 1 through September 30 ([SBA](https://www.sba.gov/document/report--small-business-administration-loan-program-performance); [31 U.S.C. § 1102](https://www.law.cornell.edu/uscode/text/31/1102)). Biden took office on January 20, 2021, which falls in FY2021. Biden is the reference level.
- **Territories** are excluded, since they have no presidential vote.

### The model

Because 61% of rows have $0 approved, the model has two parts (`lme4`):

1. **Part 1: was any amount approved?** A logistic mixed model on all 26,396 rows. Verified loss is left out: in FY2020 to FY2022 a blank verified loss always goes with $0 approved, so it records how the application was handled rather than predicting it.
2. **Part 2: how much was approved?** A linear mixed model of log approved amount on the 10,396 rows with an approval. It includes log verified loss, which is missing for 1,332 FY2019 rows; those are imputed 10 times ([`scripts/impute_approved.R`](scripts/impute_approved.R)) and the fits pooled with Rubin's rules.

Both parts have random intercepts for state and for SBA disaster, plus the paper's covariates: GDP, unemployment, disaster count, loan type, year, disaster type, the squared margin, margin × disaster count, presidency, and margin × presidency. The margin is entered per 10 percentage points and centered at an evenly split state.

### Interaction Effect

Per 10 percentage points more Democratic:

| | Biden years (FY2021 to FY2022) | Trump years (FY2019 to FY2020) | Difference |
|---|---|---|---|
| **Part 1:** odds of any approval | OR 1.04 (p = 0.613) | OR 1.07 (p = 0.260) | OR 1.03 (p = 0.611) |
| **Part 2:** amount if approved | +14.6% (p = 0.013) | +8.6% (p = 0.051) | −5.2% (p = 0.169) |

- A state's partisan lean does not predict whether a loan was approved under either president.
- Where a loan was approved, it was larger in more Democratic states: about 9% to 15% larger per 10 points of margin, all else in the model equal.
- The difference between the two presidents is small and not significant in either part.

These are associations in observational data, not causal effects. GDP is total state GDP, not per capita, so it still partly measures state size.

<details>
<summary>Full tables</summary>

**Part 1: any approval** (log-odds)

| term | estimate | std.error | statistic | p.value |
|:--|--:|--:|--:|--:|
| (Intercept) | 0.198 | 0.501 | 0.396 | 0.692 |
| GDP_s | 0.032 | 0.060 | 0.530 | 0.596 |
| Unemp_s | -0.674 | 0.090 | -7.468 | <0.001 |
| Disaster_s | 0.360 | 0.126 | 2.858 | 0.004 |
| business | -1.098 | 0.032 | -34.326 | <0.001 |
| year_num | -0.371 | 0.126 | -2.952 | 0.003 |
| Margin | 0.041 | 0.082 | 0.506 | 0.613 |
| Margin2 | -0.017 | 0.011 | -1.480 | 0.139 |
| margin_x_disasters | 0.049 | 0.067 | 0.738 | 0.461 |
| disaster_typeDam/Levee Break | 1.073 | 0.800 | 1.341 | 0.180 |
| disaster_typeEarthquake | 0.680 | 0.550 | 1.235 | 0.217 |
| disaster_typeFire | -0.165 | 0.334 | -0.495 | 0.621 |
| disaster_typeFlood | 0.778 | 0.222 | 3.502 | <0.001 |
| disaster_typeHurricane | 0.634 | 0.185 | 3.424 | 0.001 |
| disaster_typeMud/Landslide | 2.418 | 1.671 | 1.447 | 0.148 |
| disaster_typeOther | -1.299 | 1.021 | -1.272 | 0.203 |
| disaster_typeSevere Ice Storm | -0.048 | 0.446 | -0.107 | 0.915 |
| disaster_typeSevere Storm | 0.321 | 0.218 | 1.474 | 0.141 |
| disaster_typeTornado | 0.994 | 0.340 | 2.925 | 0.003 |
| presidencyTrump | -0.047 | 0.307 | -0.153 | 0.878 |
| Margin:presidencyTrump | 0.028 | 0.055 | 0.508 | 0.611 |

**Part 2: log approved amount** (pooled over 10 imputations)

| term | estimate | std.error | statistic | df | p.value |
|:--|--:|--:|--:|--:|--:|
| (Intercept) | 11.063 | 0.284 | 38.924 | 2252.5 | <0.001 |
| GDP_s | 0.015 | 0.037 | 0.402 | 8912.3 | 0.688 |
| Unemp_s | -0.013 | 0.045 | -0.290 | 1697.2 | 0.772 |
| Disaster_s | 0.141 | 0.092 | 1.537 | 7955.8 | 0.124 |
| business | 0.087 | 0.037 | 2.315 | 80.6 | 0.023 |
| year_num | 0.056 | 0.072 | 0.787 | 1361.2 | 0.431 |
| Margin | 0.136 | 0.054 | 2.497 | 7973.4 | 0.013 |
| Margin2 | 0.007 | 0.009 | 0.792 | 1998.5 | 0.429 |
| margin_x_disasters | 0.074 | 0.049 | 1.525 | 5836.1 | 0.127 |
| disaster_typeDam/Levee Break | 0.662 | 0.392 | 1.688 | 9624.4 | 0.091 |
| disaster_typeEarthquake | 0.152 | 0.266 | 0.572 | 2770.7 | 0.567 |
| disaster_typeFire | 0.415 | 0.171 | 2.429 | 5787.7 | 0.015 |
| disaster_typeFlood | 0.320 | 0.111 | 2.875 | 4763.3 | 0.004 |
| disaster_typeHurricane | 0.478 | 0.099 | 4.845 | 8216.2 | <0.001 |
| disaster_typeMud/Landslide | 1.412 | 1.326 | 1.065 | 10362.0 | 0.287 |
| disaster_typeOther | 1.087 | 0.806 | 1.349 | 10363.8 | 0.177 |
| disaster_typeSevere Ice Storm | -0.369 | 0.223 | -1.652 | 9666.0 | 0.099 |
| disaster_typeSevere Storm | 0.111 | 0.121 | 0.918 | 3241.4 | 0.359 |
| disaster_typeTornado | 0.574 | 0.173 | 3.322 | 2146.0 | 0.001 |
| loss_s | 1.079 | 0.023 | 47.960 | 22.1 | <0.001 |
| presidencyTrump | 0.119 | 0.172 | 0.695 | 9647.5 | 0.487 |
| Margin:presidencyTrump | -0.053 | 0.039 | -1.378 | 1544.9 | 0.169 |

The Trump-years slopes come from the same models refit with Trump as the reference level (last table in the report).

</details>

## Study Background

We applied a hierarchical Bayesian model to analyze the factors that contribute to the approval rate of Disaster-Related Loans for Small Businesses. The data used in this set are sourced from various listed cites, such as 

This study chose to observe the trends of Disaster-Related Loan Approval rates caused by the factors given in the original Small Business Administration Dataset to explore any inherent biases or inconsistencies that came up. The final dataset used in this analysis displays the economic, political, and geographical contexts and factors that impact these approval rates. 

## Methodology

The hierarchical Bayesian model is being modeled through the MCMC simulator "JAGS", which can be used through the R Packages `rjags` & `runjags`. After the imputation of the data, the models can be created through running the file `models.qmd` as well as in the other model scripts. 

## Folder Structure
- `data/` → raw and cleaned datasets
- `scripts/` → R scripts for cleaning, EDA, modeling, diagnostics
- `results/` → figures and tables
- `report/` → Quarto paper, presentation slides

## Team Members
Esha Teware, Veena Seshadri, Jesse Brandt

## Ethics of Datasets

The datasets used in this study are composed of raw and unedited data, meaning the results are subject to human error. 

## Key Findings

- It was found that the state of the loan's origin does impact the approval rate, finding that states that are more prone to these disasters (such as Florida and other coastal states with hurricanes or states located in Tornado Alley like Kansas) are likely to receive higher approval rates.


## Software
This project was developed using R. To replicate the analysis, please install the following packages:

- `tidyverse`
- `rjags`
- `coda`
- `mice`
- `broom`
- `runjags`
- `lme4` and `broom.mixed` (for the frequentist follow-up)

- R version 4.5.1 (2025-06-13)

## Study Replication Process

The results of this study, found in `scripts/Models.qmd`, can be reproduced by running `scripts/run_bayesian_model.R` from the project root with `presidency_interaction <- FALSE`. That setting fits `scripts/model_w_loss.jags` and writes `data/cleaned/10_models.RData`. Setting `presidency_interaction <- TRUE` fits the same model plus the presidency terms (`scripts/model_presidency.jags`) and writes `data/cleaned/10_models_presidency.RData`.

For the follow-up, run `scripts/fix_totals_and_margin.R` and then `scripts/impute_approved.R` from the project root, and render `report/two_part_model.qmd` (it also needs `lme4` and `broom.mixed`). 

The JAGS models need JAGS itself installed (4.x works with `rjags` 4-17 and `runjags` 2.2.2-5; the current CRAN `rjags` requires JAGS 5).

## Original Datasets Used
`disaster_loans`
`desaster_declration.csv`
`federalelections2016.xlsx`
`federalelecrtions2020.xlsx`
`gdp.csv`
`umpemlouyment.csv`

## Full dataset
`data/cleaned/full_disaster_dataset.csv`
