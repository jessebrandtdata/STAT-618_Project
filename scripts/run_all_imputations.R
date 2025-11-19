
# 0. Load packages and imputed data

library(tidyverse)
library(rjags)
library(coda)
library(mice)
library(broom)  # for tidy summaries

load("imputed_data_m10_rf.RData")  # loads "imputed_data"

# Confirm it’s a mids object with 10 imputations
imputed_data
m <- imputed_data$m
cat("Number of imputations =", m, "\n")


#  Define function to prepare data + run JAGS

run_jags_on_imputation <- function(i, model_file = "sba_imputed_model.jags") {
  cat("\n----- Running imputation", i, "-----\n")
  
  # Extract completed dataset i
  df <- complete(imputed_data, i)
  
  # Drop rows with missing state code
  df <- df %>%
    filter(!is.na(`Damaged Property State Code`)) %>%
    mutate(
      loan_log = log1p(`Total Approved Loan Amount`),
      GDP_s = scale(GDP)[, 1],
      Unemp_s = scale(Unemployment_rate)[, 1],
      Disaster_s = scale(DisasterCount)[, 1],
      loan_type_num = ifelse(loan_type == "Business", 2, 1),
      state_id = as.numeric(factor(`Damaged Property State Code`)),
      year_num = as.numeric(factor(year))
    ) %>%
    drop_na(loan_log, GDP_s, Unemp_s, Disaster_s, loan_type_num)
  
  # Prepare JAGS data
  data_jags <- list(
    N = nrow(df),
    S = length(unique(df$state_id)),
    loan = df$loan_log,
    gdp = df$GDP_s,
    unemp = df$Unemp_s,
    disaster = df$Disaster_s,
    type = df$loan_type_num,
    year = df$year_num,
    state = df$state_id
  )
  
  # Compile model
  mod <- jags.model(
    file = model_file,
    data = data_jags,
    n.chains = 3,
    n.adapt = 1000,
    quiet = TRUE
  )
  
  # Burn-in
  update(mod, 2000, progress.bar = "none")
  
  # Draw posterior samples
  samples <- coda.samples(
    model = mod,
    variable.names = c("mu_alpha", "beta1", "beta2", "beta3",
                       "beta4", "beta5", "sigma", "sigma_alpha"),
    n.iter = 4000,
    progress.bar = "none"
  )
  
  # Summarize posterior means & variances
  summ <- summary(samples)$statistics[, c("Mean", "SD")]
  out <- as_tibble(summ, rownames = "parameter") %>%
    mutate(imputation = i)
  
  return(out)
}


#  Run across all 10 imputations

all_results <- map_dfr(1:m, run_jags_on_imputation)


# 3. Apply Rubin’s Rules to combine results

rubins_rules <- all_results %>%
  group_by(parameter) %>%
  summarise(
    mean_bar = mean(Mean),              # average posterior mean
    W = mean(SD^2),                     # within-imputation variance
    B = var(Mean),                      # between-imputation variance
    T = W + (1 + 1/m) * B,              # total variance
    pooled_SE = sqrt(T),
    .groups = "drop"
  )

# Add 95% credible intervals
rubins_rules <- rubins_rules %>%
  mutate(
    lower_95 = mean_bar - 1.96 * pooled_SE,
    upper_95 = mean_bar + 1.96 * pooled_SE
  )


# 4. Display final pooled results

rubins_rules %>%
  select(parameter, mean_bar, pooled_SE, lower_95, upper_95) %>%
  arrange(parameter) %>%
  print(n = Inf)






#  | Research Question                                          | Insight from your model                                                                                 |
#  | ---------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
#  | **What factors determine federal disaster loan amounts?**  | Economic (Unemp), disaster, year, and loan type are key determinants.                                   |
#  | **Do macroeconomic conditions (GDP, Unemp) matter?**       | GDP doesn’t, but Unemployment strongly predicts larger loans.                                           |
#  | **Do disaster conditions affect SBA loan amounts?**        | Yes — more disasters → higher loan amounts.                                                             |
#  | **Variation across states?**                               | Yes — captured by σₐₗₚₕₐ (random intercepts). Some states systematically get higher/lower loan amounts.  |
#  | **Do businesses get higher rates of approval than homes?** | No — Business loans are smaller (negative β₄).                                                          |
#  | **Do loan amounts change over time?**                      | Yes — large positive year effect (β₅). Likely reflects post-2020 COVID recovery programs.               |
  
