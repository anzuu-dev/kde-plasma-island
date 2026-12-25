# Plasma Island 1.4.0 — Interactive Island

Proposed scope · Baseline 1.3.5

A 1.2.0 user described some elements as static and others as opening a new window. The comment did not name specific modules. This plan targets the interactions that still require leaving the panel or offer no detail view in 1.3.5.

**Release goal.** Users can inspect common status information and perform everyday actions in one popup attached to the selected module. External settings open only through an explicit shortcut. KDE may still request authentication through its own system dialog.

## Interaction contract

| Target | Primary click | Other interactions |
| --- | --- | --- |
| Clock and date | Open a calendar with today selected | Previous month, next month, Today and keyboard navigation |
| Volume | Open volume slider, mute and output selector | Preserve wheel adjustment. Move single-click mute to middle click and provide a visible mute button |
| Bluetooth | Show adapter power and paired devices | Move the current direct toggle inside the popup. Connect or disconnect a paired device |
| Wi-Fi | Show current connection, signal and available networks | Connect using a saved profile, disconnect or request a refresh. Offer an explicit Network Settings link |
| CPU, RAM, temperature | Open one system view focused on the chosen metric | Show CPU and RAM history, memory used and total, and recognized sensor readings |
| Network speed | Show receive and transmit rates with history | Identify which interfaces contribute to the totals |
| Media, weather, battery | Keep the existing detail views | Preserve seek, refresh and charge estimates |
| Workspace, Settings, KRunner | Keep existing actions | Workspace click and scroll remain local. Settings and KRunner remain explicit launchers |

The volume and Bluetooth click changes are included in the phase 4 preview. Keep panel context menus accessible. Provide a keyboard path to each new view and accessible names for icon buttons.

## Delivery sequence

### 1. Establish the popup behavior and check backend support

- [x] Record the 1.3.5 test baseline and manually check media, battery and weather on a Plasma panel.
- [x] Check installed Plasma audio, NetworkManager and Bluetooth APIs against the oldest supported Plasma version and a current version. Document required packages, unavailable actions and fallback behavior before implementing controls.
- [x] Keep one Plasma dialog in `IslandDetails.qml`. Extract section content into separate QML components loaded on demand. Keep theme, focus, dismissal and transitions in the shared dialog.
- [x] Route section requests through `IslandPanel.qml`. Pass the clicked control as the anchor from the media, weather and battery controls. Preserve the existing priority of an open popup over temporary indicators.

**Pass when** clicking another module switches the content and anchor in one action. Clicking the same module, pressing Escape or clicking outside closes the popup. Disabling a module closes its view. Old close animations cannot hide a newly selected view.

#### Phase 1 test build 1.3.90

The numeric development version sorts after 1.3.5 and before 1.4.0. The stable 1.3.5 package and its checksum remain in `dist/`. Calendar and volume views start in phase 2.

- The 1.3.5 baseline passed 8 Python tests and 27 QML checks. Both the baseline and preview ran in an isolated Plasma 6.8.4 Wayland panel with simulated data. The media, weather and battery dialogs measured 348 × 206, 348 × 212 and 348 × 197 logical pixels respectively for the same test data.
- The new routing test clicks the title, weather and battery controls, checks the anchor and loader, refreshes simulated weather, interrupts a close animation, disables the selected control and checks Escape and repeat-click dismissal. Existing tests cover the close button, empty panel space and motion settings.
- Only the selected page is instantiated. Closing clears the page and anchor. The dialog retains focus handling, header, theme and transitions. On Qt Quick's software renderer, skip shader effects so the surface and artwork stay visible. This omits shadows and artwork corner masking on that renderer.

#### Backend checks for later phases

Compared KDE's 6.0.0 source tags with installed QML type metadata from plasma-pa and plasma-nm 6.8.4 and bluez-qt 6.33.0. Package names below are for Arch Linux. This is an API review. Runtime testing on Plasma 6.0 and live connection changes remain pending for the relevant phases.

| Module | API evidence | Compatibility and fallback |
| --- | --- | --- |
| Audio | [6.0 registrations](https://github.com/KDE/plasma-pa/blob/v6.0.0/src/qml/plugin.cpp), [sink model](https://github.com/KDE/plasma-pa/blob/v6.0.0/src/pulseaudio.h), [device](https://github.com/KDE/plasma-pa/blob/v6.0.0/src/device.h) | `plasma-pa` provides `org.kde.plasma.private.volume`. In 6.0 use `SinkModel.defaultSink` or `preferredSink`. The installed module exposes `Server.defaultSink`. Do not require the singleton for the older backend. Check the writable device default property before enabling selection. Keep `wpctl` volume controls when available. Disable the selector without a working model. |
| Wi-Fi | [6.0 model and scan](https://github.com/KDE/plasma-nm/blob/v6.0.0/applet/contents/ui/PopupDialog.qml), [connection actions](https://github.com/KDE/plasma-nm/blob/v6.0.0/applet/contents/ui/ConnectionItem.qml) | `plasma-nm` and `networkmanager` supply the network model and service. Both versions expose `Handler.requestScan`, activation with connection, device and specific paths, and deactivation with connection and device paths. Without these capabilities, keep the cached `nmcli` status and explicit settings shortcut. |
| Bluetooth | [6.0 devices model](https://github.com/KDE/bluez-qt/blob/v6.0.0/src/imports/DevicesModel.qml), [device](https://github.com/KDE/bluez-qt/blob/v6.0.0/src/device.h), [adapter](https://github.com/KDE/bluez-qt/blob/v6.0.0/src/adapter.h) | `bluez-qt` and BlueZ provide `org.kde.bluezqt` and the system service. Both expose adapter power, pairing state and asynchronous connect and disconnect calls. Without a usable adapter or service, disable device actions. Keep power controls only when their backend is available. |

### 2. Ship a testable calendar and audio preview

- [x] Add a locale-aware month grid, week start, today highlight and navigation. Test leap years, December to January and midnight rollover.
- [x] Extend `VolumeMonitor.qml` with output discovery and selection where supported. Share the same sink state with the panel, slider and volume indicator. Preserve the 1.3.5 volume-up limit.
- [x] Handle a missing or unplugged sink. Disable unsupported controls and retain existing working volume shortcuts.

**Pass when** changing the default sink elsewhere updates the popup, opening it never changes volume, and adjusting the slider does not replace the open popup with the temporary indicator.

#### Phase 2 preview 1.3.91 (1.4.0-alpha.1)

The package uses the numeric version 1.3.91 for upgrades from the phase 1 build. Click the clock to select a date, or open it with Enter or Space. Arrow keys move by day or week, Page Up and Page Down change months, and Home selects today. The calendar follows the clock across midnight while today is selected.

Click the volume icon to choose an output, adjust the slider or mute. Middle-click toggles mute. Scroll changes volume in five-point steps. The native backend reads the default flag on each sink. A change of device during a drag cancels pending edits. The wpctl fallback offers volume and mute without device selection.

The preview was checked on Plasma 6.8.4 with a private PipeWire session and two virtual outputs. Tests covered switching outputs in both directions, external default changes, mute, volume, removing the last sink and preserving the open popup. A simulated wpctl executable captured click, drag and mute commands. Physical hot-plug and Plasma 6.0 runtime behavior remain unverified.

### 3. Add system and network graphs

- [x] Extend `contents/scripts/status.sh` and its parser together for RAM totals and transmit counters. Retain the existing panel readings and keep SSIDs containing separators intact.
- [x] Reuse the status timer. Keep at most 60 timestamped samples per metric in memory. Collect extra detail only while needed. Keep the configured refresh interval and the 10-second power-saving minimum.
- [x] Label elapsed time and units. Show gaps for unavailable data. Reset rate baselines on counter resets or interface changes. Never substitute unrelated sensors for CPU temperature.

**Pass when** the first sample shows a pending rate, missing devices show an unavailable state, reopening the popup creates no duplicate timer, and history remains bounded after 60 samples.

#### Phase 3 preview 1.3.92 (1.4.0-alpha.2)

CPU, memory, temperature and network speed open a shared graph view. The existing status timer records up to 60 timestamped samples in memory for enabled metrics. The graph only exists while the view is open. The temperature page requests additional readings from the selected CPU sensor driver on the next poll and clears them when closed.

Network speed sums Ethernet and Wi-Fi interfaces whose names start with `eth`, `en` or `wl`. It excludes loopback and typical VPN interfaces. The graph lists the contributing names. A missing reading leaves a gap. CPU and network rates require two consecutive valid snapshots. A counter reset, interface change or long sampling interruption starts a new baseline.

In an isolated Plasma 6.8.4 Wayland panel, live Linux readings updated through the shared timer. The system reported 13 sensor values while the temperature view was open and none after switching away. A separate run used simulated history to inspect the four graph layouts. Tests cover SSID delimiters, dropped readings, counter resets, changing interfaces, history bounds and timer reuse.

### 4. Add Bluetooth and Wi-Fi controls

- [x] Implement paired-device controls first, including adapter selection when multiple adapters exist. Show pending, failed, blocked and disconnected states.
- [x] Use the network service's profile and access point identifiers. Handle duplicate names, hidden networks, unavailable services and canceled authorization. Show cached results on open and scan only on explicit refresh.
- [x] Require an explicit action to change connectivity. Use KDE's authentication flow for secrets. Never pass passwords in commands, save them in widget settings or include them in logs.
- [x] Keep optional backends isolated so a missing plugin cannot prevent the applet from loading. Show the reason and an explicit settings link when an operation is unavailable.

**Pass when** opening or closing a view leaves connections unchanged. A failed operation restores controls and reports the real device state. Test with simulated backends first and use a dedicated test connection for live disconnect tests.

#### Phase 4 preview 1.3.93 (1.4.0-beta.1)

The Wi-Fi and Bluetooth badges open the shared popup. Optional models load on demand. An outstanding request keeps its model alive during an authorization prompt. State changes, command errors and a deadline clear the pending state. The applet does not request pairing or create Wi-Fi profiles.

Wi-Fi reads the plasma-nm model and uses NetworkManager's D-Bus methods through `busctl`. The helper accepts only numeric object paths under NetworkManager's profile, device and access point namespaces. Before deactivation it checks that the target device still uses the chosen profile. Only Refresh runs `nmcli device wifi rescan`. Network names and passwords are never passed to the helper. This avoids the [Plasma 6.0 Handler secret-error path](https://github.com/KDE/plasma-nm/blob/v6.0.0/libs/handler.cpp) that calls removeConnection.

BluezQt supplies the selected adapter and paired devices. Software unblocking is a separate action and can affect all adapters. Hardware blocks disable power actions. Services and devices are not changed when opening or closing the popup.

Validation used read-only native models in an isolated Plasma 6.8.4 Wayland panel, simulated devices and a mock NetworkManager service on a private D-Bus. The command tests also verify rejection of a changed active profile. Live disconnects, radio power changes and physical pairing were not performed. A dedicated test connection and physical adapter are still needed for end-to-end hardware validation before the stable release.

### 5. Validate and package

- [x] Add QML tests for popup switching, keyboard focus, calendar boundaries, output removal, connection failures and disabled modules. Add Python fixtures for telemetry parsing, missing sensors and counter resets.
- [x] Run the repository lint, QML and Python suites documented in the README. Check the full widget in a real Wayland panel at top and bottom edges, compact and full width, fractional scaling, light and dark themes, disabled animations and power saving.
- [x] Compare idle and open-popup CPU, memory, timers and subprocess counts against 1.3.5 under the same workload. Check again after repeated open and close cycles. No new polling process should remain after dismissal.
- [x] Test an upgrade from 1.3.5 with customized settings. Verify the installed package includes the new views and helpers. Update preview metadata, screenshots, README, changelog and checksum.

#### Phase 5 preview 1.3.94 (1.4.0-beta.2)

Qt lint passed with zero warnings. The native and offscreen QML runs each passed 40 checks, and 16 Python tests passed. The first native calendar test missed a key while focus was changing. It now waits for calendar focus before sending the key. Two subsequent native runs passed.

An isolated Plasma 6.8.4 Wayland session upgraded from 1.3.5 using kpackagetool6. The panel configuration stayed byte-identical during upgrade. The updated widget loaded the customized radius, light mode and power saving settings. The installed 51 files matched the archive. Visual checks covered a dark top panel at 100% and light bottom panels at 125% with compact and full-width layouts, animations off and power saving on. The light-mode check exposed an inherited dark default background, corrected in this build.

#### Short performance comparison

Each version ran for 30 seconds in a separate virtual KWin session with software rendering, the same paused media and weather fixtures, waveform off and a three-second status interval. Measurements cover the whole plasmashell process. CPU values are user plus system ticks converted to milliseconds, excluding child processes. RSS is the end-of-window value.

| Window | 1.3.5 CPU / RSS | 1.3.94 CPU / RSS |
| --- | --- | --- |
| Idle, seconds 2–5 | 10 ms / 168.5 MiB | 10 ms / 168.6 MiB |
| Media open, seconds 7–10 | 10 ms / 169.8 MiB | 0 ms / 170.0 MiB |
| After eight more cycles, seconds 23–30 | 20 ms / 170.7 MiB | 0 ms / 171.1 MiB |

Both runs launched the status helper 10 times. No direct child remained at the final sample. Separate timer traces showed the same three steady timers for the clock, weather and status. The paused popup added no recurring timer. One-second process samples can miss short-lived commands. CPU resolution was 10 ms, so zero recorded ticks do not establish zero cost. This short check cannot establish a speedup or rule out long-term memory growth.

- [ ] Before stable release, test Wi-Fi authentication, rescan, connect and disconnect on a dedicated connection and Bluetooth power and paired device actions on physical hardware. Keep 1.3.5 as the stable release until validation is complete.

**Release decision.** Treat stages 1–2 as the first reviewable preview. Stages 3 and 4 can proceed independently after stage 1. Keep the 1.4.0 label for the tested scope. If a backend cannot support a planned action, record the limitation and revisit scope before release.

## Deferred

Calendar account integration, event editing, Bluetooth pairing, custom Wi-Fi credential forms, process management and persistent graph history are outside this proposed release.
