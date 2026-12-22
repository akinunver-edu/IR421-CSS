[README.md](https://github.com/user-attachments/files/36733224/README.md)
# IR421 — Computational Social Science

**Özyeğin University | Dr. Akin Ünver**

R scripts and teaching materials for IR421 Computational Social Science, an undergraduate course introducing computational research methods in the study of politics, international relations and social behaviour.

The course assumes little or no prior programming experience. Students work with established social science datasets, learn how to translate research questions into computational procedures, and examine the theoretical and methodological assumptions behind their results. The emphasis is on reproducible analysis and substantive interpretation alongside programming proficiency.

## Repository contents

| R script | Subject | Methods |
| --- | --- | --- |
| [IR421_ACLED_Revised.R](IR421_ACLED_Revised.R) | Political violence and conflict event data | Text analysis, GIS, temporal analysis and network analysis |
| [IR421_WVS_Correlation_and_Cultural_Network.R](IR421_WVS_Correlation_and_Cultural_Network.R) | Political culture, survey research and cultural change | Descriptive statistics, correlation, country-level aggregation, similarity networks and longitudinal comparison |

The repository currently contains the scripts accompanying these two lectures. Each script is organised into sequential, commented sections intended to be executed during the lecture or independently in RStudio.

## 1. Political violence and conflict event data (ACLED)

[Open the ACLED script](IR421_ACLED_Revised.R)

This exercise uses data from the [Armed Conflict Location & Event Data (ACLED)](https://acleddata.com/) project to examine the spatial, temporal and relational dimensions of political violence. The classroom dataset comprises 43,217 recorded events across 15 Middle Eastern countries between December 2024 and December 2025.

The analysis covers:

- Tokenisation of event descriptions, stop-word removal and word frequency analysis.
- TF-IDF to identify distinctive vocabulary across event types.
- Point maps, spatial density plots and interactive maps with selectable layers.
- Weekly event counts and interactive time-series visualisation.
- Construction of weighted actor networks using shared event records.
- Spatial visualisation of actor networks, network layouts, degree and betweenness centrality, and Louvain community detection.
- An introductory exercise in latent Dirichlet allocation (LDA) topic modelling.

Each event is a reported incident rather than a complete observation of all violence in a given location. Consequently, the results reflect the conditions of reporting as well as the underlying phenomena. Network edges represent actors recorded together in events; they do not necessarily indicate cooperation or alliance.

**Data requirements:** Download an ACLED CSV export from the [ACLED website](https://acleddata.com/). Retain the original field names, including `event_id_cnty`, `event_date`, `country`, `event_type`, `notes`, `latitude`, `longitude`, `fatalities`, `actor1` and `actor2`. Select the CSV when prompted by RStudio. If using a different geographic or temporal sample, review the script's network edge-weight threshold and date-related filtering.

## 2. Correlation and cultural similarity networks (WVS)

[Open the WVS script](IR421_WVS_Correlation_and_Cultural_Network.R)

This exercise draws on the [World Values Survey (WVS)](https://www.worldvaluessurvey.org/) to examine relationships between secular values, emancipative values and materialist/postmaterialist priorities. Wave 7 is the main dataset; Wave 1 provides an earlier comparison of postmaterialist priorities.

The analysis covers:

- Importing survey data and identifying valid response ranges.
- Descriptive statistics for the Turkish sample: mean, median, standard deviation and interquartile range.
- Pearson correlations, correlation matrices, scatterplots and jitter plots.
- Aggregation from individual survey responses to country-level means.
- Euclidean distance, distance matrices and binary adjacency matrices.
- Construction of an undirected cultural similarity network.
- Degree centrality, Louvain community detection and Fruchterman–Reingold network visualisation.
- Comparing detected communities with the positions of countries in cultural value space.
- Sensitivity analysis using alternative distance thresholds.
- Comparing postmaterialist shares across Wave 1 (1981–1984) and Wave 7 (2017–2022).

Particular attention is given to the change in the unit of analysis when individual responses are aggregated. The network describes similarity in two measured value indices, rather than cultural contact or political alignment. The examples use unweighted estimates, and the two Welzel indices should not be confused with the official Inglehart–Welzel cultural map scores.

**Data requirements:** Download and extract the two WVS CSV files from the Data and Documentation section of the [WVS website](https://www.worldvaluessurvey.org/). Select Wave 7 first, followed by Wave 1 when prompted during the final section of the script.

| Dataset | Required source columns |
| --- | --- |
| Wave 7 | `B_COUNTRY_ALPHA`, `A_YEAR`, `SACSECVAL`, `RESEMAVAL`, `Q49`, `Q50`, `Y002` |
| Wave 1 | `COUNTRY_ISO`, `S025`, `Y002` |

The scripts expect the CSV formats used in class: comma-separated values with decimal points for Wave 7, and semicolon-separated values with decimal commas for Wave 1. Check your downloaded files and adjust the import parameters if necessary.

## Getting started

1. Install [R](https://cran.r-project.org/) and [RStudio Desktop](https://posit.co/download/rstudio-desktop/).
2. Download this repository using **Code → Download ZIP**, or clone it using Git:

   ```bash
   git clone https://github.com/akinunver-edu/IR421-CSS.git
   ```

3. Open the relevant R script in RStudio.
4. Install the packages once. The following command covers both scripts:

   ```r
   install.packages(c(
     "tidyverse", "tidytext", "topicmodels", "reshape2",
     "maps", "leaflet", "igraph", "ggraph", "ggrepel",
     "plotly", "visNetwork"
   ))
   ```

5. Run the script from the beginning, one section at a time, selecting the downloaded data files when prompted. On macOS, use **Command + Enter**; on Windows or Linux, use **Ctrl + Enter**.

After each section, inspect the objects created in the Environment pane and the results shown in the Console, Plots or Viewer panes. Try modifying a filter, aggregation rule, plot or network threshold and examine how the result changes.

## Learning objectives

By completing the exercises, students should be able to import and inspect empirical data, identify the unit of analysis, clean inconsistent or missing values, construct appropriate descriptive statistics and visualisations, and use text, geographic and network methods to investigate substantive research questions. Students should also be able to explain how their analytical decisions affect the scope and validity of their conclusions.

## Data access, citation and reuse

The underlying datasets are not included in this repository. Obtain them from their original providers and follow the applicable access, citation and redistribution requirements.

- [ACLED — data and documentation](https://acleddata.com/)
- [World Values Survey — data and documentation](https://www.worldvaluessurvey.org/)

The R scripts were prepared for IR421 teaching and are intended as instructional examples rather than publication-ready research pipelines. When adapting them for research, document the dataset version, geographic and temporal coverage, inclusion rules, package versions and analytical decisions. Cite the original data providers and any relevant methodological publications.

For attribution of these teaching materials:

> Ünver, Akin. *IR421 Computational Social Science: R Teaching Materials*. Özyeğin University. https://github.com/akinunver-edu/IR421-CSS

No software licence is currently specified in the repository.
