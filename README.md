# Microsoft Defender — KDE Plasma 6 widget

A Plasma 6 widget that puts Microsoft Defender for Endpoint on Linux behind the
kind of interface Windows users get: protection status, quarantine, exclusions,
configuration and a protection history, in one popup.

Microsoft ships no graphical front end for `mdatp`, and Defender keeps no local
event log. This widget reads the CLI, records what it observes, and shows it in
the Windows Security layout — dark, left rail, status tiles.

![Widget design](design/mockup.png)

## What it does

| Page | What you get |
|---|---|
| **Overview** | Status hero, four state tiles (real-time protection, security intelligence, last scan, quarantine), quick actions, the last three events |
| **Activity** | Protection history grouped by day, search, type filters, 24 h / 7 d / 30 d / all-time range, CSV or JSON export |
| **Scans** | Scheduled scans: on/off, quick-scan interval, weekly day and time, and the four behaviour switches — edited as a draft and written in one privileged batch |
| **Quarantine** | Every detected item with type, detection time and threat id; delete, restore to a folder, allow a threat; allowed-threat list |
| **Exclusions** | The full exclusion list grouped and filtered, scope and origin chips, add and remove local exclusions, warning about global scope |
| **Config** | Every effective setting with its value and origin (local, portal or default), and a live toggle for real-time protection |

The panel icon is a status-coloured shield with a quarantine count badge:
green protected, amber attention, red threats, grey stopped.

The pin at the top right keeps the popup open when it loses focus, which is
what happens the moment a polkit password prompt appears.

Notifications fire when a threat is detected or quarantined, when real-time
protection is turned off, and when security intelligence is more than three days
old.

## Requirements

1. **Plasma 6** (tested on 6.8.3, Wayland).
2. **Microsoft Defender for Endpoint on Linux** — the `mdatp` CLI must be in
   `PATH` and `mdatp.service` must be running.
3. **jq** — used to keep the activity history.
   `sudo zypper install jq` / `sudo apt install jq` / `sudo pacman -S jq`
4. **polkit** — `pkexec` is used for the actions Defender guards behind root.

## Install

```bash
git clone https://github.com/kdejaeger/ms-defender-kde-widget.git
cd ms-defender-kde-widget
kpackagetool6 --type Plasma/Applet --install .
```

Then right-click your panel or desktop → *Add Widgets* → **Microsoft Defender**.

To update after pulling:

```bash
kpackagetool6 --type Plasma/Applet --upgrade .
```

## Root access

`mdatp` refuses several commands to normal users. The widget never installs a
daemon, a sudoers rule or a polkit policy. Instead:

- **Reading exclusions** needs root. The Exclusions page asks once — you get one
  password prompt, the list is cached in memory until plasmashell restarts.
  Nothing is stored on disk.
- **Everything that changes state** prompts each time: deleting or restoring a
  quarantined file, allowing a threat, adding or removing an exclusion, toggling
  real-time protection or scheduled scans. The dialog shows the exact `mdatp`
  invocation that will run.
- **Reading status, quarantine, scan history and configuration needs no
  privileges**, so the overview, notifications and activity keep working without
  any prompt.

## Activity history

Defender does not write detections to journald, and its own logs are readable
only by root, so there is no local event log to display. The widget therefore
combines what Defender does report (`mdatp threat list`, `mdatp scan list`,
health fields) with the actions you take in the widget, and records the result:

```
~/.local/state/ms-defender-widget/activity.jsonl
```

Entries are de-duplicated by key, pruned to the retention you choose (90 days by
default) and capped at 5 000 events. Deleting the file resets the timeline; the
widget rebuilds what Defender still remembers.

## Configuration

Right-click the widget → *Configure*:

- refresh interval (10–600 s, default 30 s)
- history retention (7–365 days)
- notifications: threats, protection off, stale definitions
- default exclusion scope (`epp` or `global`)
- panel badge on or off

## How it works

```
contents/scripts/collect.sh   one JSON document: health, scheduled scan, threats,
                              quarantine, scan history, allowed threats
contents/scripts/history.sh   activity log: append with de-duplication, list,
                              export, clear
contents/ui/main.qml          data engine, polling, actions, notifications
contents/ui/*Page.qml         the five pages
```

`collect.sh` runs `mdatp` with `--output json`, merges the results and never
fails as a whole: a command that errors is reported in an `errors` field and the
rest of the state still renders. The widget polls it every 30 seconds; the Config
page additionally asks for `--deep`, which pulls the per-section
`mdatp health --details` documents that carry the `isManaged` flags.

## Limitations

- **Linux only.** It shells out to `mdatp`, which exists only on Linux and macOS.
- **One device.** It reads the local agent, not the Defender portal. A second
  machine needs its own widget.
- **Managed settings are read-only here.** If your organisation deploys
  `mdatp_managed.json`, the widget shows those values as *portal* and refuses to
  change them; exclusions from the portal cannot be removed locally either.
- **Notifications are informational.** They tell you what happened, but clicking
  one does not open the widget — Plasma does not hand a plasmoid the
  notification's invoked signal.
- **Scheduled scans are a preview feature** in Defender (`mdatp config
  scheduled-scan`, `[PREVIEW]`). The toggle disappears into a no-op on builds
  without it.
- **The activity list starts when you install the widget.** Defender's own
  history is recovered, but anything that happened before — and is no longer in
  `threat list` or `scan list` — was never recorded.

## Uninstall

```bash
kpackagetool6 --type Plasma/Applet --remove com.kdejaeger.msdefender
rm -rf ~/.local/state/ms-defender-widget
```

## License

MIT — see [LICENSE](LICENSE).

Not affiliated with, endorsed by, or supported by Microsoft. "Microsoft
Defender" is a trademark of Microsoft Corporation. The widget only reads state
and runs documented `mdatp` commands; whatever you change there is your
responsibility.
