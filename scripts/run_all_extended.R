
# STAT 618 Project – Extended JAGS Model with Imputed Data

# Purpose: Estimate disaster loan determinants including
#          political margin, interaction, and disaster type.
# Note: Uses multiply imputed SBA dataset (10 imputations)

library(tidyverse)
library(rjags)
library(coda)
library(mice)
library(broom)


# Load imputed data created earlier

load("imputed_data_m10_rf.RData")
m <- imputed_data$m
cat("Number of imputations =", m, "\n")


# Quick test run on the first imputation

df <- complete(imputed_data, 1) %>%
  filter(!is.na(`Damaged Property State Code`)) %>%
  mutate(
    # Log-transform + scale loan
    loan_log = log1p(`Total Approved Loan Amount`),
    loan_log_scaled = scale(loan_log)[, 1],
    
    # Standardize key predictors
    GDP_s = scale(GDP)[, 1],
    Unemp_s = scale(Unemployment_rate)[, 1],
    Disaster_s = scale(DisasterCount)[, 1],
    
    # Categorical and contextual variables
    loan_type_num = ifelse(loan_type == "Business", 2, 1),
    state_id = as.numeric(factor(`Damaged Property State Code`)),
    year_num = as.numeric(factor(year)),
    tribalRequest = as.numeric(tribalRequest),
    
    # Political variables (placeholder = 0 for now)
    biden_margin_2020 = ifelse("biden_margin_2020" %in% names(.), biden_margin_2020, 0),
    Margin = 0,
    Margin2 = 0,
    inter_margin_disaster = 0,
    
    # Dummy for territories
    is_territory = ifelse(`Damaged Property State Code` %in% c("PR", "GU", "VI", "AS", "MP"), 1, 0),
    
    # Disaster type ID
    disaster_type_id = as.numeric(factor(incidentType))
  ) %>%
  drop_na(loan_log_scaled, GDP_s, Unemp_s, Disaster_s, loan_type_num)

cat("Rows:", nrow(df), 
    "| Unique states:", length(unique(df$state_id)), 
    "| Unique disasters:", length(unique(df$disaster_type_id)), "\n")

# Prepare data list for JAGS
data_jags <- list(
  N = nrow(df),
  S = length(unique(df$state_id)),
  D = length(unique(df$disaster_type_id)),
  loan = df$loan_log_scaled,
  gdp = df$GDP_s,
  unemp = df$Unemp_s,
  disaster = df$Disaster_s,
  type = df$loan_type_num,
  year = df$year_num,
  margin = df$Margin,
  margin2 = df$Margin2,
  is_territory = df$is_territory,
  inter_margin_disaster = df$inter_margin_disaster,
  disaster_type = df$disaster_type_id,
  state = df$state_id
)

# Compile and test model
mod <- jags.model("sba_imputed_model_extended.jags", data = data_jags, n.chains = 2, n.adapt = 1000)
update(mod, 1000)
samples <- coda.samples(mod, 
                        variable.names = c("beta1","beta2","beta3","beta4","beta5",
                                           "beta6","beta7","beta8","beta9",
                                           "mu_alpha","sigma","sigma_alpha","delta"), 
                        n.iter = 3000)
summary(samples)


# Extended JAGS model - run on all imputations and pool


all_results <- list()
failed <- c()

for (i in 1:m) {
  cat("\n----- Running imputation", i, "-----\n")
  
  df <- tryCatch({
    complete(imputed_data, i) %>%
      filter(!is.na(`Damaged Property State Code`)) %>%
      mutate(
        loan_log = log1p(`Total Approved Loan Amount`),
        loan_log_scaled = scale(loan_log)[, 1],
        GDP_s = scale(GDP)[, 1],
        Unemp_s = scale(Unemployment_rate)[, 1],
        Disaster_s = scale(DisasterCount)[, 1],
        loan_type_num = ifelse(loan_type == "Business", 2, 1),
        state_id = as.numeric(factor(`Damaged Property State Code`)),
        year_num = as.numeric(factor(year)),
        tribalRequest = as.numeric(tribalRequest),
        biden_margin_2020 = ifelse("biden_margin_2020" %in% names(.), biden_margin_2020, 0),
        Margin = 0,
        Margin2 = 0,
        inter_margin_disaster = 0,
        is_territory = ifelse(`Damaged Property State Code` %in% c("PR","GU","VI","AS","MP"), 1, 0),
        disaster_type_id = as.numeric(factor(incidentType))
      ) %>%
      drop_na(loan_log_scaled, GDP_s, Unemp_s, Disaster_s, loan_type_num)
  }, error = function(e) {
    cat("Error prepping imputation", i, ":", e$message, "\n")
    return(NULL)
  })
  
  if (is.null(df) || nrow(df) < 100) {
    failed <- c(failed, i)
    next
  }
  
  data_jags <- list(
    N = nrow(df),
    S = length(unique(df$state_id)),
    D = length(unique(df$disaster_type_id)),
    loan = df$loan_log_scaled,
    gdp = df$GDP_s,
    unemp = df$Unemp_s,
    disaster = df$Disaster_s,
    type = df$loan_type_num,
    year = df$year_num,
    margin = df$Margin,
    margin2 = df$Margin2,
    is_territory = df$is_territory,
    inter_margin_disaster = df$inter_margin_disaster,
    disaster_type = df$disaster_type_id,
    state = df$state_id
  )
  
  samples <- tryCatch({
    mod <- jags.model("sba_imputed_model_extended.jags",
                      data = data_jags, n.chains = 2, n.adapt = 1000, quiet = TRUE)
    update(mod, 1000)
    coda.samples(mod,
                 variable.names = c("beta1","beta2","beta3","beta4","beta5",
                                    "beta6","beta7","beta8","beta9",
                                    "mu_alpha","sigma","sigma_alpha","delta"),
                 n.iter = 3000)
  }, error = function(e) {
    cat("Error running JAGS on imputation", i, ":", e$message, "\n")
    return(NULL)
  })
  
  if (is.null(samples)) {
    failed <- c(failed, i)
    next
  }
  
  all_results[[i]] <- summary(samples)$statistics[, c("Mean","SD")]
}

cat("\nFinished. Failed imputations:", paste(failed, collapse = ", "), "\n")


# Pool results using Rubin’s Rules

valid_results <- all_results[!sapply(all_results, is.null)]
params <- rownames(valid_results[[1]])

pooled <- map_dfr(params, function(p) {
  means <- sapply(valid_results, \(x) x[p, "Mean"])
  sds <- sapply(valid_results, \(x) x[p, "SD"])
  
  mean_bar <- mean(means)
  within_var <- mean(sds^2)
  between_var <- var(means)
  total_var <- within_var + (1 + 1 / length(valid_results)) * between_var
  
  tibble(parameter = p,
         mean_bar = mean_bar,
         pooled_SE = sqrt(total_var),
         lower_95 = mean_bar - 1.96 * sqrt(total_var),
         upper_95 = mean_bar + 1.96 * sqrt(total_var))
})

pooled %>%
  arrange(parameter) %>%
  print(n = Inf)


# Diagnostics: Check imputation and missing data patterns

df1 <- complete(imputed_data, 1)
md.pattern(df1)      # visual check of missingness
imputed_data$method  # see which variables were imputed
