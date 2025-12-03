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

- R version 4.5.1 (2025-06-13)

## Study Replication Process

The results of this study, found in the `models.qmd`, can be reproduced by running the final `run_all_extended2.R` file, found in the scripts file. 

## Original Datasets Used
`disaster_loans`
`desaster_declration.csv`
`federalelections2016.xlsx`
`federalelecrtions2020.xlsx`
`gdp.csv`
`umpemlouyment.csv`

## Full dataset
`data/cleaned/full_disaster_dataset.csv`
