# Privacy — Weather

This document describes exactly what Weather sends, stores and exposes.
It is intentionally short and concrete.

## Summary

The plugin's network features are weather-only. Weather is opt-in: until you
manually save a location, it makes **no network requests**. It never performs
IP geolocation, never derives a location from your IP address and never reads
Noctalia's own location setting or its IP-based auto-location result. The
optional clock is formatted locally and needs no network access.

## What leaves your machine

| Action | Data | Destination | When |
| --- | --- | --- | --- |
| No location saved | Nothing | — | Always before setup |
| City search | The text you type | `geocoding-api.open-meteo.com` | Only when you press Search / Enter |
| Forecast | Latitude/longitude rounded to 2 decimals, your network IP address, TLS metadata | `api.open-meteo.com` | One HTTPS GET per refresh, including startup/manual refresh when due |
| Offline mode | Nothing | — | `noctalia.http` refuses the request |

Open-Meteo sees the requesting network IP address and the approximate location
you entered. That is unavoidable for a local forecast: a weather service cannot
answer “what is the weather here?” without knowing roughly where “here” is.
No IP-based location lookup is ever made, and no location derived from your IP
address is collected, stored or sent.

The plugin does **not** send your precise coordinates, an account id, an API
key, a user profile, a device id, analytics events, or your browsing history.
Requests use `follow_redirects = false` so the coordinates cannot leak to a
third-party host through a redirect.

## What is stored locally

Under Noctalia's per-plugin data directory:

| Path | Contents | Mode |
| --- | --- | --- |
| per-plugin data directory | Container for the files below | `700` |
| `location.json` | Label, latitude/longitude rounded to 2 decimals, IANA timezone, source | `600` |
| `weather.json` | Normalized forecast, display label, timezone, timestamps — **no coordinates** | `600` |
| `scenes/*.svg` | Generated scenery for the card; no personal data | default, inside the `700` directory |

- The plugin requests mode `700` on the per-plugin data directory before
  writing, and mode `600` on the temp and final files. The host's `chmod` runs
  asynchronously, so its final on-disk state is `700`/`600`; during the very
  first write there is a short window where the host-created path still uses the
  process umask. The stored files contain only one coarse location and a
  forecast, and the uninstall scripts remove the directory.
- `location.json` is the only file with coordinates.
- There is exactly one location and one last-good forecast. There is no
  history, no “recently viewed” list and no analytics database.
- The plugin never writes into its git/runtime plugin directory.

## What is published in memory

The service publishes `weather_time` through `noctalia.state`. It contains:

- the display label, timezone and timezone abbreviation (used for forecast
  weekday labels);
- current conditions and forecast values;
- timestamps, status and sanitized error reasons;
- generated scene file paths.

It does **not** contain latitude or longitude. The card, bar and panel cannot
read the location file's coordinates through the state channel.

## Logs and errors

Logs contain short reasons such as `fetch failed: http_status (500)` or
`cache write failed`. They do not contain request URLs, coordinates, response
bodies or location labels. The panel's status section shows a sanitized reason
so you can tell “offline” from “rate limited” without exposing the query.

## Deleting your data

- **Forget location** in the setup panel removes both `location.json` and
  `weather.json` and returns the card to its no-location placeholder. Generated
  scene files are left in place (they contain no personal data) and are removed
  by the uninstall scripts.
- The uninstall scripts remove the plugin payload and its entire per-plugin
  data directory.
- You can also delete the directory manually; nothing else references it.

## Noctalia integration

The plugin calls `noctalia.http` for forecast and city search, reads and writes
its own `pluginDataDir()` files, and watches its own state keys. It may read
`weather.unit` to follow your preferred display unit. It does **not** call
`noctalia.getSetting("location")`, does not import Noctalia's location and does
not use any IP-derived coordinates.

## Third parties

- [Open-Meteo](https://open-meteo.com/) — forecast and geocoding. Data is
  provided under [CC BY 4.0](https://open-meteo.com/en/license).
- Noctalia itself — host panel, state channel, HTTP client and configuration.
- No other service is contacted by this plugin.

## Changes

If a future version adds a provider, an account or a new network destination,
this document and the in-plugin privacy note must be updated first.
