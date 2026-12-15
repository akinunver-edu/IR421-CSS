# 01  From events to words ----
# Run each block in RStudio. Select the ACLED CSV when asked.
# Install once by removing the # from the next four lines.
# install.packages(c("readr", "dplyr", "tidyr", "ggplot2",
#   "tidytext", "maps", "igraph", "ggraph", "ggrepel",
#   "plotly", "leaflet", "visNetwork", "stringr",
#   "topicmodels", "reshape2"))

library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(tidytext)
library(igraph)
library(ggraph)
library(plotly)
library(leaflet)
library(visNetwork)

theme_set(theme_minimal(base_size = 13))
teal <- "#007F83"
navy <- "#10243B"

events <- read_csv(file.choose())
glimpse(events)
count(events, country, sort = TRUE)
count(events, event_type, sort = TRUE)
range(events$event_date)

# Each row was an event. Each row below is a word occurrence.
tokens <- events |>
  select(event_id_cnty, event_type, notes) |>
  unnest_tokens(word, notes)

head(tokens, 12)

# Remove common English words and dates at the start of notes.
dates <- c(1:31, 2024, 2025, tolower(month.name))

words <- tokens |>
  anti_join(stop_words, by = "word") |>
  filter(!word %in% dates) |>
  filter(!word %in% c("al", "casualties", "unknown", "coded"))

# 02  What does a word count measure? ----
# A note can mention the same word more than once.
frequencies <- words |>
  group_by(word) |>
  summarise(mentions = n(),
            reports = n_distinct(event_id_cnty)) |>
  arrange(desc(mentions))

top_words <- head(frequencies, 20)
top_words

# A longer bar means more mentions. Put the largest on top.
word_plot <- ggplot(top_words,
  aes(x = mentions, y = reorder(word, mentions))) +
  geom_col(fill = teal) +
  labs(title = "Frequent words in ACLED notes",
       x = "Mentions", y = NULL)

word_plot

# Run this line. Hover over a bar in the Viewer.
ggplotly(word_plot)

# Now build a tooltip that answers a second question.
# How many distinct events contain the word?
top_words <- top_words |>
  mutate(details = paste(word, "<br>Mentions:", mentions,
                         "<br>Events:", reports))

interactive_words <- plot_ly(
  top_words,
  x = ~mentions, y = ~reorder(word, mentions),
  type = "bar", orientation = "h",
  text = ~details, hoverinfo = "text", textposition = "none",
  marker = list(color = "#45DCC4")
)

interactive_words |>
  plotly::layout(paper_bgcolor = navy, plot_bgcolor = 'white',
                 font = list(color = "white"),
                 xaxis = list(title = "Mentions"),
                 yaxis = list(title = "", automargin = TRUE))

# Find a word with more mentions than events. Explain the gap.

# 03  Which words distinguish event types? ----
# Combine all notes for each event type into one document.
word_counts <- words |>
  count(event_type, word, sort = TRUE)

# TF-IDF discounts words that occur in many documents.
scores <- word_counts |>
  bind_tf_idf(word, event_type, n)

distinctive <- scores |>
  group_by(event_type) |>
  slice_max(tf_idf, n = 5, with_ties = FALSE) |>
  ungroup() |>
  arrange(event_type, desc(tf_idf))

print(distinctive, n = 30)

# A word can rank differently in two panels.
# Give each event type its own highest-to-lowest order.
distinctive <- distinctive |>
  mutate(rank_word = reorder_within(word, tf_idf, event_type))

score_plot <- ggplot(distinctive,
                     aes(x = tf_idf, y = rank_word)) +
  geom_col(fill = teal) +
  scale_y_reordered() +
  facet_wrap(~event_type, scales = "free_y", ncol = 2) +
  labs(x = "TF-IDF", y = NULL, title = "Distinctive words")

score_plot

# Make the event types clickable in the legend.
# Hover to compare each score with its raw word count.
plot_ly(distinctive, x = ~tf_idf, y = ~word,
        color = ~event_type, type = "scatter", mode = "markers",
        marker = list(size = 12),
        text = ~paste("Mentions:", n)) |>
  plotly::layout(xaxis = list(title = "TF-IDF"),
                 yaxis = list(title = "", automargin = TRUE))

# Double-click Protests in the legend. Compare with Battles.
# How many events supplied each vocabulary on page 1?

# 04  Where were events recorded? ----
# map_data reads country outlines from the maps package.
world <- map_data("world")

region <- ggplot() +
  geom_polygon(data = world, aes(long, lat, group = group),
               fill = "#E5EDF0", colour = "#8297AA",
               linewidth = 0.3) +
  coord_quickmap(xlim = c(25, 64), ylim = c(12, 42)) +
  labs(x = "Longitude", y = "Latitude")

region

# A dot is an event. Many events can share a single location.
region +
  geom_point(data = events,
             aes(longitude, latitude, colour = event_type),
             size = 0.8, alpha = 0.45) +
  guides(colour = guide_legend(
    override.aes = list(size = 4, alpha = 1))) +
  labs(colour = "Event type", title = "Recorded events")

# Count events inside cells measuring 0.35 degrees on each side.
# A logarithmic colour scale makes smaller counts visible.
region +
  geom_bin_2d(data = events, aes(longitude, latitude),
              binwidth = c(0.35, 0.35)) +
  scale_fill_viridis_c(trans = "log10") +
  labs(fill = "Events", title = "Events per grid cell")

# Prepare one row per coordinate pair for the interactive map.
sites <- events |>
  group_by(longitude, latitude) |>
  summarise(place = first(location),
            total = n(),
            deaths = sum(fatalities, na.rm = TRUE),
            .groups = "drop")

nrow(sites)
sum(sites$total)

# Why does the first number differ from the second?

# 05  Build a map with switchable layers ----
# The Viewer needs internet access for the background tiles.
# First, make a map that students can pan and zoom.
basemap <- leaflet(sites) |>
  addProviderTiles("OpenTopoMap") |>
  fitBounds(25, 12, 64, 42)

basemap

# Hover for a place name. Click for counts at that coordinate.
# Square roots make circle area proportional to event counts.
event_layer <- basemap |>
  addCircleMarkers(
    lng = ~longitude, lat = ~latitude,
    radius = ~sqrt(total), color = "red",
    fillOpacity = 0.65, stroke = FALSE,
    label = ~place, group = "Events",
    popup = ~paste(place, "<br>Events:", total,
                   "<br>Reported fatalities:", deaths)
  )

event_layer

# Add a second layer. Hide coordinates with zero fatalities.
fatal_sites <- sites |>
  filter(deaths > 0)

event_layer |>
  addCircleMarkers(
    data = fatal_sites,
    lng = ~longitude, lat = ~latitude,
    radius = ~sqrt(deaths),
    color = "gold", fillColor = "gold",
    fillOpacity = 0.7, stroke = FALSE,
    label = ~place, group = "Reported fatalities",
    popup = ~paste(place,
                   "<br>Reported fatalities:", deaths)
  ) |>
  addLayersControl(
    baseGroups = c("Reported fatalities", "Events"),
    options = layersControlOptions(collapsed = FALSE)
  ) |>
  hideGroup("Events")

# Switch layers without changing the zoom. What changes?
# A coordinate may represent several nearby places.

# 06  When did the pattern change? ----
# The class extract starts on a Saturday. Each interval here
# runs from Saturday through Friday, giving 52 complete weeks.
first_day <- min(events$event_date)

weekly <- events |>
  mutate(days = as.numeric(event_date - first_day),
         week = first_day + 7 * floor(days / 7)) |>
  count(week, event_type) |>
  complete(week, event_type, fill = list(n = 0))

head(weekly)
sum(weekly$n)

# complete() fills missing combinations with zero events.
# Without those rows a line can jump over an empty week.
weekly_plot <- ggplot(weekly,
                      aes(week, n, colour = event_type)) +
  geom_line(linewidth = 0.8) +
  labs(x = NULL, y = "Recorded events", colour = "Type")

weekly_plot

# Create one interactive line per event type.
trend <- plot_ly(weekly, x = ~week, y = ~n,
                 color = ~event_type,
                 type = "scatter", mode = "lines")

trend

# Add a slider so the reader controls the time window.
trend |>
  plotly::layout(
    hovermode = "x unified",
    xaxis = list(title = "Week beginning",
                 rangeslider = list(visible = TRUE)),
    yaxis = list(title = "Events"),
    legend = list(orientation = "h", y = 1.2)
  )

# Isolate one event type by double-clicking its legend entry.
# Drag the slider handles. Do the peaks occur in the same week?

# 07  From two actors to one edge ----
# A link means two actors appear in the same recorded event.
# Keep only events with two distinct named actors.
pairs <- events |>
  select(actor1, actor2) |>
  drop_na() |>
  filter(actor1 != actor2)

head(pairs)

# Alphabetical order makes A with B and B with A one pair.
ordered_pairs <- pairs |>
  mutate(from = pmin(actor1, actor2),
         to = pmax(actor1, actor2))

head(ordered_pairs)

# Weight counts shared events. Keep the more frequent pairs.
edges <- ordered_pairs |>
  count(from, to, name = "weight", sort = TRUE) |>
  filter(weight >= 30)

head(edges)

network <- graph_from_data_frame(edges, directed = FALSE)
vcount(network)  # 74 actors
ecount(network)  # 94 pairs

# Draw the same actors around a ring. Try another layout.
ggraph(network, layout = "fr") +
  geom_edge_link(alpha = 0.35) +
  geom_node_point(colour = teal, size = 3) +
  coord_fixed() +
  theme_void()

# Equal pull keeps actors in frequent pairs visually distinct.
set.seed(421)
pull <- rep(1, ecount(network))
positions <- create_layout(network, layout = "fr",
                           weights = pull)

# The next figures reuse these positions for comparison.

# 08  Where do actors appear in the record? ----
# Put actor1 and actor2 in one column, keeping coordinates.
appearances <- events |>
  select(event_id_cnty, longitude, latitude, actor1, actor2) |>
  pivot_longer(c(actor1, actor2), names_to = "role",
               values_to = "actor")

head(appearances)
actor_names <- V(network)$name

# Use all events mentioning each retained actor.
places <- appearances |>
  filter(actor %in% actor_names) |>
  distinct(event_id_cnty, actor, longitude, latitude) |>
  group_by(actor) |>
  summarise(lon = mean(longitude), lat = mean(latitude),
            total = n())

# A line needs a start and an end. Look up each separately.
starts <- places |>
  select(from = actor, start_lon = lon, start_lat = lat)

ends <- places |>
  select(to = actor, end_lon = lon, end_lat = lat)

links <- edges |>
  left_join(starts, by = "from") |>
  left_join(ends, by = "to")

head(links)

region +
  geom_segment(data = links,
               aes(start_lon, start_lat,
                   xend = end_lon, yend = end_lat),
               colour = "#AF4E37", alpha = 0.55) +
  geom_point(data = places, aes(lon, lat, size = total),
             colour = navy) +
  labs(size = "Events", title = "Average event locations")

# A dot averages event locations. A line shows shared events.
# Can you infer where an actor is based or travelled from this?

# 09  Degree and betweenness ----
# A thicker line means the pair shared more events.
drawing <- ggraph(positions) +
  geom_edge_link(aes(width = weight), alpha = 0.5) +
  scale_edge_width(range = c(0.5, 3), guide = "none") +
  scale_x_continuous(expand = expansion(mult = 0.17)) +
  scale_y_continuous(expand = expansion(mult = 0.12)) +
  theme_void()

positions$label <- stringr::str_wrap(positions$name, 25)
drawing +
  geom_node_point(colour = teal, size = 3) +
  geom_node_text(data = positions, aes(label = label),
                 repel = TRUE, size = 3, colour = "black",
                 seed = 421, max.overlaps = Inf)

# Degree counts distinct neighbours. Betweenness measures
# how often an actor lies on shortest paths between others.
# weights = NA makes each line count as one step.
neighbours <- degree(network)
bridges <- betweenness(network, weights = NA)

positions$degree_n <- neighbours[positions$name]
positions$bridge_n <- bridges[positions$name]

# Keep just six labels so the figure stays readable.
most_ties <- positions |>
  arrange(desc(degree_n)) |>
  head(6)

drawing +
  geom_node_point(data = positions, aes(size = degree_n),
                  colour = teal) +
  ggrepel::geom_label_repel(data = most_ties,
    aes(x, y, label = label), seed = 421, size = 3) +
  labs(size = "Degree")

most_bridges <- positions |>
  arrange(desc(bridge_n)) |>
  head(6)

drawing +
  geom_node_point(data = positions, aes(size = bridge_n),
                  colour = "#AE4C29") +
  ggrepel::geom_label_repel(data = most_bridges,
    aes(x, y, label = label), seed = 421, size = 3) +
  labs(size = "Betweenness")

# 10  Build a searchable network ----
# Louvain uses the shared event counts stored in weight.
set.seed(421)
groups <- cluster_louvain(network)
group_ids <- membership(groups)
positions$community <- factor(group_ids[positions$name])
modularity(groups)

drawing +
  geom_node_point(data = positions, aes(colour = community),
                  size = 4) +
  geom_node_text(data = positions,
                 aes(label = label, colour = community),
                 repel = TRUE, size = 2.8, seed = 421,
                 max.overlaps = Inf) +
  labs(colour = "Group", title = "Louvain communities")

# visNetwork matches each id to names in from and to.
# Hover over a node to see both centrality measures.
nodes <- tibble(
  id = actor_names, label = actor_names,
  group = as.character(group_ids),
  value = as.numeric(neighbours),
  title = paste(actor_names, "<br>Degree:", neighbours,
                "<br>Betweenness:", round(bridges, 1))
)

connections <- edges |>
  mutate(value = weight,
         title = paste("Shared events:", weight))

# First try dragging a node. Then add search and highlighting.
viewer <- visNetwork(nodes, connections, height = "600px",
                     background = "white")

viewer

viewer |>
  visNodes(font = list(color = "black", size = 16)) |>
  visEdges(color = list(color = "grey", highlight = "gold")) |>
  visOptions(highlightNearest = TRUE, nodesIdSelection = TRUE)

# Select Civilians (Syria). Why would calling its group an
# alliance misrepresent what these connections measure?

# 11  Optional exercise on topic modelling ----
library(topicmodels)
library(reshape2)

# Sample events first so each selected note stays intact.
set.seed(421)
sample_events <- slice_sample(events, n = 3000)

sample_words <- words |>
  semi_join(sample_events, by = "event_id_cnty") |>
  count(event_id_cnty, word)

# Each matrix row is an event and each column is a word.
word_matrix <- cast_dtm(sample_words, event_id_cnty, word, n)
word_matrix

# We choose six topics. The model estimates word probabilities.
topics <- LDA(word_matrix, k = 6, control = list(seed = 421))
terms(topics, 8)

# tidy() calls each word term and its probability beta.
topic_words <- tidy(topics) |>
  group_by(topic) |>
  slice_max(beta, n = 8, with_ties = FALSE) |>
  ungroup() |>
  arrange(topic, desc(beta))

head(topic_words)

# Order each topic independently, as we did for TF-IDF.
topic_words <- topic_words |>
  mutate(rank_term = reorder_within(term, beta, topic))

topic_plot <- ggplot(topic_words,
                     aes(x = beta, y = rank_term)) +
  geom_col(fill = teal) +
  scale_y_reordered() +
  facet_wrap(~topic, scales = "free_y", ncol = 2,
             labeller = label_both) +
  labs(x = "Word probability within topic", y = NULL)

topic_plot

# Name each topic. Did the model ever see an event type?
