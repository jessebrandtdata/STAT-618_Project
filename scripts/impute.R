if (!require("pacman")) install.packages("pacman");

pacman::p_load(tidyverse)

full <- read_csv("data/cleaned/full_disaster_dataset.csv")


#Move this to file where we do imputation
## Need to read vignette for imputing multilevel data
## https://www.gerkovink.com/miceVignettes/Multi_level/Multi_level_data.html

#
# test_dataset <- full |> select(`Total Verified Loss`, `Total Approved Loan Amount`, 
#                                year, loan_type, GDP, DisasterCount, Unemployment_rate, 
#                                incidentType, tribalRequest) |>
#   mutate(incidentType = as.factor(incidentType),
#          loan_type = as.factor(loan_type))
# 
# cor(test_dataset |> select(where(is.numeric)))
# 
# corrr::correlate(test_dataset) |> ggplot2::autoplot()

#TODO: get FMI to set m (must be after adding the recoverable missing data)

m = 10
set.seed(1234)
imputed_data <- mice::mice(full, m = m, method = "rf")

# test_mice <- mice::mice(test_dataset, m = m, method = "rf")

save(imputed_data, file = "data/cleaned/imputed_data_m10_rf.RData")
# imputed_data <- mice::complete(test_mice, action = 1)


#TODO: rename stuff
#mouse.array <- array(NA, c(dim(test_dataset), m))

#for (i in 1:m) mouse.array[,,i] <- as.matrix(complete(test_mice,i))

## use the slides code - or use mice::with()!

#load("data/cleaned/mice_model_m1.RData")



