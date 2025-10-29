
# Author: Esha Teware
# Description:
#   This script merges SBA loan data with state-level macroeconomic indicators:
#   - GDP (BEA)
#   - FEMA disaster declarations
#   - Unemployment rate (BLS)
#   Final output: sba_loans_with_gdp_disasters_unemployment.csv



# 0️⃣ Load Required Libraries

library(tidyverse)
library(usdata)
library(readxl)

sba  <- read_csv("main.csv")
gdp  <- read_csv("gdp.csv")
fema <- read_csv("dd.csv")


#  FEMA DATA: Create State-Year Level Disaster Counts

fema_clean <- fema %>%
  group_by(state, fyDeclared) %>%
  summarise(DisasterCount = n(), .groups = "drop") %>%
  rename(State = state, Year = fyDeclared)


#  SBA DATA: Fix Year Format (19 → 2019, etc.)

sba <- sba %>%
  mutate(year = case_when(
    year == 19 ~ 2019,
    year == 20 ~ 2020,
    year == 21 ~ 2021,
    year == 22 ~ 2022,
    TRUE ~ year
  ))


# GDP DATA: Clean and Reshape (2019–2022)

year_cols <- grep("^\\d{4}$", names(gdp), value = TRUE)

gdp_fixed <- gdp %>%
  mutate(across(all_of(year_cols), as.numeric))  # make all year columns numeric

gdp_clean <- gdp_fixed %>%
  filter(LineCode == 1, GeoName != "United States *") %>%
  pivot_longer(
    cols = all_of(year_cols),
    names_to = "Year",
    values_to = "GDP"
  ) %>%
  select(State = GeoName, Year, GDP) %>%
  mutate(
    Year  = as.numeric(Year),
    GDP   = as.numeric(GDP),
    State = state2abbr(str_trim(State))
  ) %>%
  filter(!is.na(State), Year %in% 2019:2022)


# UNEMPLOYMENT DATA: Clean Excel File (anun.xlsx)

unemp_raw <- read_excel("anun.xlsx", sheet = "2000-2024", skip = 4)

first_col  <- names(unemp_raw)[1]
second_col <- names(unemp_raw)[41]

left_half  <- unemp_raw %>% select(StateName = all_of(first_col), 2:39)
right_half <- unemp_raw %>% select(StateName2 = all_of(second_col), 42:75)

unemp_combined <- bind_rows(
  left_half %>% rename(StateName = StateName),
  right_half %>% rename(StateName = StateName2)
) %>%
  fill(StateName, .direction = "down")

unemp_clean <- unemp_combined %>%
  pivot_longer(
    cols = -StateName,
    names_to = "Year",
    values_to = "Unemployment_rate",
    values_drop_na = TRUE
  ) %>%
  mutate(
    Year = as.numeric(Year),
    State = state2abbr(StateName),
    Unemployment_rate = as.numeric(Unemployment_rate)
  ) %>%
  filter(!is.na(State), Year %in% 2019:2022)

# Quick Check
unique(unemp_clean$State)
table(unemp_clean$Year)
summary(unemp_clean$Unemployment_rate)


#  MERGE GDP + FEMA

gdp_fema_merged <- gdp_clean %>%
  left_join(fema_clean, by = c("State", "Year"))

# Check
glimpse(gdp_fema_merged)
count(gdp_fema_merged)

gdp_fema_merged %>%
  group_by(Year) %>%
  summarise(
    avg_GDP = mean(GDP, na.rm = TRUE),
    avg_DisasterCount = mean(DisasterCount, na.rm = TRUE),
    num_states = n_distinct(State)
  )


#  MERGE SBA WITH GDP + FEMA
sba_merged <- sba %>%
  left_join(
    gdp_fema_merged,
    by = c("Damaged Property State Code" = "State", "year" = "Year")
  )

# Check merged results
summary(sba_merged$GDP)
summary(sba_merged$DisasterCount)

sba_merged %>%
  group_by(year) %>%
  summarise(
    loans = n(),
    avg_gdp = mean(GDP, na.rm = TRUE),
    avg_disasters = mean(DisasterCount, na.rm = TRUE)
  )



#  MERGE UNEMPLOYMENT RATE INTO SBA DATASET

sba_final <- sba_merged %>%
  left_join(
    unemp_clean %>%
      select(State, Year, Unemployment_rate),
    by = c("Damaged Property State Code" = "State", "year" = "Year")
  )

# Check merge summary
sba_final %>%
  summarise(
    total_rows = n(),
    missing_unemp = sum(is.na(Unemployment_rate)),
    avg_unemp = mean(Unemployment_rate, na.rm = TRUE)
  )


#  FINAL SUMMARY BY YEAR
sba_final %>%
  group_by(year) %>%
  summarise(
    loans = n(),
    avg_gdp = mean(GDP, na.rm = TRUE),
    avg_disasters = mean(DisasterCount, na.rm = TRUE),
    avg_unemp = mean(Unemployment_rate, na.rm = TRUE)
  )

# Save Final Combined Dataset
write_csv(sba_final, "sba_loans_with_gdp_disasters_unemployment.csv")


# End of Script
# Output:
#   sba_loans_with_gdp_disasters_unemployment.csv


