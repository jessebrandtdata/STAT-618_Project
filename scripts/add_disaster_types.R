#source https://www.fema.gov/openfema-data-page/disaster-declarations-summaries-v2
# https://www.fema.gov/api/open/v2/DisasterDeclarationsSummaries.csv

#install the package manager if you don't have it
if (!require("pacman")) install.packages("pacman")

pacman::p_load(tidyverse)

df <- read_csv("data/cleaned/sba_loans_with_gdp_disasters_unemployment.csv")

#FEMA disasters
additional1 <- read_csv("data/raw/DisasterDeclarationsSummaries.csv")

states <- additional1 |>
  group_by(state, fyDeclared) %>%
  summarise(DisasterCount = n(), .groups = "drop") %>%
  rename(State = state, Year = fyDeclared) |>
  filter(Year %in% c(2019:2022))

additional <- additional1 |>
  select(disasterNumber, incidentType, tribalRequest) |>
  distinct()
unique(additional$disasterNumber) |> length()

full <- left_join(df, additional, by = join_by(`FEMA Disaster Number` == `disasterNumber`))

full <- full |>
  left_join(
    states,
    by = c("Damaged Property State Code" = "State", "year" = "Year")
  )

full |>
  filter(is.na(`GDP`)) |>
  group_by(`Damaged Property State Code`) |>
  summarize(n())


# Territory GDP source
# https://apps.bea.gov/regional/downloadzip.htm

territories <- read_csv()

full <- full |>
  mutate()

write_csv(full, file = "data/cleaned/sba_loans_penultimate.csv")


#Move this to file where we do imputation
## Need to read vignette for imputing multilevel data
## https://www.gerkovink.com/miceVignettes/Multi_level/Multi_level_data.html

# test_dataset <- full |> select(`Total Verified Loss`, `Total Approved Loan Amount`, 
#                                year, loan_type, GDP, DisasterCount, Unemployment_rate, 
#                                incidentType, tribalRequest) |>
#   mutate(incidentType = as.factor(incidentType),
#          loan_type = as.factor(loan_type))
# 
# cor(test_dataset |> select(where(is.numeric)))
# 
# corrr::correlate(test_dataset) |> ggplot2::autoplot()
# 
# test_mice <- mice::mice(test_dataset, m = 1, method = "cart")
# 
# save(test_mice, file = "data/cleaned/mice_model_m1.RData")
# imputed_data <- mice::complete(test_mice, action = 1)
