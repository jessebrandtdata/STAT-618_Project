
# STAT 618 Project – Extended JAGS Model with Imputed Data

# Purpose: Estimate disaster loan determinants including
#          political margin, interaction, and disaster type.
# Note: Uses multiply imputed SBA dataset (10 imputations)
#
# presidency_interaction = FALSE fits the model reported in FinalPaper
#   (scripts/model_w_loss.jags -> data/cleaned/10_models.RData).
# presidency_interaction = TRUE adds a Trump-administration indicator and its
#   interaction with Margin (scripts/model_presidency.jags ->
#   data/cleaned/10_models_presidency.RData).
# `year` is the SBA fiscal year (Oct 1 - Sep 30), so FY2019-FY2020 fall under
#   the Trump administration and FY2021-FY2022 under Biden.
presidency_interaction <- TRUE

jags_file <- if (presidency_interaction) "scripts/model_presidency.jags" else "scripts/model_w_loss.jags"
out_file <- if (presidency_interaction) "data/cleaned/10_models_presidency.RData" else "data/cleaned/10_models.RData"
monitors <- c("beta1","beta2","beta3","beta4","beta5",
              "beta6","beta7","beta8","beta9", "beta10",
              if (presidency_interaction) c("beta11", "beta12"),
              "mu_alpha","sigma","sigma_alpha", "delta")

library(tidyverse)
library(rjags)
library(coda)
library(mice)
library(broom)
library(runjags)

# Load imputed data created earlier

load("data/cleaned/imputed_data_m10_rf.RData")
m <- imputed_data$m
cat("Number of imputations =", m, "\n")


# Quick test run on the first imputation

# df <- complete(imputed_data, 1) %>%
#   filter(!is.na(`Damaged Property State Code`)) %>%
#   mutate(
#     # Log-transform + scale loan
#     loan_log = log1p(`Total Approved Loan Amount`),
#     loan_log_scaled = scale(loan_log)[, 1],
#     
#     # Standardize key predictors
#     GDP_s = scale(GDP)[, 1],
#     Unemp_s = scale(Unemployment_rate)[, 1],
#     Disaster_s = scale(DisasterCount)[, 1],
#     
#     # Categorical and contextual variables
#     loan_type_num = ifelse(loan_type == "Business", 2, 1),
#     state_id = as.numeric(factor(`Damaged Property State Code`)),
#     year_num = as.numeric(factor(year)),
#     tribalRequest = as.numeric(tribalRequest),
#     loss_s = scale(`Total Verified Loss`)[, 1],
#     
#     # Political variables (placeholder = 0 for now)
#     biden_margin_2020 = ifelse("biden_margin_2020" %in% names(.), biden_margin_2020, 0),
#     Margin = scale(relevant_d_margin)[, 1],
#     Margin2 = scale(Margin^2)[, 1],
#     inter_margin_disaster = scale(Margin * DisasterCount)[,1],
#     
#     # Dummy for territories
#     is_territory = ifelse(`Damaged Property State Code` %in% c("PR", "GU", "VI", "AS", "MP"), 1, 0),
#     
#     # Disaster type ID
#     disaster_type_id = as.numeric(factor(incidentType))
#   ) %>%
#   drop_na(loan_log_scaled, GDP_s, Unemp_s, Disaster_s, loan_type_num)
# 
# cat("Rows:", nrow(df), 
#     "| Unique states:", length(unique(df$state_id)), 
#     "| Unique disaster types:", length(unique(df$disaster_type_id)),
#     "| Unique disasters:", length(unique(df$`SBA Physical Declaration Number`)), "\n")
# 
# # Prepare data list for JAGS
# data_jags <- list(
#   N = nrow(df),
#   S = length(unique(df$state_id)),
#   D = length(unique(df$disaster_type_id)),
#   loan = df$loan_log_scaled,
#   gdp = df$GDP_s,
#   loss = df$loss_s,
#   unemp = df$Unemp_s,
#   disaster = df$Disaster_s,
#   type = df$loan_type_num,
#   year = df$year_num,
#   margin = df$Margin,
#   margin2 = df$Margin2,
#   is_territory = df$is_territory,
#   inter_margin_disaster = df$inter_margin_disaster,
#   disaster_type = df$disaster_type_id,
#   state = df$state_id
# )
# 
# # Compile and test model
# mod <- jags.model("scripts/model_w_loss.jags", data = data_jags, n.chains = 2, n.adapt = 1000)
# update(mod, 1000)
# samples <- coda.samples(mod, 
#                         variable.names = c("beta1","beta2","beta3","beta4","beta5",
#                                            "beta6","beta7","beta8","beta9", "beta10",
#                                            "mu_alpha","sigma","sigma_alpha","delta"), 
#                         n.iter = 3000)
# summary(samples)


# Extended JAGS model - run on all imputations and pool


all_results <- list()
all_models <- list()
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
        loss_s = scale(`Total Verified Loss`)[,1],
        Unemp_s = scale(Unemployment_rate)[, 1],
        Disaster_s = scale(DisasterCount)[, 1],
        loan_type_num = ifelse(loan_type == "Business", 2, 1),
        state_id = as.numeric(factor(`Damaged Property State Code`)),
        year_num = as.numeric(factor(year)),
        tribalRequest = as.numeric(tribalRequest),
        biden_margin_2020 = ifelse("biden_margin_2020" %in% names(.), biden_margin_2020, 0),
        Margin = scale(relevant_d_margin)[, 1],
        Margin2 = scale(Margin^2)[, 1],
        inter_margin_disaster = scale(Margin * DisasterCount)[,1],
        is_territory = ifelse(`Damaged Property State Code` %in% c("PR","GU","VI","AS","MP"), 1, 0),
        disaster_type_id = as.numeric(factor(incidentType) |> relevel("No FEMA Declaration")), #set no declaration as the baseline
        trump = ifelse(year <= 2020, 1, 0)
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
    loss = df$loss_s,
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
  if (presidency_interaction) data_jags$trump <- df$trump
  
  samples <- tryCatch({
    
    mod <- run.jags(model = read_file(jags_file), data = data_jags, 
                    n.chains = 2, monitor = monitors,
                    burnin = 4000, sample = 10000)
    
    # mod <- jags.model("scripts/model_w_loss.jags",
    #                   data = data_jags, n.chains = 2, n.adapt = 1000, quiet = TRUE)
    # update(mod, 10000)
    # coda.samples(mod,
    #              variable.names = c("beta1","beta2","beta3","beta4","beta5",
    #                                 "beta6","beta7","beta8","beta9", "beta10",
    #                                 "mu_alpha","sigma","sigma_alpha","delta"),
    #              n.iter = 50000)
  }, error = function(e) {
    cat("Error running JAGS on imputation", i, ":", e$message, "\n")
    return(NULL)
  })
  
  if (is.null(samples)) {
    failed <- c(failed, i)
    next
  }
  all_models[[i]] <- samples
  #all_results[[i]] <- summary(samples)$statistics[, c("Mean","SD")]
}

cat("\nFinished. Failed imputations:", paste(failed, collapse = ", "), "\n")


# Pool results using Rubin’s Rules

# valid_results <- all_results[!sapply(all_results, is.null)]
# params <- rownames(valid_results[[1]])
# 
# pooled <- map_dfr(params, function(p) {
#   means <- sapply(valid_results, \(x) x[p, "Mean"])
#   sds <- sapply(valid_results, \(x) x[p, "SD"])
#   
#   mean_bar <- mean(means)
#   within_var <- mean(sds^2)
#   between_var <- var(means)
#   total_var <- within_var + (1 + 1 / length(valid_results)) * between_var
#   
#   tibble(parameter = p,
#          mean_bar = mean_bar,
#          pooled_SE = sqrt(total_var),
#          lower_95 = mean_bar - 1.96 * sqrt(total_var),
#          upper_95 = mean_bar + 1.96 * sqrt(total_var))
# })

# pooled %>%
#   arrange(parameter) %>%
#   print(n = Inf)

save(all_models, file = out_file)
# Diagnostics: Check imputation and missing data patterns

# df1 <- complete(imputed_data, 1)
# md.pattern(df1)      # visual check of missingness
# imputed_data$method  # see which variables were imputed
