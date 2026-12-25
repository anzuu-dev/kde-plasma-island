# Changelog

## 1.4.0-beta.2 (package 1.3.94)

- Use a light background when light mode inherits the default Tokyo Night color. Keep other custom colors intact.
- Skip malformed CPU samples while preserving available network readings.
- Added regression tests for keyboard navigation, disabled modules, connection timeouts and stale replies.

## 1.4.0-beta.1 (package 1.3.93)

- Click Wi-Fi for cached networks, signal strength, explicit refresh and saved profile controls. Network settings open only through the settings button.
- Click Bluetooth to choose an adapter, change power and connect or disconnect paired devices. Clicking the panel badge no longer toggles the radio.
- Show pending and failed operations. Keep the other modules usable when a connectivity plugin is missing.

## 1.4.0-alpha.2 (package 1.3.92)

- Click CPU, RAM, temperature and network speed to inspect the latest 60 readings. The graphs reuse the status timer and leave gaps for unavailable data.
- Added used and total memory, on-demand CPU sensor details, upload speed and interface names.
- Reset rates after counter resets, interface changes and long sampling interruptions.

## 1.4.0-alpha.1 (package 1.3.91)

- Click the clock to browse a locale-aware calendar with keyboard navigation and a Today button.
- Click volume for a slider, mute button and output selection. Middle-click now toggles mute. Scroll still adjusts volume.
- Reuse one popup across modules. Only the open view is loaded, and switching modules moves the popup to the selected control.
- Keep backgrounds and covers visible under software rendering by skipping shader effects.

## 1.3.5

- Unified battery readings across the status bar, indicator and detail panel. Skip battery polling when Plasma supplies the data.
- Combined multiple system batteries in the fallback, checked all Bluetooth adapters and restricted temperature readings to recognized CPU sensors.
- Kept multiline titles and literal colons intact in playerctl metadata and prioritized playing sessions over paused sessions.
- Stopped the waveform analyzer when the widget is hidden and limited polling to 20 requests per second.
- Deferred weather location changes until Apply or OK.

## 1.3.4

- Made Tokyo Night the default for new widgets and appearance resets. The effects preview now follows the widget theme.

## 1.3.3

- Media, weather and battery detail panels now share the pill’s background color, opacity, corner radius, gradient, border and shadow. Background opacity leaves text and controls unchanged.

## 1.3.2

- Restored continuous right-to-left scrolling for long titles at 15 logical pixels per second. Fixed stale truncation when switching from a short title to a longer one.

## 1.3.1

- Widened the title area to 148 logical pixels. Long titles scroll only through the overflow at 15 logical pixels per second with pauses at both ends and on hover.
- Mapped the 29 default bars to individual frequency ranges and reduced the taper at the edges.

## 1.3.0

- Added temporary volume and charging indicators and detail panels for media, weather and battery.
- Added seek controls, native MPRIS integration, three waveform styles and optional artwork colors.
- Added eight appearance presets and a dedicated Animations & Effects page. Existing settings retain their keys.
- Adapted transitions to KDE animation speed and power saving. Narrow panels hide the waveform before scaling controls.
- Aligned the clock with second or minute boundaries and stopped updates while hidden.
- Limited window tracking to the hide-empty workspace mode.
- Delayed audio analysis during rapid layout changes, stopped late workers after playback ends and spaced out retries after failures.
