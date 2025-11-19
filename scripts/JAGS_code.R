
library(tidyverse)
library(rjags)
library(coda)
library(mice)

load("imputed_data_m10_rf.RData")

# Use first imputed dataset
completed_data <- complete(imputed_data, 1)



# Prepare variables for modeling

sba_model <- completed_data %>%
  # Drop rows missing state code (JAGS cannot handle NA group IDs)
  filter(!is.na(`Damaged Property State Code`)) %>%
  
  mutate(
    # Log-transform loan amount
    loan_log = log1p(`Total Approved Loan Amount`),
    
    # Standardize key numeric predictors
    GDP_s = scale(GDP)[, 1],
    Unemp_s = scale(Unemployment_rate)[, 1],
    Disaster_s = scale(DisasterCount)[, 1],
    
    # Loan type numeric: Home = 1, Business = 2
    loan_type_num = ifelse(loan_type == "Business", 2, 1),
    
    # Numeric state and year IDs (must be contiguous integers starting at 1)
    state_id = as.numeric(factor(`Damaged Property State Code`)),
    year_num = as.numeric(factor(year)),
    
    # Binary dummy (already 0/1)
    tribalRequest = as.numeric(tribalRequest)
  )


# Basic check

cat("Unique states:", length(unique(sba_model$state_id)), "\n")
cat("Any NAs in state_id?", any(is.na(sba_model$state_id)), "\n")
range(sba_model$state_id)
summary(sba_model$loan_log)
table(sba_model$loan_type_num)


# Create data list for JAGS

data_jags <- list(
  N = nrow(sba_model),
  S = length(unique(sba_model$state_id)),
  loan = sba_model$loan_log,
  gdp = sba_model$GDP_s,
  unemp = sba_model$Unemp_s,
  disaster = sba_model$Disaster_s,
  type = sba_model$loan_type_num,
  year = sba_model$year_num,
  state = sba_model$state_id
)


# JAGS Model Code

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
             beta5 * year[i]
  }

  # --------------------------
  # Random intercepts by state
  # --------------------------
  for (s in 1:S) {
    alpha[s] ~ dnorm(mu_alpha, tau_alpha)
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

  # --------------------------
  # Residual variance
  # --------------------------
  tau <- pow(sigma, -2)
  sigma ~ dt(0, pow(2.5, -2), 1)T(0, )
}
"

# Save model file in your current working directory
writeLines(model_code, "sba_imputed_model.jags")
cat("Model file saved at:", getwd(), "/sba_imputed_model.jags\n")


# Compile model

mod <- jags.model(
  file = "sba_imputed_model.jags",
  data = data_jags,
  n.chains = 4,
  n.adapt = 2000
)


# Burn-in (warm-up)

update(mod, n.iter = 2000)


# Draw posterior samples

samples <- coda.samples(
  model = mod,
  variable.names = c(
    "mu_alpha", "beta1", "beta2", "beta3",
    "beta4", "beta5", "sigma", "sigma_alpha"
  ),
  n.iter = 6000
)


# Summaries and Diagnostics

summary(samples)
gelman.diag(samples)
plot(samples)

