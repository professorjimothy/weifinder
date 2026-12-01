setwd(Sys.getenv("GITHUB_WORKSPACE"))

library(jsonlite)
library(knitr)

fred_url <- paste0("https://api.stlouisfed.org/fred/series/observations?series_id=WEI&file_type=json&api_key=", Sys.getenv("FRED_API_KEY"))
obs <- fromJSON(fred_url)$observations
obs <- obs[obs$value != ".", ]
latest <- data.frame(date = obs$date[nrow(obs)], value = as.numeric(obs$value[nrow(obs)]), captured = format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "America/New_York"))

dir.create("data", showWarnings = FALSE)
if (file.exists("data/wei_first_published.csv")) {
  first_pub <- read.csv("data/wei_first_published.csv", stringsAsFactors = FALSE)
} else {
  first_pub <- latest[0, ]
}
if (!(latest$date %in% first_pub$date)) {
  first_pub <- rbind(first_pub, latest)
  write.csv(first_pub, "data/wei_first_published.csv", row.names = FALSE)
}

resp <- read.csv("https://docs.google.com/spreadsheets/d/e/2PACX-1vQef0lV5pWsna4iOKjnsYtz2rYu7Oaz0phJjuQo9DPklMhqz7eIBNjnLVOCNAB5evuOqoUH1WF8j-lL/pub?gid=1947992678&single=true&output=csv", stringsAsFactors = FALSE)
resp <- resp[, 1:4]
names(resp) <- c("timestamp", "first", "last", "forecast")
if (file.exists("data/all_forecasts.csv")) {
  archive <- read.csv("data/all_forecasts.csv", stringsAsFactors = FALSE)
  resp <- rbind(archive, resp)
}
resp <- resp[!duplicated(resp), ]
write.csv(resp, "data/all_forecasts.csv", row.names = FALSE)
resp$time <- as.POSIXct(resp$timestamp, format = "%m/%d/%Y %H:%M:%S", tz = "America/New_York")
resp$forecast <- as.numeric(resp$forecast)
resp <- resp[!is.na(resp$time) & !is.na(resp$forecast), ]
resp$name <- paste(trimws(resp$first), trimws(resp$last))
resp$day <- as.Date(format(resp$time, "%Y-%m-%d"))
resp$gap <- (4 - as.POSIXlt(resp$day)$wday) %% 7
resp$gap <- ifelse(resp$gap == 0, 7, resp$gap)
resp$obs_date <- as.character(resp$day + resp$gap - 5)
resp <- resp[order(resp$time), ]
resp <- resp[!duplicated(paste(resp$name, resp$obs_date), fromLast = TRUE), ]

scored <- merge(resp, first_pub, by.x = "obs_date", by.y = "date")
scored$error <- abs(scored$forecast - scored$value)

css <- "<meta charset='utf-8'><style>body{font-family:Georgia,serif;margin:8px}table{border-collapse:collapse;margin:auto}th,td{padding:4px 14px;text-align:center;border-bottom:1px solid #ccc}</style>"
if (nrow(scored) > 0) {
  last_obs <- max(scored$obs_date)
  week <- scored[scored$obs_date == last_obs, ]
  week <- week[order(week$error), ]
  week_tab <- data.frame(Rank = rank(week$error, ties.method = "min"), Name = week$name, Forecast = week$forecast, Actual = week$value, Error = round(week$error, 2))
  season <- aggregate(error ~ name, data = scored, FUN = mean)
  season$weeks <- aggregate(error ~ name, data = scored, FUN = length)$error
  season <- season[order(season$error), ]
  season_tab <- data.frame(Rank = rank(season$error, ties.method = "min"), Name = season$name, Weeks = season$weeks, AvgError = round(season$error, 2))
  page <- c(css, paste0("<h3>Latest release: week ending ", last_obs, "</h3>"), kable(head(week_tab, 50), format = "html", row.names = FALSE), "<h3>All-Time Forecasters</h3>", kable(head(season_tab, 10), format = "html", row.names = FALSE))
} else {
  page <- c(css, "<p>No scored forecasts yet.</p>")
}
writeLines(page, "docs/leaderboard.html")
