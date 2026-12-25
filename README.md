# Plasma Island

<p align="center">
  <strong>All-in-one dynamic status pill & 3-zone top bar widget for KDE Plasma 6</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/KDE%20Plasma-6.0%2B-1d99f3?style=flat-square&logo=kde&logoColor=white" alt="KDE Plasma 6.0+">
  <img src="https://img.shields.io/badge/Qt-6-41cd52?style=flat-square&logo=qt&logoColor=white" alt="Qt 6">
  <img src="https://img.shields.io/badge/Version-1.4.0-7aa2f7?style=flat-square" alt="Version 1.4.0">
  <a href="https://store.kde.org/p/2382766"><img src="https://img.shields.io/badge/KDE%20Store-Plasma%20Island-1d99f3?style=flat-square&logo=kde&logoColor=white" alt="KDE Store"></a>
  <img src="https://img.shields.io/badge/License-GPL--2.0--or--later-blue?style=flat-square" alt="License GPL-2.0-or-later">
</p>

**Plasma Island** is a lightweight, customizable KDE Plasma 6 applet (`com.anzu.plasma-island`) that brings together a clock, weather, virtual workspace switcher, MPRIS media player with a mirrored soundwave visualizer, and a hardware and system status monitor with a shared polling timer into one clean capsule or full-width 3-zone bar.

---

## What's new in 1.4.0

The current package uses version **1.3.94**. See the [phase plan and test notes](docs/PLAN-1.4.0.md).

- **Inline popups** — Click Wi-Fi, Bluetooth, Clock, Volume, Media, Weather, Battery, CPU, RAM, temperature or network speed to open controls directly inside the widget.
- **Fluid Spring animations** — **Spring** is now the default animation style. Modules glide smoothly as sizes change, workspace dots animate when appearing/hiding, and detail popups morph height with a clean vertical offset (`14px` gap from the panel edge).
- **Volume popup & pill** — Click or drag the volume slider, scroll anywhere on the control row, toggle mute, or switch audio outputs. Changing volume stays in the volume pill by default instead of replacing the whole bar (toggleable under **Animations & Effects → Dynamic Island**).
- Click Wi-Fi to see cached networks, signal strength and saved profiles. Select **Refresh** for a new scan. Use **Connect** or **Disconnect** for saved profiles. Open **Network settings** for new profiles. Plasma handles authentication.
- Click Bluetooth to manage paired devices. Select an adapter if several are available, then choose **Turn on**, **Turn off**, **Connect** or **Disconnect**. **Unblock** clears a software radio block. Pair new devices in **Bluetooth settings**.
- Click CPU, RAM, temperature or network speed to open a graph. The graphs keep up to 60 samples in memory at the status refresh interval. Power saving keeps at least 10 seconds between samples.
- CPU, memory and temperature show current, average and peak readings. RAM includes used and total GiB. Extra CPU sensor values appear on the next refresh when supported.
- Network traffic shows download and upload across the listed Ethernet and Wi-Fi interfaces. Rates need two samples. Gaps mark unavailable readings or a new baseline.
- Click the clock to open the calendar. Use the arrow keys to move by day or week, Page Up and Page Down to change months, and Home or **Today** to return to today.
- Output selection requires Plasma's audio module (`plasma-pa`). Without it, `wpctl` provides basic controls when available.

## Preview

![Plasma Island 1.4.0 Preview](assets/preview-1.4.0.png)

![Plasma Island Preview](assets/preview.png)

### 1.4 beta on a bottom panel

Light mode at 125% scale with simulated playback.

![Calendar in light mode](assets/calendar-light.png)
![Playback in light mode](assets/media-light.png)

### Detail panels in 1.3.0

The following previews use simulated media, weather and battery data.

![Playback controls](assets/media.png)
![Weather details](assets/weather.png)
![Battery details](assets/battery.png)

[Appearance settings](assets/appearance.png) · [Animation settings](assets/effects.png) · [Release notes](CHANGELOG.md)

---

## Features

- **Clock** — 12h/24h format, optional seconds, and locale-aware date.
- **Weather** — Live temperature and conditions (`°C`/`°F`) with manual city or auto-location. Weather requests go to wttr.in. Location edits take effect on Apply or OK.
- **Dynamic Island** — Volume, mute and charger changes temporarily replace the controls with a centered indicator. Scroll to keep adjusting volume, click to dismiss, or wait for the selected display time (1–8 seconds, default 2). The capsule returns to its previous layout without moving adjacent panel widgets. Choose which indicators appear under **Animations & Effects → Dynamic Island**. Each needs its corresponding status module enabled under **Modules**. Open detail panels take priority.
- **Detail panels** — The background, opacity, corners, gradient, border and shadow follow the pill. Click a cover or track title for playback controls. Weather details show the location, feels-like temperature, humidity, wind and last successful update. Use the refresh button to retry a failed update. Battery details include charge level, widget power saving and a time estimate when Plasma provides one. Close a panel with Escape, its close button or a tap on empty widget space.
- **Workspaces** — A sliding desktop indicator with click switching, scroll cycling, and an optional hide-empty toggle. The indicator moves instantly during power saving.
- **Adaptive layout** — Both panel layouts fit the available height and hide the waveform on narrow panels before scaling the remaining controls.
- **Animations** — Under **Animations & Effects**, choose Smooth, Spring or Linear and set the speed from 50% to 200% relative to KDE (default 100%). Hover highlights, popup transitions, track transitions, title scrolling and the visualizer have separate switches. Use **Preview** to try the selected motion and visualizer without starting playback. Disabling animations in the widget or KDE makes transitions instant, hides the waveform and stops title scrolling.
- **Power saving** — Under **General → Power saving**, choose **On battery** (default), **Always**, or **Never**. Saving disables animations, hides the waveform and stops title scrolling, sets a minimum status refresh interval of 10 seconds, and slows fallback media polling to 5 seconds. Automatic switching requires Plasma’s battery model.
- **Media Player** — Album covers crossfade as tracks change. Long titles loop from right to left and pause on hover. The visualizer follows 29 frequency bands in three styles, Mirrored bars, Dots and Fine lines. Click the cover or title to see elapsed time and duration, then click or drag the timeline to seek. The timeline is read-only for non-seekable tracks and hidden when duration is unknown. Native MPRIS players can also expose shuffle and repeat controls.
- **System Status** — Wi-Fi, Bluetooth devices, battery, volume (mute & scroll), network speed, CPU, temperature, RAM, and quick Settings/KRunner shortcuts.
- **Interaction** — Hover and press highlights keep the click targets fixed. The active workspace and connected devices use the accent color. Battery icons show the charge level and turn green while charging.
- **Appearance** — Full-width 3-zone bar or compact pill, Dark, Light and Follow KDE modes, `0%–100%` opacity, custom colors, optional hover tooltips, and individual gradient, border and shadow controls. Under **Appearance**, select **Follow KDE** to use system colors or enable **Use album colors for media** to tint the waveform, play button, timeline and media panel when artwork is available.

---

## Appearance presets

Tokyo Night is the default for new widgets and appearance resets. In **Appearance**, select Minimal, Glass, Midnight, Nord, Catppuccin, Tokyo Night, OLED Black or KDE Adaptive. Presets set colors, opacity, corner radius and surface effects. They keep your widget size, module layout and animation preferences. KDE Adaptive follows the desktop palette and keeps your custom colors for later. Glass uses transparency and shading without compositor blur.

Use **Color pairs** for the original four dark and four light palettes. These change only the background and accent. The animation and indicator settings previously in **General** keep their saved values under **Animations & Effects**.

## Requirements

- **KDE Plasma 6.0+** & **Qt 6** (`qt6-declarative`, `kirigami`, `kcmutils`, `ki18n`, `plasma5support`)
- Runtime CLI utilities (all optional per module):
  - `bash` and `awk` — Status monitoring
  - `playerctl` — Fallback when Plasma’s native MPRIS model is unavailable (`plasma-browser-integration` recommended for browser thumbnails)
  - `parec` + `python3` — Live PipeWire FFT waveform analyzer (optional; falls back to procedural pulse)
  - `plasma-nm` and NetworkManager — Cached Wi-Fi list and connection states
  - `nmcli` — Wi-Fi badge and explicit scan requests
  - `busctl` — Saved Wi-Fi profile activation and deactivation, Bluetooth badge
  - `bluez-qt` and BlueZ — Bluetooth power, adapter selection and paired devices
  - `kcmshell6` — Explicit shortcuts to Network and Bluetooth settings
  - `wpctl` (WirePlumber / PipeWire) — Volume controls and fallback volume readings
  - `qdbus6` — Virtual desktop switching and seek capability checks with the playerctl fallback

---

Plasma Island uses Plasma’s audio and battery models when available. Otherwise, external changes appear on the next status refresh. The battery fallback combines system batteries by energy when available and otherwise averages their percentages. It infers the power source from the battery status.

## Installation

### Local 1.4.0 package

Run these commands in the directory containing the package and its checksum.

```bash
sha256sum -c plasma-island-1.3.94.plasmoid.sha256
kpackagetool6 -t Plasma/Applet -i ./plasma-island-1.3.94.plasmoid
```

For an existing installation, replace `-i` with `-u`. Sign out and back in to reload the applet if Plasma still shows the previous version.

### From KDE Store
Install directly via **Add or Manage Widgets → Get New... → Download New Plasma Widgets** (search **Plasma Island**), or download from [store.kde.org/p/2382766](https://store.kde.org/p/2382766).

### From Source
```bash
git clone https://github.com/anzuu-dev/kde-plasma-island.git
cd kde-plasma-island
kpackagetool6 -t Plasma/Applet -i .
```

### Upgrade Existing Installation
```bash
kpackagetool6 -t Plasma/Applet -u .
systemctl --user restart plasma-plasmashell.service
```

### Development Symlink (Live Edits)
```bash
ln -s "$(pwd)" ~/.local/share/plasma/plasmoids/com.anzu.plasma-island
systemctl --user restart plasma-plasmashell.service
```

### Uninstall
```bash
kpackagetool6 -t Plasma/Applet -r com.anzu.plasma-island
```

---

## Usage

1. Right-click your **Desktop** or **Top Panel** → **Add or Manage Widgets...**
2. Search for **Plasma Island** and add it.
3. For a full-width desktop bar, enter **Edit Mode** and resize the widget horizontally to span your screen (or place it inside a full-width Top Panel).
4. Right-click the widget → **Configure Plasma Island...** to customize **General**, **Appearance**, **Animations & Effects**, and **Modules**.

---

## Testing and packaging

With the Qt 6 tools on your PATH, run the following from the repository root.

```bash
qmllint --max-warnings 0 contents/ui/*.qml contents/config/*.qml tests/*.qml
qmltestrunner -input tests
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmltestrunner -input tests
python3 -B -m unittest discover -s tests
python3 -B tools/package.py
```

The build writes a versioned package and SHA-256 file to `dist/`. The archive contains the applet, metadata and license. The tests check configuration coverage, package contents and reproducibility.

With Qt 6.12.1, a standalone `PlasmaCore.Dialog` also reproduces the `PlasmaQuick::Dialog.visible` property warning and an intermittent `QObject::installEventFilter` warning in the test runner. Offscreen tests may additionally report unsupported window masks and raising windows.

## Project Structure

```text
kde-plasma-island/
├── assets/
├── tests/
├── tools/package.py
├── CHANGELOG.md
├── contents/
│   ├── config/
│   │   ├── config.qml
│   │   ├── Translations.qml
│   │   └── main.xml
│   ├── icons/
│   │   └── plasma-island.svg
│   ├── scripts/
│   │   ├── audio_bass.py
│   │   ├── status.sh
│   │   └── wifi.sh
│   ├── screenshot.png
│   └── ui/
│       ├── main.qml
│       ├── IslandPanel.qml
│       ├── DynamicIsland.qml
│       ├── IslandMotion.qml
│       ├── IslandSurface.qml
│       ├── IslandLabel.qml
│       ├── IslandFeedback.qml
│       ├── IslandDetails.qml
│       ├── DetailAction.qml
│       ├── DetailCaption.qml
│       ├── DetailSummary.qml
│       ├── CalendarDetails.qml
│       ├── VolumeDetails.qml
│       ├── BatteryDetails.qml
│       ├── WeatherDetails.qml
│       ├── MediaDetails.qml
│       ├── IslandPalette.qml
│       ├── NativeMedia.qml
│       ├── BatteryMonitor.qml
│       ├── VolumeMonitor.qml
│       ├── ClockWidget.qml
│       ├── WeatherWidget.qml
│       ├── WorkspaceWidget.qml
│       ├── MediaWidget.qml
│       ├── MediaArtwork.qml
│       ├── MediaTimeline.qml
│       ├── MediaTitle.qml
│       ├── MediaWaveform.qml
│       ├── StatusWidget.qml
│       ├── SystemMonitor.qml
│       ├── SystemDetails.qml
│       ├── HistoryChart.qml
│       ├── ConnectionSession.qml
│       ├── ConnectionDetails.qml
│       ├── WifiBackend.qml
│       ├── BluetoothBackend.qml
│       ├── ConfigGeneral.qml
│       ├── ConfigAppearance.qml
│       ├── ConfigEffects.qml
│       ├── ConfigModules.qml
│       └── LiveConfigSync.qml
├── LICENSE
├── metadata.json
└── README.md
```

---

## Support my work

I'm an independent developer from Indonesia, where the government sucks, the cost of living keeps rising, and developers still need to eat.

If you enjoy Plasma Island, consider supporting my work. Your donation keeps me fed, caffeinated, and motivated to build more cool open-source projects.

Every coffee counts.

[Support me on Ko-fi](https://ko-fi.com/anzu483169)

---

## License

Licensed under the [GPL-2.0-or-later](LICENSE) license. See [`metadata.json`](metadata.json) for plugin metadata.
