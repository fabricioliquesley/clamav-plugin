# ClamAV Scanner for Omarchy

A bar widget for [Omarchy](https://omarchy.org) 4 (Quattro) that starts [ClamAV](https://www.clamav.net) scans, runs them in the background, keeps a history and shows how many days have passed since the last full scan. It speaks the 50 languages Omarchy ships.

| Dark theme | Light theme |
|---|---|
| ![Pill and panel in a dark theme](docs/img/painel-escuro.png) | ![Pill and panel in a light theme](docs/img/painel-claro.png) |

## Features

- A pill on the bar showing "N days ago", "never" or "scanning…", in the active theme's colors: neutral, then `warning` (7+ days), then `urgent` (14+ days). "Never" uses `accent`. The thresholds are configurable.
- A panel with a full scan of `$HOME`, a scan of a chosen folder, cancel, a timer and the last 10 scans with their duration and file count.
- Scans run in a `systemd --user` unit: they keep going if the shell reloads, and only one runs at a time.
- A notification when a scan ends; on infection, a critical notification and an alert in the panel until you mark it as reviewed.
- Nothing is removed or moved: infected files are only listed.
- Everything follows the Omarchy theme (colors, fonts, spacing and icons), on a horizontal or vertical bar, in light or dark themes.
- Follows the language picked under Setup > Region > Language, live, without restarting the shell.

## Requirements

- Omarchy 4.6 or newer
- `clamav` with `clamd` running and signatures kept up to date by `freshclam`
- `jq`

```bash
sudo pacman -S clamav jq
sudo freshclam
sudo systemctl enable --now clamav-freshclam clamav-daemon
```

Without `clamd` running, the plugin falls back to `clamscan`, which is much slower, and the panel says so. With `clamd`, the scan's load is set by `MaxThreads` in `/etc/clamav/clamd.conf`, not by process priority. The plugin scans with half of the CPU cores, at most 8 files at a time; a lower `MaxThreads` reduces the load.

`clamav-freshclam` keeps the signatures up to date on its own. Check it with `systemctl status clamav-freshclam`.

## Installation

```bash
omarchy plugin add https://github.com/fabricioliquesley/clamav-plugin --enable
```

Third-party plugins start disabled; `--enable` enables it right away. Without it, run `omarchy plugin enable fls.clamav`.

To update, also restart the shell; otherwise it may keep running the previous version of the plugin:

```bash
omarchy plugin update fls.clamav
omarchy restart shell
```

A running scan is not interrupted by the restart.

## Panel

Click the pill to open it. With the keyboard: arrows choose, Enter activates, Tab moves to the next panel and Escape closes.

"Scan folder…" accepts paths with `~` and lists the last 5 scanned folders.

## Languages

The pill, the panel, the notifications and the error messages the panel shows follow the language picked in Omarchy (Setup > Region > Language). Switching languages updates the bar and an open panel right away. Dates and numbers use that language's format.

The strings live in `i18n/<code>.json`, one file per Omarchy language. English (`en.json`) is the source and the fallback, and Brazilian Portuguese (`pt-BR.json`) was reviewed by a person. **The other 48 translations were machine-translated** following Omarchy's translator brief, and are checked by tests for keys, placeholders and plural forms only. Corrections are welcome: edit the language's file and open a pull request.

Stays in English on purpose: the raw scan log, `clamav-scan --help` and usage errors, the "jq not found" warning (without `jq` the catalogs can't be read), and the plugin's name and settings in the Omarchy plugin list (Omarchy does not translate plugin manifests yet).

## Logs and alerts

Each scan writes one line to the history and a raw ClamAV log to `~/.local/state/clamav-widget/logs/`, named after the moment it started. The infection notification includes the log's path.

To list the infected files from every scan:

```bash
grep -h ' FOUND$' ~/.local/state/clamav-widget/logs/*.log
```

Each line has the file's path and the signature name. The plugin removes and moves nothing: review each file and delete it yourself if needed. Then click "Mark as reviewed" in the panel. A clean scan does not clear the alert.

The history is JSONL, one scan per line:

```bash
jq . ~/.local/state/clamav-widget/scans.jsonl | less
```

The statuses are `ok`, `infected`, `error` and `cancelled`. For `error`, the end of the log says why.

## Command line

The widget calls the `bin/clamav-scan` wrapper, which can also be used directly:

```bash
bin/clamav-scan full                          # $HOME with the default exclusions
bin/clamav-scan full --exclude .cache --exclude .local/share/Steam
bin/clamav-scan folder ~/Downloads
bin/clamav-scan cancel                        # cancel the running scan
bin/clamav-scan ack                           # mark the infection alert as reviewed
bin/clamav-scan check                         # list missing dependencies
```

The scan runs in the `clamav-scan` unit of `systemd --user` and ends with a notification. Follow it with `systemctl --user status clamav-scan`.

Exclusions: patterns without `/` match the name at any depth (`node_modules`); with `/` they are relative to `$HOME` (`.local/share/Steam`). Without `--exclude`, `.cache`, `.local/share/Trash`, `.local/share/Steam` and `node_modules` are excluded. Exclusions do not apply to folder scans.

Exit codes: `0` success, `1` a scan is already running (or there is nothing to cancel), `2` wrong usage, `3` `jq` is missing.

## Settings

They live in the widget's entry in `~/.config/omarchy/shell.json`:

| Key | Default | Effect |
|---|---|---|
| `warnDays` | 7 | above this, the pill uses the `warning` color |
| `urgentDays` | 14 | above this, the pill uses the `urgent` color |
| `exclusions` | `.cache, .local/share/Trash, .local/share/Steam, node_modules` | full scan exclusions from the panel, comma-separated; empty uses the defaults |

Example: `omarchy bar set fls.clamav warnDays 5 --json`.

## Known limitations

- No progress percentage: ClamAV does not report how much is left.
- No quarantine or removal: handle infected files yourself.
- Files with a newline in their name are not scanned.
- Files that disappear during the scan or that you can't read are skipped: the notification says how many and the log says which.
- The file count is the total sent to the scanner minus the unread ones; it is empty for cancelled or failed scans.
- Shutting down or logging out during a scan records it as an error, not as cancelled; the log says it was interrupted by the system.
- Notifications write numbers with Latin digits, even in Persian, where the panel uses Persian digits.
- The panel's timer (`00:02:05`) always uses Latin digits.

## Uninstalling

```bash
omarchy plugin remove fls.clamav
rm -r ~/.local/state/clamav-widget   # optional: history and logs
```

## Development

The plugin is tested through a symbolic link into Omarchy's plugin folder:

```bash
ln -s ~/dev/personal/clamav-plugin ~/.config/omarchy/plugins/fls.clamav
omarchy-shell shell rescanPlugins
omarchy plugin enable fls.clamav
```

The shell does not watch files through the link and keeps the loaded QML in memory: after editing, run `omarchy restart shell`.

Before installing from GitHub, remove the link (`rm ~/.config/omarchy/plugins/fls.clamav`): two plugins with the same id overwrite each other.

Tests (need `bats`, `jq` and `qt6-declarative`; the unit tests use fakes in `test/fakes/` and need neither ClamAV, systemd nor Omarchy). Without `qt6-declarative`, the QML tests are skipped:

```bash
bats test/
```

Integration with the real ClamAV (`clamd` running; creates an EICAR file in `/tmp`):

```bash
CLAMAV_INTEGRATION=1 bats test/integration.bats
```

A new string goes into `i18n/en.json` first, under one of the existing prefixes (`pill.`, `panel.`, `notify.`…); the tests then list the catalogs that still lack it.

Checks before publishing:

```bash
shellcheck bin/clamav-scan bin/lib/i18n.sh
shfmt -d bin/clamav-scan bin/lib/i18n.sh
qmllint -I test/fakes/qml *.qml
omarchy plugin validate .
```

The project's conventions (TDD, commits, theme rules) are in [`CLAUDE.md`](CLAUDE.md), and the technical decisions in [`docs/decisoes.md`](docs/decisoes.md), both in Portuguese.

## Data

| Item | Location |
|---|---|
| History | `~/.local/state/clamav-widget/scans.jsonl` |
| Running scan | `~/.local/state/clamav-widget/current.json` |
| Pending infection alert | `~/.local/state/clamav-widget/alert.json` |
| Raw logs | `~/.local/state/clamav-widget/logs/` |
| Settings | the widget's entry in `~/.config/omarchy/shell.json` |
| Language | `~/.config/omarchy/language`, set by Omarchy |

## License

[MIT](LICENSE)
