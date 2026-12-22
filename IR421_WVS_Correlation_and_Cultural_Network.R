# IR421 | Correlation and the cultural similarity network
# Unzip the two WVS CSV files. Wave 7 is the main dataset; Wave 1 is used at the end.
# install.packages(c("tidyverse", "igraph", "ggraph", "ggrepel"))
library(tidyverse)
library(igraph)
library(ggraph)
library(ggrepel)

# 1. Import Wave 7 and select the variables ----
message("Select the Wave 7 CSV file")
WVS_wave7 <- read_delim(file.choose(), delim = ",", locale = locale(decimal_mark = "."),
                       na = c("", " ", "NA"), trim_ws = TRUE, show_col_types = FALSE)
dim(WVS_wave7)
WVS_wave7_selected <- WVS_wave7 %>%
  select(B_COUNTRY_ALPHA, A_YEAR, SACSECVAL, RESEMAVAL, Q49, Q50, Y002)
WVS_wave7_renamed <- WVS_wave7_selected %>%
  rename(country = B_COUNTRY_ALPHA, year = A_YEAR, secular_values = SACSECVAL,
         emancipative_values = RESEMAVAL, life_satisfaction = Q49,
         financial_satisfaction = Q50, value_priority = Y002)
View(WVS_wave7_renamed)
# Secular and emancipative values: 0-1; life and financial satisfaction: 1-10.
# Y002: 1 = materialist, 2 = mixed, 3 = postmaterialist.

# 2. Descriptive statistics and individual-level correlation ----
# Use the same complete, valid responses for all four correlations.
WVS_Turkey <- WVS_wave7_renamed %>% filter(country == "TUR")
WVS_Turkey_correlation <- WVS_Turkey %>%
  select(secular_values, emancipative_values, life_satisfaction, financial_satisfaction)
WVS_Turkey_correlation <- WVS_Turkey_correlation %>%
  filter(between(secular_values, 0, 1), between(emancipative_values, 0, 1),
         between(life_satisfaction, 1, 10), between(financial_satisfaction, 1, 10))
WVS_Turkey_statistics <- WVS_Turkey_correlation %>%
  summarise(respondents = n(), mean = mean(emancipative_values),
            median = median(emancipative_values), sd = sd(emancipative_values),
            IQR = IQR(emancipative_values))
View(WVS_Turkey_statistics)

# Pearson correlation measures direction and strength of linear association, from -1 to +1.
cor(WVS_Turkey_correlation$life_satisfaction, WVS_Turkey_correlation$financial_satisfaction)
WVS_correlation_matrix <- cor(WVS_Turkey_correlation)
round(WVS_correlation_matrix, 2)
ggplot(WVS_Turkey_correlation, aes(x = secular_values, y = emancipative_values)) +
  geom_point(colour = "steelblue", alpha = 0.2) +
  labs(x = "Secular values (0-1)", y = "Emancipative values (0-1)", title = "Turkey: individual responses") +
  theme_minimal()
# Jitter slightly separates overlapping responses on the discrete 1-10 scales.
ggplot(WVS_Turkey_correlation, aes(x = financial_satisfaction, y = life_satisfaction)) +
  geom_jitter(width = 0.12, height = 0.12, colour = "steelblue", alpha = 0.2) +
  labs(x = "Financial satisfaction (1-10)", y = "Life satisfaction (1-10)") +
  theme_minimal()
# Correlation does not demonstrate causation.

# 3. Aggregate individual values into country-level averages ----
# Use both valid values indices, without requiring answers to satisfaction questions.
WVS_valid_values <- WVS_wave7_renamed %>%
  filter(between(secular_values, 0, 1), between(emancipative_values, 0, 1))
WVS_country_values <- WVS_valid_values %>% group_by(country) %>%
  summarise(respondents = n(), mean_secular = mean(secular_values),
            mean_emancipative = mean(emancipative_values), .groups = "drop")
View(WVS_country_values)
cor(WVS_country_values$mean_secular, WVS_country_values$mean_emancipative)
# The unit of analysis has changed: these are country/territory averages, not individuals.

# 4. Build a cultural similarity network ----
# Each country has two coordinates. Euclidean distance measures how far apart they are.
# Correlation and Euclidean distance measure different things.
WVS_coordinates <- WVS_country_values %>% select(mean_emancipative, mean_secular)
WVS_coordinates <- as.matrix(WVS_coordinates)
rownames(WVS_coordinates) <- WVS_country_values$country
WVS_distance_matrix <- as.matrix(dist(WVS_coordinates))
View(WVS_distance_matrix)
# A 1 indicates similar values; a 0 indicates no edge. Remove links to self with diag().
WVS_distance_threshold <- 0.05
WVS_adjacency_matrix <- ifelse(WVS_distance_matrix <= WVS_distance_threshold, 1, 0)
diag(WVS_adjacency_matrix) <- 0
View(WVS_adjacency_matrix)
WVS_network <- graph_from_adjacency_matrix(WVS_adjacency_matrix, mode = "undirected")
vcount(WVS_network)
ecount(WVS_network)

# 5. Detect and visualise cultural communities ----
# Louvain detects groups of densely interconnected nodes. Degree counts a node's edges.
set.seed(421)
WVS_communities <- cluster_louvain(WVS_network)
WVS_community_ids <- membership(WVS_communities)
V(WVS_network)$community <- factor(WVS_community_ids)
V(WVS_network)$connections <- degree(WVS_network)
set.seed(421)
ggraph(WVS_network, layout = "fr") +
  geom_edge_link(colour = "grey65", alpha = 0.4) +
  geom_node_point(aes(colour = community, size = connections)) +
  geom_node_text(aes(label = name), repel = TRUE, max.overlaps = Inf, size = 3) +
  labs(title = "Cultural similarity network", colour = "Community", size = "Degree") +
  theme_graph()

# 6. Display the network communities in cultural value space ----
# Match community membership to country codes using the names of the membership vector.
WVS_country_values$community <- factor(WVS_community_ids[WVS_country_values$country])
ggplot(WVS_country_values, aes(x = mean_emancipative, y = mean_secular, colour = community, label = country)) +
  geom_point(size = 3) +
  geom_text_repel(size = 3, max.overlaps = Inf) +
  coord_equal() +
  labs(x = "Mean emancipative values", y = "Mean secular values", colour = "Community") +
  theme_minimal()
# Try 0.04 or 0.06 as the distance threshold and rerun from Section 4.

# 7. Brief extension: cultural change between Wave 1 and Wave 7 ----
# Same import command, different separator and decimal mark. S025 ends with survey year.
message("Select the Wave 1 CSV file")
WVS_wave1 <- read_delim(file.choose(), delim = ";", locale = locale(decimal_mark = ","),
                       na = c("", " ", "NA"), trim_ws = TRUE, show_col_types = FALSE)
WVS_wave1_selected <- WVS_wave1 %>% select(COUNTRY_ISO, S025, Y002)
WVS_wave1_renamed <- WVS_wave1_selected %>% rename(country = COUNTRY_ISO, value_priority = Y002)
WVS_wave1_renamed <- WVS_wave1_renamed %>% mutate(year = S025 %% 10000)
# %% 10000 gives the last four digits of S025 (321984 becomes 1984).
WVS_wave1_priorities <- WVS_wave1_renamed %>% select(country, year, value_priority)
WVS_wave7_priorities <- WVS_wave7_renamed %>% select(country, year, value_priority)
WVS_wave1_priorities <- WVS_wave1_priorities %>% filter(value_priority %in% 1:3)
WVS_wave7_priorities <- WVS_wave7_priorities %>% filter(value_priority %in% 1:3)
# Keep only countries with valid answers in both waves, not all Wave 7 countries.
WVS_shared_countries <- intersect(WVS_wave1_priorities$country, WVS_wave7_priorities$country)
WVS_combined_priorities <- bind_rows(WVS_wave1_priorities, WVS_wave7_priorities)
WVS_comparable_priorities <- WVS_combined_priorities %>% filter(country %in% WVS_shared_countries)
WVS_priority_counts <- WVS_comparable_priorities %>% group_by(country, year) %>%
  summarise(respondents = n(), postmaterialists = sum(value_priority == 3), .groups = "drop")
WVS_priority_summary <- WVS_priority_counts %>%
  mutate(postmaterialist_pct = 100 * postmaterialists / respondents)
ggplot(WVS_priority_summary, aes(x = year, y = postmaterialist_pct, colour = country)) +
  geom_line() + geom_point(size = 3) +
  labs(x = "Survey year", y = "Postmaterialist respondents (%)") + theme_minimal()
# Four countries have valid Y002 data in both supplied files: ARG, JPN, KOR, MEX.
# Lines connect two survey endpoints, not annual observations or the same respondents.
# All estimates are unweighted. The two Welzel indices are NOT the official map scores.
# Underlying calculations checked on the supplied CSVs; R execution remains untested.
