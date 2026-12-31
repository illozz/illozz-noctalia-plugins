# illozz Noctalia Plugins

A [Noctalia Shell](https://github.com/noctalia-dev/noctalia-shell) plugin source
containing widgets and tools by illozz.

| Plugin | ID | Entry types | Minimum plugin API | Licence |
| --- | --- | --- | --- | --- |
| [Modern Clock](modern-clock/README.md) | `illozz/modern-clock` | Desktop widget | 3 | GPL-3.0-only |
| [Webapp Maker](webapp-maker/README.md) | `illozz/webapp-maker` | Bar widget, panel | 9 | MIT |
| [Modern SysMonitor Plus](modern-sysmonitor-plus/README.md) | `illozz/modern-sysmonitor-plus` | Desktop widget, service | 22 | GPL-3.0-or-later |
| [Weather](weather-time/README.md) | `illozz/weather-time` | Desktop widget, bar widget, panel, service | 24 | MIT |

The plugins are tested with Noctalia v5.6.0. Modern Clock, Modern SysMonitor
Plus and Weather also work with the KineticWE `noctalia-kwe` fork.

## Installation

This repository is a Noctalia plugin source: each plugin lives in the
directory matching the part of its ID after the slash.

Point a Noctalia path source at the repository root, then enable the plugins
you want:

```sh
noctalia msg plugins source add illozz path /path/to/illozz-noctalia-plugins
noctalia msg plugins enable illozz/modern-clock
noctalia msg plugins enable illozz/webapp-maker
noctalia msg plugins enable illozz/modern-sysmonitor-plus
noctalia msg plugins enable illozz/weather-time
```

Or add the GitHub repository as a git source:

```sh
noctalia msg plugins source add illozz git https://github.com/illozz/illozz-noctalia-plugins
noctalia msg plugins enable illozz/modern-clock
noctalia msg plugins enable illozz/webapp-maker
noctalia msg plugins enable illozz/modern-sysmonitor-plus
noctalia msg plugins enable illozz/weather-time
```

Adding the source once makes every plugin in this repository available; each
plugin still has to be enabled individually.

- **Modern Clock** is added as a desktop widget. See its
  [README](modern-clock/README.md) for settings and usage.
- **Webapp Maker** is added from the Add-widget picker as a bar widget, then
  opens its maker panel attached to the clicked widget. See its
  [README](webapp-maker/README.md) for usage, requirements and the web-app
  install details.
- **Modern SysMonitor Plus** is added as a desktop widget backed by its own
  poller service. See its [README](modern-sysmonitor-plus/README.md) for
  requirements, settings and usage.
- **Weather** is added as a desktop card and/or bar widget backed by its own
  weather service, with a setup panel for choosing a location. An optional clock
  can be enabled for the card and bar. See its
  [README](weather-time/README.md) for settings and usage.

## Repository layout

```text
.
├── catalog.toml             # plugin index for Noctalia plugin sources
├── modern-clock/            # illozz/modern-clock
│   ├── LICENSE              # GPL-3.0-only
│   ├── NOTICE
│   ├── README.md
│   ├── plugin.toml
│   └── …
├── modern-sysmonitor-plus/  # illozz/modern-sysmonitor-plus
│   ├── LICENSE              # GPL-3.0-or-later
│   ├── NOTICE
│   ├── README.md
│   ├── plugin.toml
│   ├── card.luau
│   ├── service.luau
│   ├── lib/
│   └── translations/
├── weather-time/            # illozz/weather-time
│   ├── LICENSE              # MIT
│   ├── NOTICE
│   ├── PRIVACY.md
│   ├── README.md
│   ├── plugin.toml
│   ├── card.luau
│   ├── bar.luau
│   ├── panel.luau
│   ├── service.luau
│   ├── lib/
│   ├── providers/
│   └── translations/
└── webapp-maker/            # illozz/webapp-maker
    ├── LICENSE              # MIT
    ├── README.md
    ├── plugin.toml
    ├── bar.luau
    ├── panel.luau
    ├── scripts/
    └── translations/
```

`catalog.toml` lists every plugin with its manifest metadata so Noctalia can
index the repository without loading the plugins. Each plugin's `plugin.toml`
is authoritative.

## Licences

The plugins keep their own licences inside their directories:

- **Modern Clock** is licensed under **GPL-3.0-only**. See
  [modern-clock/LICENSE](modern-clock/LICENSE) and
  [modern-clock/NOTICE](modern-clock/NOTICE). Its bundled Poppins font is under
  the SIL Open Font License 1.1; see
  [modern-clock/fonts/Poppins-OFL.txt](modern-clock/fonts/Poppins-OFL.txt).
- **Webapp Maker** is licensed under the **MIT** licence. See
  [webapp-maker/LICENSE](webapp-maker/LICENSE).
- **Modern SysMonitor Plus** is licensed under **GPL-3.0-or-later**. See
  [modern-sysmonitor-plus/LICENSE](modern-sysmonitor-plus/LICENSE) and
  [modern-sysmonitor-plus/NOTICE](modern-sysmonitor-plus/NOTICE). It is modified
  from LinuxGamerLife's Noctalia port, based on Modern SysMonitor Plus by
  UnsaidSpeech and Modern SysMonitor by Joao Gabriel Medeiros.
- **Weather** is licensed under the **MIT** licence. See
  [weather-time/LICENSE](weather-time/LICENSE) and
  [weather-time/NOTICE](weather-time/NOTICE). It is modified from
  LinuxGamerLife's LGL Weather plugin. Weather data is provided by Open-Meteo
  under CC BY 4.0.

There is no single licence covering the whole repository; the licence of the
plugin directory you use applies to that plugin.
