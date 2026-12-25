// StatusWidget.qml — Plasma Island for KDE Plasma 6
// Optimized: Single unified atomic bash telemetry (one polling cycle), coretemp/k10temp priority, non-scanning WiFi, tabular numbers
pragma ComponentBehavior: Bound
import QtQuick
import "../config" as IslandConfig
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid

Item {
    id: root
    required property var config
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }

    readonly property bool showWidget: root.config.showStatusWidget
    readonly property bool showGroup1: root.config.statusShowNetwork || root.config.statusShowBluetooth
    readonly property bool showGroup2: (root.config.statusShowBattery && batteryPercent >= 0)
                                       || root.config.statusShowVolume
    readonly property bool showGroup3: root.config.statusShowNetSpeed || root.config.statusShowCpu
                                       || root.config.statusShowTemp || root.config.statusShowRam
    readonly property bool needsTelemetry: showWidget && (showGroup1 || showGroup3
                                           || (root.config.statusShowBattery && !nativeBattery)
                                           || (root.config.statusShowVolume && !audio))
    readonly property bool hasAnyModule: showWidget && (showGroup1 || showGroup2 || showGroup3 || root.config.statusShowActions)
    required property IslandMotion motion
    readonly property int pollSeconds: Math.max(motion.powerSaving ? 10 : 1, parseInt(root.config.statusRefreshInterval) || 3)
    property real uiScale: 1.0

    visible:        hasAnyModule
    implicitWidth:  hasAnyModule ? mainRow.implicitWidth + Math.round(20 * uiScale) : 0
    implicitHeight: Math.round(34 * uiScale)

    // ── State ─────────────────────────────────────────────────────
    property string wifiSsid:        ""
    property bool   wifiConnected:   false
    property bool   bluetoothOn:     false
    property var nativeBattery: motion.batteryModel
    property int polledBattery: -1
    property string polledState: ""
    readonly property int batteryPercent: nativeBattery?.percent ?? polledBattery
    readonly property string batteryState: nativeBattery?.chargeLabel ?? polledState
    onNativeBatteryChanged: {
        polledBattery = -1
        polledState = ""
    }
    signal batteryDetailsRequested(Item anchor)
    readonly property bool batteryCharging: batteryState === "charging"
    readonly property string batteryIcon: {
        const level = Math.round(Math.max(0, Math.min(100, batteryPercent)) / 10) * 10
        return "battery-" + String(level).padStart(3, "0") + (batteryCharging ? "-charging" : "") + "-symbolic"
    }
    readonly property string batteryLabel: {
        switch (batteryState) {
        case "charging": return translations.i18n("Charging")
        case "discharging": return translations.i18n("Discharging")
        case "full": return translations.i18n("Full")
        case "not charging": return translations.i18n("Not charging")
        default: return translations.i18n("Unknown")
        }
    }
    Loader {
        id: nativeAudio
        active: root.showWidget && root.config.statusShowVolume
        source: "VolumeMonitor.qml"
    }
    signal volumeDetailsRequested(Item anchor)
    property var audio: nativeAudio.item
    readonly property bool liveVolume: (audio?.percent ?? -1) >= 0
    property int polledVolume: -1
    property bool polledMute: false
    readonly property int volumePercent: audio ? audio.percent : polledVolume
    readonly property bool volumeMuted: audio ? audio.muted : polledMute
    signal metricRequested(string metric, Item anchor)
    property bool sensorDetails: false
    readonly property SystemMonitor monitor: SystemMonitor {}
    readonly property string netSpeed: monitor.latest?.rx != null ? formatSpeed(monitor.latest.rx) : "—"
    readonly property int cpuPercent: monitor.latest?.cpu ?? -1
    readonly property string cpuTemp: String(monitor.latest?.temp ?? "--")
    readonly property int ramPercent: monitor.latest?.ram ?? -1
    readonly property string metricFlags: [showWidget, config.statusShowCpu, config.statusShowRam,
        config.statusShowTemp, config.statusShowNetSpeed].join(",")
    onMetricFlagsChanged: monitor.reset()
    onSensorDetailsChanged: if (!sensorDetails) monitor.sensors = []

    function supportsMetric(key) {
        if (!showWidget) return false
        switch (key) {
        case "cpu": return config.statusShowCpu
        case "ram": return config.statusShowRam
        case "temp": return config.statusShowTemp
        case "network": return config.statusShowNetSpeed
        default: return false
        }
    }
    function metricTitle(key) {
        switch (key) {
        case "cpu": return translations.i18n("CPU usage")
        case "ram": return translations.i18n("Memory usage")
        case "temp": return translations.i18n("CPU temperature")
        case "network": return translations.i18n("Network traffic")
        default: return ""
        }
    }

    property bool isLight: root.config.themeMode === "light"
    property color foreground: isLight ? "#18181b" : "white"
    readonly property bool showTooltips: root.config.showTooltips !== false

    property color accent: config.accentColor
    readonly property color badgeFill: Qt.rgba(accent.r, accent.g, accent.b, isLight ? 0.14 : 0.22)
    readonly property color activeInk: Qt.tint(foreground, Qt.rgba(accent.r, accent.g, accent.b, 0.35))
    readonly property color mutedInk: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.68)
    readonly property color batteryInk: batteryCharging ? (isLight ? "#047857" : "#6ee7b7")
        : batteryPercent < 20 ? (isLight ? "#b91c1c" : "#fda4af") : foreground

    function tempColor(t) {
        const v = parseInt(t)
        if (isNaN(v)) return root.foreground
        if (v >= 85)  return root.isLight ? "#dc2626" : "#ef4444"
        if (v >= 70)  return root.isLight ? "#ea580c" : "#f97316"
        if (v >= 55)  return root.isLight ? "#ca8a04" : "#eab308"
        return root.isLight ? "#16a34a" : "#4ade80"
    }
    function usageColor(p, hi, mid) {
        if (p >= hi)  return root.isLight ? "#dc2626" : "#ef4444"
        if (p >= mid) return root.isLight ? "#ca8a04" : "#eab308"
        return root.foreground
    }
    function formatSpeed(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps >= 1024)    return Math.round(bps / 1024) + " KB/s"
        if (bps > 0)        return (bps / 1024).toFixed(1) + " KB/s"
        return "0 KB/s"
    }

    // ── Single Unified Polling Engine (shared polling timer) ───
    // Tracked Plasma 6 compatibility dependency (plasma5support executable engine)
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            // A page change during a poll must not discard the other readings.
            if (source.includes("# island_all") && root.needsTelemetry
                    && (source === root.buildPollCmd(false) || source === root.buildPollCmd(true)))
                root.applyTelemetry(data["stdout"] || "")
            disconnectSource(source)
        }
    }

    function applyTelemetry(out) {
        const parts = out.replace(/\n$/, '').split('|||')
        if (showWidget && showGroup3) {
            monitor.sample(parts.length >= 9 ? parts : [], Date.now(), pollSeconds, sensorDetails)
        }
        if (parts.length >= 9) {
            // Keep the SSID last because it may contain separators.
            if (root.config.statusShowNetwork) {
                const ssid = parts.slice(8).join("|||")
                root.wifiSsid      = ssid
                root.wifiConnected = (ssid !== "")
            }

            // 4: Bluetooth
            if (root.config.statusShowBluetooth) {
                root.bluetoothOn = (parts[4].trim() === "1")
            }

            // 5: Volume
            if (root.config.statusShowVolume && !root.audio) {
                const vOut = parts[5]
                root.polledMute = vOut.includes("[MUTED]")
                const m = vOut.match(/Volume:\s*([\d.]+)/)
                root.polledVolume = m ? Math.round(parseFloat(m[1]) * 100) : -1
            }

            // 6 & 7: Battery
            if (root.config.statusShowBattery && !root.nativeBattery) {
                const pct = parseInt(parts[6])
                root.polledBattery = isNaN(pct) ? -1 : pct
                root.polledState = parts[7].trim().toLowerCase()
            }
        }
    }

    function buildPollCmd(detailed = root.sensorDetails) {
        const c = root.config
        const flags = [c.statusShowCpu, c.statusShowRam, c.statusShowTemp, c.statusShowNetSpeed,
                       c.statusShowNetwork, c.statusShowBluetooth, c.statusShowVolume && !root.audio,
                       c.statusShowBattery && !root.nativeBattery, detailed].map(flag => flag === true ? 1 : 0)
        const script = decodeURIComponent(Qt.resolvedUrl("../scripts/status.sh").toString().replace(/^file:\/\//, ""))
        const path = script.replace(/'/g, "'\\''")
        return `bash '${path}' ${flags.join(" ")} 2>/dev/null # island_all`
    }

    readonly property bool canSetVolume: volumePercent >= 0 && (!audio || audio.writable)
    function setVolume(percent) {
        if (!canSetVolume || !Number.isFinite(percent)) return
        const level = Math.max(0, Math.min(100, Math.round(percent)))
        if (audio) audio.setPercent(level)
        else {
            exec.connectSource(`wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ ${level}% 2>/dev/null # slider_${Date.now()}`)
            polledVolume = level
        }
    }
    function toggleMute() {
        if (volumePercent < 0) return
        if (audio) audio.toggleMute()
        else {
            exec.connectSource(`wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle 2>/dev/null # mute_${Date.now()}`)
            polledMute = !polledMute
        }
    }
    function adjustVolume(delta) {
        if (!canSetVolume || !delta) return
        if (audio) {
            if (delta > 0 && volumeMuted) audio.toggleMute()
            setVolume(volumePercent + (delta > 0 ? 5 : -5))
            return
        }
        if (delta > 0) {
            exec.connectSource(`(wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+) >/dev/null 2>&1 &  # vol_${Date.now()}`)
            root.polledVolume = Math.min(100, root.volumePercent + 5)
            root.polledMute = false
        } else if (delta < 0) {
            exec.connectSource(`wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- >/dev/null 2>&1 &  # vol_${Date.now()}`)
            root.polledVolume = Math.max(0, root.volumePercent - 5)
        }
    }

    signal connectivityRequested(string page, Item anchor)
    property string connectionPage: ""
    readonly property ConnectionSession wifiSession: ConnectionSession {
        source: "WifiBackend.qml"
        active: root.connectionPage === "wifi"
        onConfirmed: {
            const current = rows.find(item => item.online)
            root.wifiConnected = !!current
            root.wifiSsid = current?.title ?? ""
        }
    }
    readonly property ConnectionSession bluetoothSession: ConnectionSession {
        source: "BluetoothBackend.qml"
        active: root.connectionPage === "bluetooth"
        onConfirmed: root.bluetoothOn = !!backend?.anyPowered
    }
    function openConnectionSettings(page) {
        if (page === "wifi") exec.connectSource("kcmshell6 kcm_networkmanagement >/dev/null 2>&1 &")
        if (page === "bluetooth") exec.connectSource("kcmshell6 kcm_bluetooth >/dev/null 2>&1 &")
    }

    Timer {
        id: pollTimer
        objectName: "statusPollTimer"
        interval:         root.pollSeconds * 1000
        running:          root.needsTelemetry
        repeat:           true
        triggeredOnStart: true
        onTriggered:      exec.connectSource(root.buildPollCmd())
    }

    component MetricButton: Item {
        id: button
        required property string metric
        default property alias labels: readings.data
        objectName: "metric_" + metric
        implicitWidth: readings.implicitWidth
        implicitHeight: Math.round(26 * root.uiScale)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.supportsMetric(metric)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: root.metricTitle(metric)
        Accessible.onPressAction: open()
        function open() { root.metricRequested(metric, button) }
        Keys.onReturnPressed: open()
        Keys.onEnterPressed: open()
        Keys.onSpacePressed: open()
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: tap; onTapped: button.open() }
        IslandFeedback {
            motion: root.motion
            hovered: hover.hovered || button.activeFocus
            pressed: tap.pressed
            ink: root.foreground
            width: parent.width + Math.round(8 * root.uiScale)
        }
        Row {
            id: readings
            anchors.centerIn: parent
            spacing: Math.round(3 * root.uiScale)
        }
    }

    // ── Layout ────────────────────────────────────────────────────
    Row {
        id: mainRow
        anchors.centerIn: parent
        spacing: Math.round(10 * root.uiScale)

        // ─ Group 1: Connectivity (WiFi Capsule + Bluetooth Icon) ──
        Row {
            spacing: Math.round(6 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showGroup1

            // Wi-Fi Capsule (Icon + SSID with safe internal padding)
            Rectangle {
                id: wifiBadge
                objectName: "wifiBadge"
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: translations.i18n("Wi-Fi")
                Accessible.onPressAction: open()
                function open() { root.connectivityRequested("wifi", wifiBadge) }
                Keys.onReturnPressed: open()
                Keys.onEnterPressed: open()
                Keys.onSpacePressed: open()
                visible:  root.config.statusShowNetwork
                height:   Math.round(26 * root.uiScale)
                width:    wifiInnerRow.implicitWidth + Math.round(20 * root.uiScale)
                radius:   height / 2
                color:    root.wifiConnected
                          ? root.badgeFill
                          : (root.isLight ? Qt.rgba(0, 0, 0, 0.07) : Qt.rgba(1, 1, 1, 0.08))
                border.width: root.wifiConnected ? 0 : 1
                border.color: root.isLight ? Qt.rgba(0, 0, 0, 0.16) : Qt.rgba(1, 1, 1, 0.16)

                Behavior on color { ColorAnimation { duration: root.motion.expand; easing.type: root.motion.easing } }

                IslandFeedback {
                    motion: root.motion
                    hovered: wifiArea.containsMouse || wifiBadge.activeFocus
                    pressed: wifiArea.pressed
                    ink: root.foreground
                }

                Row {
                    id: wifiInnerRow
                    anchors.centerIn: parent
                    spacing: Math.round(6 * root.uiScale)

                    Kirigami.Icon {
                        source: root.wifiConnected
                                ? "network-wireless-connected-100-symbolic"
                                : "network-wireless-disconnected-symbolic"
                        implicitWidth:  Math.round(16 * root.uiScale)
                        implicitHeight: Math.round(16 * root.uiScale)
                        anchors.verticalCenter: parent.verticalCenter
                        isMask: true
                        color: root.wifiConnected
                               ? root.activeInk
                               : (root.mutedInk)
                    }

                    IslandLabel {
                        textFormat:     Text.PlainText
                        text:           root.wifiConnected ? root.wifiSsid : translations.i18n("No Wi-Fi")
                        font.pixelSize: Math.round(11 * root.uiScale)
                        font.weight:    Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                        color:          root.wifiConnected
                                        ? root.activeInk
                                        : (root.isLight ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(1, 1, 1, 0.5))
                        elide:          Text.ElideRight
                        maximumLineCount: 1
                        width:          Math.min(implicitWidth, Math.round(110 * root.uiScale))
                    }
                }

                MouseArea {
                    id: wifiArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        wifiTip.hideToolTip()
                        wifiBadge.open()
                    }

                    PlasmaCore.ToolTipArea {
                        id:           wifiTip
                        anchors.fill: parent
                        visible:      root.showTooltips
                        enabled:      root.showTooltips
                        active:       root.showTooltips
                        interactive:  false
                        location:     Plasmoid.location ?? PlasmaCore.Types.Floating
                        textFormat:   Text.PlainText
                        mainText:     root.wifiConnected
                                      ? translations.i18n("Wi-Fi: %1", root.wifiSsid)
                                      : translations.i18n("Wi-Fi Disconnected")
                        subText:      translations.i18n("Click to view Wi-Fi networks")
                    }
                }
            }

            // Bluetooth Badge (Icon ONLY)
            Rectangle {
                id: btBadge
                objectName: "btBadge"
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: translations.i18n("Bluetooth")
                Accessible.onPressAction: open()
                function open() { root.connectivityRequested("bluetooth", btBadge) }
                Keys.onReturnPressed: open()
                Keys.onEnterPressed: open()
                Keys.onSpacePressed: open()
                visible:  root.config.statusShowBluetooth
                height:   Math.round(26 * root.uiScale)
                width:    height
                radius:   height / 2
                color:    root.bluetoothOn
                          ? root.badgeFill
                          : (root.isLight ? Qt.rgba(0, 0, 0, 0.07) : Qt.rgba(1, 1, 1, 0.08))
                border.width: root.bluetoothOn ? 0 : 1
                border.color: root.isLight ? Qt.rgba(0, 0, 0, 0.16) : Qt.rgba(1, 1, 1, 0.16)

                Behavior on color { ColorAnimation { duration: root.motion.expand; easing.type: root.motion.easing } }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    source: root.bluetoothOn
                            ? "preferences-system-bluetooth-activated-symbolic"
                            : "network-bluetooth-symbolic"
                    implicitWidth:  Math.round(16 * root.uiScale)
                    implicitHeight: Math.round(16 * root.uiScale)
                    isMask: true
                    color: root.bluetoothOn
                           ? root.activeInk
                           : (root.mutedInk)
                }

                IslandFeedback {
                    motion: root.motion
                    hovered: btArea.containsMouse || btBadge.activeFocus
                    pressed: btArea.pressed
                    ink: root.foreground
                }

                MouseArea {
                    id: btArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        btTip.hideToolTip()
                        btBadge.open()
                    }

                    PlasmaCore.ToolTipArea {
                        id:           btTip
                        anchors.fill: parent
                        visible:      root.showTooltips
                        enabled:      root.showTooltips
                        active:       root.showTooltips
                        interactive:  false
                        location:     Plasmoid.location ?? PlasmaCore.Types.Floating
                        textFormat:   Text.PlainText
                        mainText:     root.bluetoothOn ? translations.i18n("Bluetooth: On") : translations.i18n("Bluetooth: Off")
                        subText:      translations.i18n("Click to manage Bluetooth devices")
                    }
                }
            }
        }

        // ─ Divider 1 ─────────────────────────────────────────────
        Rectangle {
            width: 1; height: Math.round(16 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            color: root.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.12)
            visible: root.showGroup1 && root.showGroup2
        }

        // ─ Group 2: System (Battery + Volume) ────────────────────
        Row {
            spacing: Math.round(10 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showGroup2

            // Battery (auto-hides on PC/desktop)
            Item {
                id: batteryButton
                objectName: "batteryButton"
                TapHandler { id: batteryTap; onTapped: root.batteryDetailsRequested(batteryButton) }
                HoverHandler { id: batteryHover; cursorShape: Qt.PointingHandCursor }
                width:  batRow.implicitWidth
                height: Math.round(26 * root.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                visible: root.config.statusShowBattery && root.batteryPercent >= 0

                IslandFeedback {
                    motion: root.motion
                    hovered: batteryHover.hovered
                    pressed: batteryTap.pressed
                    ink: root.foreground
                    width: parent.width + Math.round(8 * root.uiScale)
                }

                Row {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: Math.round(4 * root.uiScale)

                    Kirigami.Icon {
                        source: root.batteryIcon
                        implicitWidth:  Math.round(16 * root.uiScale)
                        implicitHeight: Math.round(16 * root.uiScale)
                        anchors.verticalCenter: parent.verticalCenter
                        isMask: true
                        color: root.batteryInk
                    }

                    IslandLabel {
                        text:           root.batteryPercent + "%"
                        font.pixelSize: Math.round(11 * root.uiScale)
                        font.weight:    Font.Medium
                        font.features:  { "tnum": 1 }
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.batteryInk
                    }
                }

                PlasmaCore.ToolTipArea {
                    anchors.fill: parent
                    visible:      root.showTooltips
                    enabled:      root.showTooltips
                    active:       root.showTooltips
                    interactive:  false
                    location:     Plasmoid.location ?? PlasmaCore.Types.Floating
                    textFormat:   Text.PlainText
                    mainText:     translations.i18n("Battery: %1%", root.batteryPercent)
                    subText:      root.batteryLabel
                }
            }

            // Primary click opens the popup. Middle click is the mute shortcut.
            Item {
                id: volumeButton
                objectName: "volumeButton"
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: translations.i18n("Audio output")
                Accessible.onPressAction: root.volumeDetailsRequested(volumeButton)
                Keys.onReturnPressed: root.volumeDetailsRequested(volumeButton)
                Keys.onEnterPressed: root.volumeDetailsRequested(volumeButton)
                Keys.onSpacePressed: root.volumeDetailsRequested(volumeButton)
                width:  volRow.implicitWidth
                height: Math.round(26 * root.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                visible: root.config.statusShowVolume

                IslandFeedback {
                    motion: root.motion
                    hovered: volArea.containsMouse || volumeButton.activeFocus
                    pressed: volArea.pressed
                    ink: root.foreground
                    width: parent.width + Math.round(8 * root.uiScale)
                }

                Row {
                    id: volRow
                    anchors.centerIn: parent
                    spacing: Math.round(4 * root.uiScale)

                    Kirigami.Icon {
                        source: (root.volumeMuted || root.volumePercent <= 0)
                                ? "audio-volume-muted-symbolic"
                                : (root.volumePercent < 35 ? "audio-volume-low-symbolic"
                                   : (root.volumePercent < 70 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"))
                        implicitWidth:  Math.round(16 * root.uiScale)
                        implicitHeight: Math.round(16 * root.uiScale)
                        anchors.verticalCenter: parent.verticalCenter
                        isMask: true
                        color: root.volumeMuted
                               ? (root.isLight ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.45))
                               : root.foreground
                    }

                    IslandLabel {
                        text:           root.volumePercent < 0 ? "—" : root.volumeMuted ? translations.i18n("Muted") : (root.volumePercent + "%")
                        font.pixelSize: Math.round(11 * root.uiScale)
                        font.weight:    Font.Medium
                        font.features:  { "tnum": 1 }
                        anchors.verticalCenter: parent.verticalCenter
                        color:          root.volumeMuted
                                        ? (root.isLight ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.45))
                                        : root.foreground
                    }
                }

                MouseArea {
                    id: volArea
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onWheel: function(wheel) {
                        wheel.accepted = true
                        root.adjustVolume(wheel.angleDelta.y)
                    }
                    onClicked: mouse => {
                        volTip.hideToolTip()
                        if (mouse.button === Qt.MiddleButton) root.toggleMute()
                        else root.volumeDetailsRequested(volumeButton)
                    }

                    PlasmaCore.ToolTipArea {
                        id:           volTip
                        anchors.fill: parent
                        visible:      root.showTooltips
                        enabled:      root.showTooltips
                        active:       root.showTooltips
                        interactive:  false
                        location:     Plasmoid.location ?? PlasmaCore.Types.Floating
                        textFormat:   Text.PlainText
                        mainText:     root.volumePercent < 0 ? translations.i18n("No audio output") : root.volumeMuted
                                      ? translations.i18n("Volume: Muted")
                                      : translations.i18n("Volume: %1%", root.volumePercent)
                        subText:      translations.i18n("Click for audio settings, middle-click to mute or unmute, scroll to adjust")
                    }
                }
            }
        }

        // ─ Divider 2 ─────────────────────────────────────────────
        Rectangle {
            width: 1; height: Math.round(16 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            color: root.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.12)
            visible: (root.showGroup1 || root.showGroup2) && root.showGroup3
        }

        // ─ Group 3: Hardware Monitor ──────────────────────────────
        Row {
            spacing: Math.round(10 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showGroup3

            // Net Speed (Download Throughput)
            MetricButton {
                metric: "network"

                IslandLabel {
                    text:           "↓"
                    font.pixelSize: Math.round(12 * root.uiScale)
                    font.weight:    Font.Bold
                    anchors.verticalCenter: parent.verticalCenter
                    color:          root.isLight ? Qt.rgba(0, 0, 0, 0.6) : Qt.rgba(1, 1, 1, 0.6)
                }

                IslandLabel {
                    width:          Math.max(Math.round(54 * root.uiScale), implicitWidth)
                    text:           root.netSpeed
                    font.pixelSize: Math.round(11 * root.uiScale)
                    font.weight:    Font.Medium
                    font.features:  { "tnum": 1 }
                    anchors.verticalCenter: parent.verticalCenter
                    color:          root.foreground
                }
            }

            // CPU
            MetricButton {
                metric: "cpu"

                IslandLabel {
                    text: translations.i18n("CPU")
                    font.pixelSize: Math.round(10 * root.uiScale)
                    font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.mutedInk
                }
                IslandLabel {
                    width:               Math.max(Math.round(24 * root.uiScale), implicitWidth)
                    horizontalAlignment: Text.AlignRight
                    text:                root.cpuPercent < 0 ? "—" : root.cpuPercent + "%"
                    font.pixelSize:      Math.round(11 * root.uiScale)
                    font.weight:         Font.Bold
                    font.features:       { "tnum": 1 }
                    anchors.verticalCenter: parent.verticalCenter
                    color:               root.usageColor(root.cpuPercent, 90, 70)
                }
            }

            // Temp
            MetricButton {
                metric: "temp"

                Kirigami.Icon {
                    source: (parseInt(root.cpuTemp) >= 70) ? "temperature-warm-symbolic" : "temperature-normal-symbolic"
                    implicitWidth:  Math.round(15 * root.uiScale)
                    implicitHeight: Math.round(15 * root.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    isMask: true
                    color: root.isLight ? Qt.rgba(0, 0, 0, 0.6) : Qt.rgba(1, 1, 1, 0.55)
                }
                IslandLabel {
                    width:               Math.max(Math.round(22 * root.uiScale), implicitWidth)
                    horizontalAlignment: Text.AlignRight
                    text:                root.cpuTemp !== "--" ? root.cpuTemp + "°" : "--"
                    font.pixelSize:      Math.round(11 * root.uiScale)
                    font.weight:         Font.Bold
                    font.features:       { "tnum": 1 }
                    anchors.verticalCenter: parent.verticalCenter
                    color:               root.tempColor(root.cpuTemp)
                }
            }

            // RAM
            MetricButton {
                metric: "ram"

                IslandLabel {
                    text: translations.i18n("RAM")
                    font.pixelSize: Math.round(10 * root.uiScale)
                    font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.mutedInk
                }
                IslandLabel {
                    width:               Math.max(Math.round(24 * root.uiScale), implicitWidth)
                    horizontalAlignment: Text.AlignRight
                    text:                root.ramPercent < 0 ? "—" : root.ramPercent + "%"
                    font.pixelSize:      Math.round(11 * root.uiScale)
                    font.weight:         Font.Bold
                    font.features:       { "tnum": 1 }
                    anchors.verticalCenter: parent.verticalCenter
                    color:               root.usageColor(root.ramPercent, 90, 75)
                }
            }
        }

        // ─ Divider 3 ─────────────────────────────────────────────
        Rectangle {
            width: 1; height: Math.round(16 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            color: root.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.12)
            visible: root.config.statusShowActions
                     && (root.showGroup1 || root.showGroup2 || root.showGroup3)
        }

        // ─ Group 4: Quick Actions ─────────────────────────────────
        Row {
            id: actionsRow
            readonly property int actSize: Math.round(26 * root.uiScale)
            spacing: Math.round(5 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.config.statusShowActions

            Repeater {
                model: [
                    { icon: "configure-symbolic", tooltip: translations.i18n("System Settings"), cmd: "systemsettings >/dev/null 2>&1 &" },
                    { icon: "edit-find-symbolic", tooltip: translations.i18n("KRunner Search"),  cmd: "krunner >/dev/null 2>&1 &"        }
                ]

                Rectangle {
                    id: actionButton
                    required property var modelData
                    width:  actionsRow.actSize; height: actionsRow.actSize; radius: actionsRow.actSize / 2
                    color: root.isLight ? "#10000000" : "#14ffffff"
                    border.width: 1
                    border.color: root.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.1)
                    IslandFeedback {
                        motion: root.motion
                        hovered: actionArea.containsMouse
                        pressed: actionArea.pressed
                        ink: root.foreground
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        source: actionButton.modelData.icon
                        implicitWidth:  Math.round(15 * root.uiScale)
                        implicitHeight: Math.round(15 * root.uiScale)
                        isMask: true
                        color: root.foreground
                    }

                    MouseArea {
                        id:           actionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked: {
                            actionTip.hideToolTip()
                            exec.connectSource(`${actionButton.modelData.cmd}  # act_${Date.now()}`)
                        }

                        PlasmaCore.ToolTipArea {
                            id:           actionTip
                            anchors.fill: parent
                            visible:      root.showTooltips
                            enabled:      root.showTooltips
                            active:       root.showTooltips
                            interactive:  false
                            location:     Plasmoid.location ?? PlasmaCore.Types.Floating
                            textFormat:   Text.PlainText
                            mainText:     actionButton.modelData.tooltip
                        }
                    }
                }
            }
        }
    }
}
