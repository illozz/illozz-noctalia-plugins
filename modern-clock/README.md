# Modern Clock for Noctalia

A [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) desktop
widget port of the KDE Plasma **Modern Clock** widget by
[Prayag Jain](https://github.com/Prayag2/kde_modernclock). It shows an
uppercase weekday in Anurati above an uppercase date and a time line in
Poppins, with the same show/hide, size, spacing, colour, format and decoration
controls as the Plasma applet.

The time uses the 24-hour format by default.

## Repository layout

Modern Clock lives in the shared
[`illozz-noctalia-plugins`](https://github.com/illozz/illozz-noctalia-plugins)
source repository. This plugin occupies the `modern-clock/` directory and
contains only the files needed at runtime, including its own licence and
notices.

| Field | Value |
| --- | --- |
| Plugin ID | `illozz/modern-clock` |
| Source directory | `modern-clock/` |
| Desktop widget | `clock` |
| Licence | `GPL-3.0-only` |

## Requirements

- Noctalia Shell with plugin API 3 or newer (Noctalia v5 and Noctalia KWE).
- No external commands or packages. Both fonts are bundled.

## Installation

Point a Noctalia path source at the shared repository root (the directory
that contains the `modern-clock/` plugin folder), then enable the plugin:

```sh
noctalia msg plugins source add illozz path /path/to/illozz-noctalia-plugins
noctalia msg plugins enable illozz/modern-clock
```

For KineticWE's `noctalia-kwe` fork, use the same commands with `noctalia-kwe`.

The shared repository can also be added as a git source:

```sh
noctalia msg plugins source add illozz git https://github.com/illozz/illozz-noctalia-plugins
noctalia msg plugins enable illozz/modern-clock
```

Adding the source once makes both Modern Clock and
[Webapp Maker](../webapp-maker/README.md) available.

Add the widget to the desktop and position it in the desktop-widget editor:

```sh
noctalia msg desktop-widgets-toggle-edit
noctalia msg desktop-widgets-exit
```

The widget is transparent by default, matching the KDE original. Turn on
**Background** in its settings to use Noctalia's rounded panel surface. The
widget requests a one-second tick and redraws when the minute, day or date
changes.

## Settings

All settings live on the `clock` desktop-widget entry and can be changed per
widget instance in the desktop-widget editor.

| Setting | Type | Default | Description |
| --- | --- | --- | --- |
| `background` | `bool` | `false` | Draw Noctalia's host panel surface behind the clock. |
| `background_color` | `color` | `surface` | Host panel fill colour, used when `background` is on. |
| `background_opacity` | `double` | `0.8` | Host panel opacity from 0 to 1. |
| `background_radius` | `int` | `12` | Host panel corner radius in logical pixels. |
| `background_padding` | `int` | `10` | Space between the host panel edge and the clock text. |
| `show_day` | `bool` | `true` | Show the weekday line. |
| `day_font_size` | `int` | `72` | Weekday font size in logical pixels. |
| `day_letter_spacing` | `int` | `17` | Extra pixels between weekday characters. |
| `day_font_color` | `color` | `#FFFFFF` | Weekday colour. |
| `show_date` | `bool` | `true` | Show the date line. |
| `date_font_size` | `int` | `19` | Date font size in logical pixels. |
| `date_letter_spacing` | `int` | `3` | Extra pixels between date characters. |
| `date_format` | `string` | `dd MMM yyyy` | Qt-style date pattern or Noctalia strftime pattern. |
| `date_font_color` | `color` | `#FFFFFF` | Date colour. |
| `show_time` | `bool` | `true` | Show the time line. |
| `time_font_size` | `int` | `19` | Time font size in logical pixels. |
| `time_letter_spacing` | `int` | `3` | Extra pixels between time characters. |
| `use_24_hour_format` | `bool` | `true` | Use a 24-hour clock (default). Turn off for 12-hour time with AM/PM. |
| `time_character` | `string` | `-` | Text placed on both sides of the time; empty disables it. |
| `time_font_color` | `color` | `#FFFFFF` | Time colour. |

### Date format

The default `dd MMM yyyy` keeps the KDE widget's Qt date syntax. Common Qt
tokens are translated to Noctalia's strftime syntax before formatting:

| Qt token | Meaning |
| --- | --- |
| `d`, `dd`, `ddd`, `dddd` | Day without padding, zero-padded day, short and full weekday name |
| `M`, `MM`, `MMM`, `MMMM` | Month without padding, zero-padded month, short and full month name |
| `yy`, `yyyy` | Two- and four-digit year |
| `H`, `HH`, `h`, `hh`, `m`, `mm`, `s`, `ss`, `A`, `a`, `AP`, `ap` | Time tokens, if used in the date pattern |

Patterns that already contain `%` tokens (for example `%d %b %Y`) or a chrono
field (`{:%d %b %Y}`) are passed straight to `noctalia.formatTime()`. The date
and weekday are always shown uppercase, as in the Plasma widget.

## Notes

- The clock is rendered entirely with Noctalia's declarative `ui.*` controls.
  Noctalia's labels have no letter-spacing prop, so spaced lines are drawn as a
  row of per-character labels with the configured gap.
- There are no network calls, subprocesses, background services or filesystem
  writes. The only files shipped are the manifest, the Luau entry and helper,
  translations, bundled fonts and the repository notices.
- Anurati (`fonts/Anurati.otf`) and Poppins (`fonts/Poppins.ttf`) are taken
  from the original KDE widget repository. Poppins is distributed under the
  SIL Open Font License 1.1; see `fonts/Poppins-OFL.txt`.

## Credits and Licence

Original KDE Plasma widget, design and bundled fonts by
[Prayag Jain](https://github.com/Prayag2/kde_modernclock). This Noctalia port
was modified from that work for Noctalia Shell on 2026-12-21 by illozz.

This project is licensed under **GPL-3.0-only**. See [LICENSE](LICENSE) for the
full licence text and [NOTICE](NOTICE) for the copyright, attribution and
bundled-font notices.
