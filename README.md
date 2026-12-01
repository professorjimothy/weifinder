# WEIfinder

A weekly forecasting game for the Weekly Economic Index (WEI). Players guess the next WEI reading before Thursday's release, and a leaderboard ranks them by absolute forecast error. The WEI is built by Lewis, Mertens, and Stock, published by the Dallas Fed, and available on FRED as series WEI.

## How it works

1. Players submit a forecast through a Google Form embedded on the WEIfinder page.
2. Responses go to a Google Sheet that is published to the web as a CSV.
3. A GitHub Action runs Thursdays and Fridays at 20:00 UTC. It pulls the latest WEI value from the FRED API, saves it the first time it appears, scores the forecasts, and rebuilds the leaderboard.
4. The leaderboard page (`docs/leaderboard.html`) is served by GitHub Pages and embedded on the site.

## Scoring

- Error = |forecast - actual WEI|. The actual value is the first-published value, which is never overwritten.
- A forecast submitted by Wednesday 11:59 pm ET counts toward Thursday's release. Anything submitted later counts toward the following week.
- Only a player's latest forecast for a given release counts.
- Players are identified by the first and last name they type.
- The weekly table shows the top 50. The all-time table shows the top 10 by average error across all weeks played.

## Files

- `weifinder.R`: pulls FRED, archives forecasts, scores them, writes the leaderboard
- `.github/workflows/weifinder.yml`: the weekly schedule
- `data/wei_first_published.csv`: first-published WEI values
- `data/all_forecasts.csv`: archive of every forecast
- `docs/leaderboard.html`: the generated leaderboard

## Setup notes

- The repo needs a secret named `FRED_API_KEY`.
- GitHub Pages is set to deploy from the `docs` folder on `main`.
- The response Sheet must stay published as CSV, with columns in this order: timestamp, first name, last name, forecast.
- The archive keeps all history, so the Sheet can be cleared. Clear it right after a scheduled run.
