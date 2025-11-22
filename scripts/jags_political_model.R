
# STAT 618 – Extended SBA Loan JAGS Model
# Includes: Political margin, interaction, and disaster type


library(tidyverse)
library(rjags)
library(coda)
library(mice)
library(coda)
library(dplyr)
library(ggplot2)

# Step 1: Load and prepare imputed data

load("imputed_data_m10_rf.RData")

completed_data <- complete(imputed_data, 1)

# If margin columns are missing, create placeholders
if(!"biden_margin_2020" %in% names(completed_data)) {
  completed_data <- completed_data %>%
    mutate(biden_margin_2020 = 0)
}

# Step 2: Clean and transform variables

sba_model <- completed_data %>%
  filter(!is.na(`Damaged Property State Code`)) %>%
  mutate(
    loan_log = log1p(`Total Approved Loan Amount`),
    GDP_s = scale(GDP)[, 1],
    Unemp_s = scale(Unemployment_rate)[, 1],
    Disaster_s = scale(DisasterCount)[, 1],
    loan_type_num = ifelse(loan_type == "Business", 2, 1),
    state_id = as.numeric(factor(`Damaged Property State Code`)),
    year_num = as.numeric(factor(year)),
    tribalRequest = as.numeric(tribalRequest),
    # Political and interaction terms
    Margin = scale(biden_margin_2020, center = TRUE, scale = TRUE)[, 1],
    Margin = ifelse(is.finite(Margin), Margin, 0),
    Margin2 = Margin^2,
    is_territory = ifelse(`Damaged Property State Code` %in% 
                            c("PR", "GU", "VI", "AS", "MP"), 1, 0),
    inter_margin_disaster = Margin * Disaster_s,
    disaster_type_id = as.numeric(factor(incidentType))
  ) %>%
  drop_na(loan_log, GDP_s, Unemp_s, Disaster_s, loan_type_num)

# Verify all predictors are finite
sba_model <- sba_model %>% filter(across(where(is.numeric), is.finite))


# Step 3: Create JAGS data list

data_jags <- list(
  N = nrow(sba_model),
  S = length(unique(sba_model$state_id)),
  D = length(unique(sba_model$disaster_type_id)),
  loan = sba_model$loan_log,
  gdp = sba_model$GDP_s,
  unemp = sba_model$Unemp_s,
  disaster = sba_model$Disaster_s,
  type = sba_model$loan_type_num,
  year = sba_model$year_num,
  margin = sba_model$Margin,
  margin2 = sba_model$Margin2,
  is_territory = sba_model$is_territory,
  inter_margin_disaster = sba_model$inter_margin_disaster,
  disaster_type = sba_model$disaster_type_id,
  state = sba_model$state_id
)


# Step 4: Define JAGS model

model_code <- "
model {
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
             beta9 * inter_margin_disaster[i] +
             delta[disaster_type[i]]
  }

  # Random intercepts
  for (s in 1:S) {
    alpha[s] ~ dnorm(mu_alpha, tau_alpha)
  }

  # Fixed effects for disaster types
  for (d in 1:D) {
    delta[d] ~ dnorm(0, 1)
  }

  # Hyperpriors
  mu_alpha ~ dnorm(0, 0.001)
  tau_alpha <- pow(sigma_alpha, -2)
  sigma_alpha ~ dt(0, pow(2.5, -2), 1)T(0, )

  # Priors for coefficients
  beta1 ~ dnorm(0, 1)
  beta2 ~ dnorm(0, 1)
  beta3 ~ dnorm(0, 1)
  beta4 ~ dnorm(0, 1)
  beta5 ~ dnorm(0, 1)
  beta6 ~ dnorm(0, 1)
  beta7 ~ dnorm(0, 1)
  beta8 ~ dnorm(0, 1)
  beta9 ~ dnorm(0, 1)

  # Residual variance
  tau <- pow(sigma, -2)
  sigma ~ dt(0, pow(2.5, -2), 1)T(0, )
}
"

writeLines(model_code, "sba_imputed_model_extended.jags")
cat("Model file saved at:", getwd(), "/sba_imputed_model_extended.jags\n")


# Step 5: Run JAGS

mod <- jags.model(
  file = "sba_imputed_model_extended.jags",
  data = data_jags,
  n.chains = 4,
  n.adapt = 2000
)

update(mod, n.iter = 2000)

samples <- coda.samples(
  model = mod,
  variable.names = c(
    "mu_alpha", "beta1", "beta2", "beta3", "beta4", 
    "beta5", "beta6", "beta7", "beta8", "beta9", 
    "sigma", "sigma_alpha", "delta"
  ),
  n.iter = 6000
)

summary(samples)
gelman.diag(samples)
plot(samples)




# Extract and Plot Disaster-Type Effects

# Extract δ coefficients from posterior samples
delta_samples <- as.matrix(samples[, grep("delta", varnames(samples))])

# Summarize posterior mean and 95% credible intervals
delta_summary <- data.frame(
  disaster_type = 1:ncol(delta_samples),
  mean = apply(delta_samples, 2, mean),
  lower = apply(delta_samples, 2, quantile, probs = 0.025),
  upper = apply(delta_samples, 2, quantile, probs = 0.975)
)

# Match disaster-type numeric IDs to actual names from your dataset
disaster_labels <- levels(as.factor(sba_model$incidentType))
delta_summary$label <- disaster_labels

# Plot
ggplot(delta_summary, aes(x = reorder(label, mean), y = mean)) +
  geom_point(size = 3, color = "steelblue") +
  geom_errorbar(aes(ymin = lower, ymax = upper), width = 0.2, color = "gray40") +
  coord_flip() +
  theme_minimal(base_size = 14) +
  labs(
    title = "Posterior Mean Effects by Disaster Type",
    x = "Disaster Type",
    y = "Estimated δ Effect (Posterior Mean ± 95% CI)"
  )



