#install the package manager if you don't have it
if (!require("pacman")) install.packages("pacman")

#load the packages with the package manager (and install them if they are not installed)
pacman::p_load(readxl, tidyverse)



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

#write output to file
write_csv(merged_df, "data/cleaned/sba_disaster_loans_2019_2022.csv")

### THIS IS WHERE THE OTHER CLEANING CODE SHOULD GO
# unless it takes a long time to run
# nice to be able to run just one script to get the fully cleaned data from the raw.








#choose a filename for the final dataset?
