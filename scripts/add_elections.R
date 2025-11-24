pacman::p_load(readxl, tidyverse)

#Source: https://www.fec.gov/introduction-campaign-finance/election-results-and-voting-information/

votes_2016 <- read_excel("data/raw/federalelections2016.xlsx",
                         sheet = "Table 2. Electoral &  Pop Vote",
                         range = cell_rows(c(4,55)))

votes_2020 <- read_excel("data/raw/federalelections2020.xlsx",
                         sheet = "3. Table 2 Electoral & Pop Vote",
                         range = cell_rows(c(4,55)))

#
names(votes_2016) <- paste0(c("state", "trump_electoral_votes", "clinton_electoral_votes", "trump_popular_votes",
                       "clinton_popular_votes", "other_popular_votes","total_votes"), "_2016")
names(votes_2020) <- paste0(c("state", "biden_electoral_votes", "trump_electoral_votes", "biden_popular_votes",
                       "trump_popular_votes", "other_popular_votes","total_votes"), "_2020")

votes_2016$state_2016 <- gsub("\\*", "", votes_2016$state_2016)
votes_2020$state_2020 <- gsub("\\*", "", votes_2020$state_2020)

elections_data <- votes_2016 %>%
  left_join(votes_2020, by = join_by(state_2016 == state_2020)) %>%
  rename(state = state_2016)

#NAs here are definitely zeroes; they are just the number of electoral votes for the loser

elections_data <- elections_data %>%
  mutate(across(trump_electoral_votes_2016:clinton_electoral_votes_2016, parse_number)) %>%
  mutate(across(where(is.numeric), ~replace_na(.x, 0))) %>%
  mutate(trump_margin_2016 = (trump_popular_votes_2016 - clinton_popular_votes_2016),
         biden_margin_2020 = (biden_popular_votes_2020 - trump_popular_votes_2020))

df <- read_csv("data/cleaned/full_disaster_dataset.csv")
final_df <- df %>%
  left_join(elections_data, by = join_by(`Damaged Property State Code` == state))

final_df <- final_df %>%
  mutate(relevant_d_margin = ifelse(year %in% c(2019, 2020), -trump_margin_2016, biden_margin_2020))

#write output to file
write_csv(final_df, "data/cleaned/full_disaster_dataset.csv")

