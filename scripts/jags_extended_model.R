##########################################################
# STAT-618 Final Project: Extended Bayesian JAGS Model
# Purpose: Add political (margin), territory, and disaster type effects
# Author: Esha Teware
# Date: November 2025
##########################################################

# --------------------------------------------------------
# 1️⃣ Load libraries
# --------------------------------------------------------
library(tidyverse)
library(rjags)
library(coda)
library(usdata)
library(mice)

# --------------------------------------------------------
# 2️⃣ Load imputed dataset
# --------------------------------------------------------
load("imputed_data_m10_rf.RData")  # this loads imputed_data (class 'mids')

# Use the first imputed dataset
completed_data <- complete(imputed_data, 1)

# --------------------------------------------------------
# 3️⃣ Recreate missing political variable (Biden margin)
# --------------------------------------------------------
completed_data <- completed_data %>%
  mutate(
    biden_margin_2020 = (biden_popular_votes_2020 - trump_popular_votes_2020) / total_votes_2020
  )

# --------------------------------------------------------
# 4️⃣ Prepare data for modeling
# --------------------------------------------------------
sba_model <- completed_data %>%
  mutate(
    # Log-transform loan amount (for normality)
    loan_log = log1p(`Total Approved Loan Amount`),
    
    # Standardize numeric predictors
    GDP_s = scale(GDP)[, 1],
    Unemp_s = scale(Unemployment_rate)[, 1],
    Disaster_s = scale(DisasterCount)[, 1],
    
    # Loan type: Home = 1, Business = 2
    loan_type_num = ifelse(loan_type == "Business", 2, 1),
    
    # Disaster type numeric ID
    disaster_type_num = as.numeric(factor(incidentType)),
    
    # Territory dummy variable
    is_territory = ifelse(`Damaged Property State Code` %in% c("PR","GU","VI","AS","MP"), 1, 0),
    
    # Political margin (standardized)
    Margin = scale(biden_margin_2020)[, 1],
    Margin2 = Margin^2,
    
    # Grouping identifiers
    state_id = as.numeric(factor(`Damaged Property State Code`)),
    year_num = as.numeric(factor(year))
  ) %>%
  drop_na(loan_log, GDP_s, Unemp_s, Disaster_s, loan_type_num)

# Quick checks
summary(sba_model$loan_log)
table(sba_model$loan_type_num)
length(unique(sba_model$state_id))
length(unique(sba_model$disaster_type_num))

# --------------------------------------------------------
# 5️⃣ Build JAGS data list
# --------------------------------------------------------
data_jags_ext <- list(
  N = nrow(sba_model),
  S = length(unique(sba_model$state_id)),
  D = length(unique(sba_model$disaster_type_num)),
  loan = sba_model$loan_log,
  gdp = sba_model$GDP_s,
  unemp = sba_model$Unemp_s,
  disaster = sba_model$Disaster_s,
  type = sba_model$loan_type_num,
  year = sba_model$year_num,
  margin = sba_model$Margin,
  margin2 = sba_model$Margin2,
  is_territory = sba_model$is_territory,
  state = sba_model$state_id,
  disaster_type = sba_model$disaster_type_num
)

# --------------------------------------------------------
# 6️⃣ Write JAGS model file
# --------------------------------------------------------
model_code <- "
model {

  # --------------------------
  # Likelihood
  # --------------------------
  for (i in 1:N) {
    loan[i] ~ dnorm(mu[i], tau)
    mu[i] <- alpha[state[i]] +
             beta1 * gdp[i] +
             beta2 * unemp[i] +
             beta3 * disaster[i] +
             beta4 * (type[i] - 1) +
             beta5 * year[i] +
             beta6 * margin[i] +
             beta7 * margin2[i] +
             beta8 * is_territory[i] +
             beta9 * (margin[i] * disaster[i]) +
             delta[disaster_type[i]]
  }

  # --------------------------
  # Random intercepts by state
  # --------------------------
  for (s in 1:S) {
    alpha[s] ~ dnorm(mu_alpha, tau_alpha)
  }

  # --------------------------
  # Disaster-type fixed effects
  # --------------------------
  for (d in 1:D) {
    delta[d] ~ dnorm(0, 1)
  }

  # --------------------------
  # Hyperpriors
  # --------------------------
  mu_alpha ~ dnorm(0, 0.001)
  tau_alpha <- pow(sigma_alpha, -2)
  sigma_alpha ~ dt(0, pow(2.5, -2), 1)T(0, )

  # --------------------------
  # Priors for coefficients
  # --------------------------
  beta1 ~ dnorm(0, 1)   # GDP
  beta2 ~ dnorm(0, 1)   # Unemployment
  beta3 ~ dnorm(0, 1)   # Disaster
  beta4 ~ dnorm(0, 1)   # Loan type
  beta5 ~ dnorm(0, 1)   # Year
  beta6 ~ dnorm(0, 1)   # Margin
  beta7 ~ dnorm(0, 1)   # Margin^2
  beta8 ~ dnorm(0, 1)   # Territory
  beta9 ~ dnorm(0, 1)   # Margin × Disaster interaction

  # --------------------------
  # Residual variance
  # --------------------------
  tau <- pow(sigma, -2)
  sigma ~ dt(0, pow(2.5, -2), 1)T(0, )
}
"

# Save model file in your working directory
writeLines(model_code, "sba_extended_model.jags")

# --------------------------------------------------------
# 7️⃣ Compile and run JAGS model
# --------------------------------------------------------
mod_ext <- jags.model(
  file = "sba_extended_model.jags",
  data = data_jags_ext,
  n.chains = 4,
  n.adapt = 2000
)

# Burn-in
update(mod_ext, n.iter = 2000)

# Draw posterior samples
samples_ext <- coda.samples(
  model = mod_ext,
  variable.names = c("mu_alpha", "beta1", "beta2", "beta3",
                     "beta4", "beta5", "beta6", "beta7",
                     "beta8", "beta9", "sigma", "sigma_alpha"),
  n.iter = 6000
)

# --------------------------------------------------------
# 8️⃣ Summarize posterior results
# --------------------------------------------------------
summary(samples_ext)
gelman.diag(samples_ext)
plot(samples_ext)

# --------------------------------------------------------
# 9️⃣ Save results
# --------------------------------------------------------
if(!dir.exists("output")) dir.create("output")
save(samples_ext, file = "output/jags_extended_results.RData")

##########################################################
# END OF SCRIPT
##########################################################
