# SBA Disaster Loans: Economic, Political, and Geographic Factors

## Follow-up: state partisanship × presidency

**Report: [`report/model_postclass_refit.pdf`](report/model_postclass_refit.pdf)** (source: [`report/model_postclass_refit.qmd`](report/model_postclass_refit.qmd))

After the course, we refit the model as a frequentist linear mixed model (`lme4::lmer`, random intercept per state). It keeps all of the paper's covariates and adds two political terms: which party held the presidency, and that variable's interaction with the state's partisan lean. The model is fit on 5 of the multiply imputed datasets, and the results are pooled with Rubin's rules (`mice::pool`).

### The variables

- **Outcome (`loan_log_scaled`)**: log(1 + total approved loan amount), standardized. Coefficients are in standard deviations of log loan amount.
- **`Margin`**: the state's Democratic popular-vote margin (Democratic minus Republican votes, as raw vote counts) in the most recent presidential election, standardized. The 2016 election is used for FY2019 to FY2020 and the 2020 election for FY2021 to FY2022. Positive means the state leans Democratic. Because the margin is a raw count, large states sit at the extremes (California far Democratic, Texas far Republican).
- **`presidency`**: Trump for FY2019 to FY2020, Biden for FY2021 to FY2022. `year` is the SBA fiscal year, October 1 through September 30 ([SBA](https://www.sba.gov/document/report--small-business-administration-loan-program-performance); [31 U.S.C. § 1102](https://www.law.cornell.edu/uscode/text/31/1102)). Biden took office on January 20, 2021, which falls in FY2021. Biden is the reference level.

### Interaction Effect

| Margin slope | Estimate | SE | p |
|---|---:|---:|---:|
| Biden years (FY2021 to FY2022) | 0.035 | 0.087 | 0.689 |
| Trump years (FY2019 to FY2020) | −0.244 | 0.075 | 0.002 |
| Difference (`Margin:presidencyTrump`) | −0.279 | 0.084 | 0.021 |

Under Trump, loans in more Democratic-leaning states were smaller: a one-SD more Democratic margin goes with loans about 0.24 SD smaller on the log scale, all else in the model equal. Under Biden there is no detectable relationship. The slopes are measured at an average margin, since the model also has a squared-margin term (`Margin2`) and a margin × disaster-count term. These are associations in observational data, not causal effects.

<details>
<summary>Full pooled table</summary>

|term                          | estimate| std.error| statistic|    df|p.value |
|:-----------------------------|--------:|---------:|---------:|-----:|:-------|
|(Intercept)                   |   -0.769|     0.129|     -5.96|  10.2|<0.001  |
|GDP_s                         |    0.006|     0.030|      0.20|  37.3|0.842   |
|Unemp_s                       |    0.232|     0.037|      6.23|   5.1|0.001   |
|Disaster_s                    |    0.362|     0.046|      7.82|   6.1|<0.001  |
|loan_type_num                 |   -0.230|     0.014|    -17.01|  32.7|<0.001  |
|year_num                      |    0.396|     0.031|     12.92|   7.1|<0.001  |
|Margin                        |    0.035|     0.087|      0.40|  32.2|0.689   |
|Margin2                       |   -0.241|     0.085|     -2.84|  22.0|0.010   |
|is_territory                  |    0.349|     0.245|      1.43| 347.2|0.155   |
|inter_margin_disaster         |    0.194|     0.055|      3.55|   6.0|0.012   |
|disaster_typeDam/Levee Break  |   -0.035|     0.128|     -0.27|  19.4|0.789   |
|disaster_typeEarthquake       |    0.414|     0.083|      5.01|  25.3|<0.001  |
|disaster_typeFire             |    0.065|     0.089|      0.73|   5.0|0.500   |
|disaster_typeFlood            |    0.188|     0.041|      4.58|  15.0|<0.001  |
|disaster_typeHurricane        |    0.365|     0.051|      7.22|   5.5|<0.001  |
|disaster_typeMud/Landslide    |    0.046|     0.970|      0.05|  11.0|0.963   |
|disaster_typeOther            |   -0.272|     0.578|     -0.47|   4.4|0.660   |
|disaster_typeSevere Ice Storm |   -0.034|     0.052|     -0.65|  10.1|0.532   |
|disaster_typeSevere Storm     |    0.104|     0.043|      2.43|  14.4|0.029   |
|disaster_typeTornado          |    0.112|     0.052|      2.18| 107.3|0.031   |
|disaster_typeTyphoon          |    0.782|     0.425|      1.84| 377.2|0.067   |
|loss_s                        |    0.078|     0.012|      6.60|   6.2|<0.001  |
|presidencyTrump               |   -0.203|     0.055|     -3.72|  12.0|0.003   |
|Margin:presidencyTrump        |   -0.279|     0.084|     -3.31|   5.1|0.021   |

The Trump-years slope and its SE come from the same models refit with Trump as the reference level (last table in the report).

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

The results of this study, found in `scripts/Models.qmd`, can be reproduced by running `scripts/run_bayesian_model.R` from the project root. It fits `scripts/model_w_loss.jags` on each imputed dataset and writes `data/cleaned/10_models.RData`.

The frequentist follow-up is self-contained: render `report/model_postclass_refit.qmd` (it also needs `lme4` and `broom.mixed`). 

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
