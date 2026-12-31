# Weather

A manual-location weather plugin for Noctalia with a full desktop card, a
compact bar capsule, a setup panel and an optional procedural full-bleed
weather scene. An optional clock and date can be shown on the desktop card and
a clock can be added to the bar widget.

This is a modified version of LinuxGamerLife's LGL Weather plugin, published
under the plugin ID `illozz/weather-time`. See [NOTICE](NOTICE) for attribution
and a list of changes.

## Plugin

| Field | Value |
| --- | --- |
| ID | `illozz/weather-time` |
| Bar widget | `bar` |
| Desktop widget | `card` |
| Panel | `setup` |
| Service | `fetcher` |

## Requirements

- Noctalia Shell with plugin API 24 or newer.
- Network access for weather and city search. Weather is opt-in until you
  enter a location manually. The optional clock works offline.
- No external CLI tools or manifest dependencies.

On KineticWE 5.8.0 the service performs a one-time hide/show of desktop widgets
after startup so KineticWE draws them above its wallpaper layer. Remove that
workaround once KineticWE fixes its startup layer ordering.

## Usage

Enable **Weather** in **Settings → Plugins**, then add the desktop card and/or
the bar capsule. No weather request is made until a location has been saved.

Open the setup panel with:

```sh
noctalia msg panel-toggle illozz/weather-time:setup
```

In the panel you can:

- search for a city by name (only after pressing Search / Enter);
- enter latitude and longitude directly, with an optional label;
- refresh the weather immediately or forget the saved location.

The location is stored only in the plugin's local `location.json`; coordinates
are rounded to two decimals before they are sent to Open-Meteo. The plugin
never performs IP-based location lookup, never derives a location from your IP
address and never reads Noctalia's own location setting.

The desktop card shows current conditions, temperature, high/low, a three-day
forecast, feels-like temperature, wind, humidity, precipitation, location and
data age. Use the map-pin button in the card footer or header to reopen the
setup panel and search for another place or enter manual coordinates. Enable
**Show clock and date** in the card's section settings to add a clock beside
the weather conditions; the clock uses the saved location's timezone when
available, otherwise local time, and follows the host's time and date formats.
The optional **scene** draws a static procedural sky, grass and rain/snow image
behind the card text. If the scene is off, the card uses a plain surface.

The bar capsule shows the current weather glyph, temperature and optional
condition text; click it to open the setup panel. Enable **Show clock in bar**
to show the time there as well. In a vertical bar the clock replaces the
weather value so the capsule stays one control wide.

## Settings

### Plugin settings

| Setting | Default | Description |
| --- | --- | --- |
| `refresh_minutes` | `15` min | Forecast refresh interval. |
| `units` | `auto` | `auto`, metric or imperial display units. |
| `scene` | `auto` | Scene mode: automatic, off or a fixed scene category. |
| `scene_theme` | `auto` | Scene colour theme: automatic, night or day. |

### Desktop card

The card starts with the host background controls and group toggles:

- **Show card settings** — title, content width, layout, plain-card fill/border
  and host panel controls.
- **Show styling controls** — text, muted, weather-icon and divider colours,
  automatic scene text.
- **Show scaling controls** — text scale, small-text scale, clock size and
  forecast glyph size.
- **Show section toggles** — clock, header, condition text, forecast, details,
  location, update age, attribution and compact layout.

Key settings:

| Setting | Default | Description |
| --- | --- | --- |
| `content_width` | `380` px | Card content width. |
| `temperature_align` | `left` | Align the large temperature and current-condition block left, center or right. |
| `show_clock` | off | Show the current time and date beside the weather conditions. |
| `clock_size` | `64` px | Clock font size when the clock is enabled. |
| `show_scene` | on | Draw the procedural weather scene behind the card text. |
| `text_scale` | `1.0` | Main text scale multiplier. |
| `small_text_scale` | `1.0` | Small-text scale multiplier. |
| `forecast_glyph_size` | `20` px | Forecast icon size. |
| `forecast_days` | `3` | Number of forecast days shown. |
| `show_condition_text` | on | Show the current condition text. |
| `show_forecast` | on | Show the forecast strip. |
| `show_details` | on | Show feels-like, wind, humidity and precipitation. |
| `show_location` | on | Show the location label. |
| `show_updated` | on | Show the data-age line. |
| `show_attribution` | on | Show the Open-Meteo attribution. |
| `compact_layout` | off | Use the compact card spacing. |
| `text_color` | `on_surface` | Primary text colour; explicit values override the scene colours. |
| `muted_text_color` | `on_surface_variant` | Secondary text colour. |
| `weather_color` | `primary` | Current-condition icon colour. |
| `divider_color` | `outline` | Divider colour. |

The card also declares the standard host-panel settings (`background_color`,
`background_opacity`, `background_radius`, `background_padding`).

### Bar widget

| Setting | Default | Description |
| --- | --- | --- |
| `show_bar_clock` | off | Show the current time in the bar widget. |
| `show_temperature` | on | Show the temperature beside the glyph. |
| `show_condition` | off | Show the condition text. |
| `glyph` | `weather-cloud` | Fallback icon. |

## Notes

- The service writes `location.json` and `weather.json` under the plugin data
  directory with mode 600. `weather.json` contains no coordinates.
- Weather and city search use the Open-Meteo APIs. Requests send the rounded
  latitude/longitude (two decimals) for a forecast, or the search text for a
  city lookup. No account key, profile, device id or analytics data is sent.
- No request is made before you save a location, and no automatic location
  detection is performed.
- Offline mode makes no requests and keeps the last cached forecast visible
  with a stale marker and a retry delay. The optional clock needs no network.
- The procedural scene is generated locally as an SVG; weather data is by
  Open-Meteo under CC BY 4.0.
- See [PRIVACY.md](PRIVACY.md) for the full data-flow and cache description.

## Credits and License

Original plugin by [LinuxGamerLife](https://github.com/linuxgamerlife/lgl-noctalia-widgets).
Modified for this plugin source by illozz; see [NOTICE](NOTICE).

Weather data by [Open-Meteo](https://open-meteo.com/) under
[CC BY 4.0](https://open-meteo.com/en/license).

MIT — see [LICENSE](LICENSE).
