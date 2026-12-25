# Plasma Island

<p align="center">
  <strong>All-in-one dynamic status pill & 3-zone bar widget for KDE Plasma 6</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/KDE%20Plasma-6.0%2B-1d99f3?style=flat-square&logo=kde&logoColor=white" alt="KDE Plasma 6.0+">
  <img src="https://img.shields.io/badge/Qt-6-41cd52?style=flat-square&logo=qt&logoColor=white" alt="Qt 6">
  <img src="https://img.shields.io/badge/Version-1.4.0-7aa2f7?style=flat-square" alt="Version 1.4.0">
  <a href="https://store.kde.org/p/2382766"><img src="https://img.shields.io/badge/KDE%20Store-Plasma%20Island-1d99f3?style=flat-square&logo=kde&logoColor=white" alt="KDE Store"></a>
  <img src="https://img.shields.io/badge/License-GPL--2.0--or--later-blue?style=flat-square" alt="License GPL-2.0-or-later">
</p>

**Plasma Island** (`com.anzu.plasma-island`) combines a clock, calendar, weather, virtual workspaces, MPRIS media player with a live waveform visualizer, Wi-Fi/Bluetooth controls, and system monitoring inside one customizable capsule or full-width 3-zone bar.

---

## Preview

![Plasma Island 1.4.0 Preview](assets/preview.png)

<table align="center">
  <tr>
    <td align="center" valign="middle"><img src="assets/calendar-light.png" width="250" alt="Calendar (Light)"></td>
    <td align="center" valign="middle"><img src="assets/media-light.png" width="250" alt="Media (Light)"></td>
  </tr>
</table>

<table align="center">
  <tr>
    <td align="center" valign="middle"><img src="assets/media.png" width="225" alt="Media controls"></td>
    <td align="center" valign="middle"><img src="assets/weather.png" width="225" alt="Weather details"></td>
    <td align="center" valign="middle"><img src="assets/battery.png" width="225" alt="Battery details"></td>
  </tr>
</table>

<p align="center">
  <a href="assets/appearance.png">Appearance settings</a> ·
  <a href="assets/effects.png">Animation settings</a> ·
  <a href="CHANGELOG.md">Release notes</a> ·
  <a href="docs/PLAN-1.4.0.md">1.4.0 plan</a>
</p>

---

## What's New in 1.4.0

- **Inline popups** — Clock (calendar), Wi-Fi, Bluetooth, Volume, Media, Weather, Battery, CPU, RAM, temperature, and network speed now open directly inside the widget.
- **System graphs** — 60-sample in-memory history graphs for CPU, RAM, temperature, and network traffic (download/upload).
- **Wi-Fi & Bluetooth** — Scan and connect/disconnect saved Wi-Fi profiles, toggle Bluetooth adapters, and manage paired devices. New profiles/pairing open KDE Settings for authentication.
- **Spring motion & spacing** — **Spring** is the default animation style with smooth layout gliding, popup height morphing, and a `14px` gap from the panel edge.
- **Volume popup & pill** — Click/drag slider, scroll wheel support, mute toggle, and audio output switcher. Volume changes stay in the pill by default (toggleable in **Animations & Effects → Dynamic Island**).

> Current package version in `metadata.json`: **`1.3.94`**.

---

## Features

- **Clock & Calendar** — 12h/24h, optional seconds, date, and keyboard-navigable calendar.
- **Weather** — Live temperature and details via `wttr.in` (`°C`/`°F`), manual city or auto-location.
- **Workspaces** — Sliding pill indicator, click/scroll switching, and optional hide-empty toggle.
- **Media Player** — Native MPRIS (with `playerctl` fallback), crossfading cover art, seekable timeline, shuffle/repeat, and 29-band PipeWire waveform visualizer (3 styles).
- **System Status** — Wi-Fi, Bluetooth, volume, battery, CPU, RAM, temperature, network speed, and quick Settings/KRunner shortcuts.
- **Themes & Layout** — Compact pill or full-width 3-zone bar, 8 presets (default: **Tokyo Night**), Dark/Light/Follow KDE, custom colors, opacity, radius, and album-color tinting.
- **Power Saving** — Automatically disables animations/waveform and slows polling on battery.

---

## Requirements

- **KDE Plasma 6.0+** & **Qt 6** (`qt6-declarative`, `kirigami`, `kcmutils`, `ki18n`, `plasma5support`)
- Optional per module: `bash`, `awk`, `playerctl`, `parec`, `python3`, `plasma-pa`, `wpctl`, `plasma-nm`, `nmcli`, `busctl`, `bluez-qt`, `kcmshell6`, `qdbus6`.

---

## Installation

### Local 1.4.0 Package
```bash
sha256sum -c plasma-island-1.3.94.plasmoid.sha256
kpackagetool6 -t Plasma/Applet -i ./plasma-island-1.3.94.plasmoid
```
*(Use `-u` instead of `-i` to upgrade an existing install.)*

### From KDE Store
**Add or Manage Widgets → Get New... → Download New Plasma Widgets** → search **Plasma Island**, or download from [store.kde.org/p/2382766](https://store.kde.org/p/2382766).

### From Source
```bash
git clone https://github.com/anzuu-dev/kde-plasma-island.git
cd kde-plasma-island
kpackagetool6 -t Plasma/Applet -i .
```

### Upgrade / Uninstall
```bash
# Upgrade
kpackagetool6 -t Plasma/Applet -u .
systemctl --user restart plasma-plasmashell.service

# Uninstall
kpackagetool6 -t Plasma/Applet -r com.anzu.plasma-island
```

---

## Testing & Packaging

```bash
qmllint --max-warnings 0 contents/ui/*.qml contents/config/*.qml tests/*.qml
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmltestrunner -input tests
python3 -B -m unittest discover -s tests
python3 -B tools/package.py
```

---

## Support

If you enjoy Plasma Island, consider buying me a coffee on [Ko-fi](https://ko-fi.com/anzu483169).

## License

[GPL-2.0-or-later](LICENSE) — see [metadata.json](metadata.json).
