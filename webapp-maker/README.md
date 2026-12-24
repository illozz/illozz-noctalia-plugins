# Webapp Maker

Turn websites into desktop applications from the Noctalia bar. Click the
Webapp Maker button, fill in a name and a URL, and get a launcher entry with
the site's own icon that opens in a dedicated browser app window — no tabs, no
URL bar. The same panel lists every web app it created, with one-click removal.

This is illozz's fork of the community plugin
[`umedbazarov/webapp-maker`](https://github.com/noctalia-dev/community-plugins/tree/main/webapp-maker).
The original only shipped a panel; this version adds a bar widget and opens the
panel attached to the clicked widget.

## Plugin

| Field | Value |
| --- | --- |
| ID | `illozz/webapp-maker` |
| Entries | Bar widget: `bar`; panel: `panel` |
| Minimum plugin API | 9 (tested against Noctalia v5.6.0) |
| Licence | MIT |

## Requirements

- A chromium-family browser (Chromium, Chrome, Brave, Vivaldi, Edge, …) for
  the app windows — that engine family is the only one with an `--app` mode.
  If your default browser is one of them it is used; otherwise the first
  installed one is picked. Firefox alone is not enough.
- `bash`, `chmod`, `cp`, `curl`, `file`, `grep`, `head`, `mkdir`, `rm`, `sed`,
  `setsid`, `tr` and `xdg-settings`, required — used by the bundled scripts to
  fetch the site icon, write the `.desktop` entry, resolve the default browser
  and launch the app window.
- `gtk-update-icon-cache`, `update-desktop-database` and `notify-send`,
  optional — icon-cache/database refresh and the fallback "no browser found"
  notification; each is skipped when absent.

## Installation

The plugin lives in the shared
[`illozz-noctalia-plugins`](https://github.com/illozz/illozz-noctalia-plugins)
source repository, in the `webapp-maker/` directory.

Point a Noctalia path source at the repository root, then enable the plugin:

```sh
noctalia msg plugins source add illozz path /path/to/illozz-noctalia-plugins
noctalia msg plugins enable illozz/webapp-maker
```

Or add the published repository as a git source:

```sh
noctalia msg plugins source add illozz git https://github.com/illozz/illozz-noctalia-plugins
noctalia msg plugins enable illozz/webapp-maker
```

After enabling it, open the bar settings and add **Webapp Maker** from the
Add-widget picker to your top bar (or any other bar). The same widget picker is
available from **Settings → Bar**.

## Usage

Click the `world-plus` button on the bar. The maker panel opens attached to
the clicked widget; click the button again, click outside, or use the close
button to dismiss it. On the widget you can set a `custom_label` in the bar
settings if you want text next to the icon.

The panel can also be toggled without the widget, for example from a
compositor keybind:

```sh
noctalia msg panel-toggle illozz/webapp-maker:panel
```

Fill in the form:

- **Name** and **URL** are required (`https://` is added automatically).
- **Chromium launch flags** (optional) are stored in the launcher and passed
  to the browser on every start — e.g. `--proxy-server=http://127.0.0.1:1080`
  to route one site through a proxy, or `--incognito`.
- **Icon** (optional): empty fetches the site's own icon (apple-touch-icon,
  then the well-known path, then a favicon service); or give an image URL, a
  local file path, or the name of an installed theme icon.

**Create** writes `~/.local/share/applications/<Name>.desktop` and installs the
icon into the hicolor theme; the app immediately appears in Noctalia's launcher
and any other application menu. It can then be pinned to the Noctalia dock or
a bar taskbar like any other application. The maker widget itself is a bar
widget; the dock only accepts application entries.

Chromium `--app` windows on Wayland do not use the launcher's filename as their
window identity: the app_id is derived from the browser, URL and profile (for
example `chrome-claude.ai__new-Default`). The generated `.desktop` entry stores
that identity in `StartupWMClass`, and its launch flags include a matching
`--class` and `--profile-directory=Default` (unless you supply your own
`--profile-directory`), so the dock shows the right icon and a pinned web app
can be started again from the dock. Web apps installed by an older version
lack this metadata: remove and create them again to update their launchers.

The **Installed** section at the bottom lists every web app this mechanism
created (and only those — regular applications are never touched); the trash
button removes the launcher and its icon.

The `.desktop` entries execute a launch script the plugin copies into its own
data directory, so launchers keep working across plugin updates. If the plugin
is uninstalled, already-created web apps keep working too; removing them
afterwards is a matter of deleting their `.desktop` files.

## Settings

| Setting | Type | Default | Description |
| --- | --- | --- | --- |
| `env_file` | `string` | *(empty)* | A file sourced before the install and launch commands — e.g. one exporting `HTTPS_PROXY` so site icons download through a proxy. Empty disables it. |

## Notes

- **Commands spawned.** Creating: the bundled `scripts/webapp-install.sh`
  (`curl` for the site page and icon — the only network access, `file` to
  verify the download is an image, `sed`/`tr`/`grep` for parsing and
  freedesktop escaping). Listing: `grep -l` over
  `~/.local/share/applications/*.desktop`. Removing: the bundled
  `scripts/webapp-remove.sh` (`rm` of the entry and icon). Launching (from the
  created `.desktop`, not from the panel): `scripts/webapp-launch.sh` —
  `xdg-settings` to resolve the default browser, then
  `setsid <browser> --app=<url>` plus the stored flags.
- **Files written.** `~/.local/share/applications/<Name>.desktop`, the icon
  under `~/.local/share/icons/hicolor/256x256/apps/`, and a copy of the launch
  script in the plugin's data directory. Values written into `.desktop` files
  are escaped per the freedesktop spec (both string and Exec quoting), and app
  names may not contain `/`. `StartupWMClass` is set to the Chromium Wayland
  app_id (`<browser>-<host>__<path>-<profile>`) so the dock can resolve the
  running window and its pinned launcher.
- **No privileges.** Everything runs as the user; nothing touches system
  configuration.
- Removal only ever deletes launchers whose `Exec` runs the plugin's launch
  script, so a name clash with a real application cannot delete it.

## Credits and Licence

Based on [`umedbazarov/webapp-maker`](https://github.com/noctalia-dev/community-plugins/tree/main/webapp-maker)
(MIT), which in turn was inspired by Omarchy's `omarchy-webapp-install`
tooling. Bar widget integration and this fork's changes by illozz.

Licensed under the MIT licence; see [LICENSE](LICENSE).
