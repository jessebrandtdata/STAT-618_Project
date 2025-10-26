library(readxl)
library(tidyverse)

# getwd()


#i have .rproj open so working directory is project directory
# year <- 22
# file <- paste0("data/raw/disaster_loans/sba_disaster_loan_data_fy", year, ".xlsx")
# sheet <- paste0("FY", year, " Home")
# df <- read_excel(file, 
#                  sheet = sheet, range = cell_rows(c(5,NA)))
# 
# year
# file <- paste0("data/raw/disaster_loans/sba_disaster_loan_data_fy", year, ".xlsx")
# sheet <- paste0("FY", year, " Business")
# df <- read_excel(file, 
#                  sheet = sheet)

# can delete above

#following could probably be combined but there's only 2 so I think repeating myself is ok here

type <- "Home"
Home <- map(19:22, \(year) {
  file <- paste0("data/raw/disaster_loans/sba_disaster_loan_data_fy", year, ".xlsx")
  sheet <- paste0("FY", year, " ", type)
  df <- read_excel(file, 
                   sheet = sheet,
                   range = cell_rows(c(5,NA)))
  
  df <- df %>%
    mutate(year = year,
           loan_type = type)
  df
}) |>
  bind_rows()

type <- "Business"
Business <- map(19:22, \(year) {
  file <- paste0("data/raw/disaster_loans/sba_disaster_loan_data_fy", year, ".xlsx")
  sheet <- paste0("FY", year, " ", type)
  df <- read_excel(file, 
                   sheet = sheet,
                   range = cell_rows(c(5,NA)))
  
  df <- df %>%
    mutate(year = year,
           loan_type = type)
  df
}) |>
  bind_rows()

merged_df <- bind_rows(Home, Business)

write_csv(merged_df, "data/cleaned/sba_disaster_loans_2019_2022.csv")
