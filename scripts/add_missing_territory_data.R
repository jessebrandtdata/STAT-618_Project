

pacman::p_load(tidyverse)

df <- read_csv("data/cleaned/sba_loans_penultimate.csv")
fema <- read_csv("data/raw/desaster_declraction.csv")

#  FEMA DATA: Create State-Year Level Disaster Counts

fema_clean <- fema %>%
  group_by(state, fyDeclared) %>%
  summarise(DisasterCount = n(), .groups = "drop") %>%
  rename(State = state, Year = fyDeclared)


#Clean territory gdp data

territory_gdp <- read_csv("data/raw/TASUMMARY1__ALL_AREAS_2002_2022.csv")
territory_gdp <- territory_gdp |>
  filter(Description == "Gross domestic product (millions of current dollars)") #|>#just gdp rows

territory_gdp <- territory_gdp %>%
  pivot_longer(cols = "2019":"2022") %>%
  select(Year = name, tGDP = value, State = GeoName)#tGDP so it is easier to merge later

territory_gdp <- territory_gdp %>%
  mutate(
    Year  = as.numeric(Year),
    tGDP   = as.numeric(tGDP),
    State = case_match(State,
                       "American Samoa" ~ "AS",
                       "Guam" ~ "GU",
                       "Commonwealth of the Northern Mariana Islands" ~ "MP",
                       "Puerto Rico" ~ "PR",
                       "U.S. Virgin Islands" ~ "VI"))

## Merge

df <- df |>
  left_join(fema_clean, by = c("Damaged Property State Code" = "State", "year" = "Year"))

df <- df |>
  select(-DisasterCount.x) |>
  rename(DisasterCount = DisasterCount.y)

df <- df |>
  left_join(territory_gdp, by = c("Damaged Property State Code" = "State", "year" = "Year"))

df <- df |>
  mutate(GDP = ifelse(is.na(GDP), tGDP, GDP))

## alternate FEMA data - just checking if it's the same
additional1 <- read_csv("data/raw/DisasterDeclarationsSummaries.csv")

states <- additional1 |>
  group_by(state, fyDeclared) %>%
  summarise(DisasterCount = n(), .groups = "drop") %>%
  rename(State = state, Year = fyDeclared) |>
  filter(Year %in% c(2019:2022))

additional1 %>%
  filter(state == "MI", fyDeclared %in% c(2019:2022)) %>%
  distinct(fyDeclared)

## THIS MISSINGNESS is different - these should be zeroes, right???
## because there were no declared disasters that year

## Recode missing FEMA disaster types

df <- df |>
  mutate(incidentType = ifelse(is.na(incidentType) & is.na(`FEMA Disaster Number`), "No FEMA Declaration", incidentType))


## misc

df <- df |>
  select(-tGDP)#don't need this variable - it's in GDP now

# double check about this - but these should be 0 not NA. DisasterCount is based on 
# FEMA declarations, so if there are none, it should be 0.
df <- df |>
  mutate(DisasterCount = ifelse(is.na(DisasterCount), 0, DisasterCount))


