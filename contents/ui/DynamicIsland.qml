import QtQuick
import org.kde.kirigami as Kirigami
import "../config" as IslandConfig

Item {
    id: island
    required property IslandMotion motion
    required property var settings
    required property int volume
    required property bool muted
    required property int batteryPercent
    // -1 means unavailable, 0 means unplugged, 1 means external power.
    required property int power
    property bool blocked: false
    property bool nativeVolume: false
    property bool nativePower: false
    readonly property var config: settings.config
    readonly property real uiScale: settings.cfgScale
    readonly property bool monitoring: (config.dynamicIsland ?? true) && config.showStatusWidget
    readonly property bool watchVolume: monitoring && config.statusShowVolume && (config.volumeIndicator ?? true)
    readonly property bool watchPower: monitoring && config.statusShowBattery && (config.chargingIndicator ?? true)
    readonly property bool active: timeout.running
    property string activity: ""
    readonly property bool showingVolume: activity === "volume"
    readonly property color ink: settings.fgColor
    readonly property color tint: power === 1 ? (settings.isLight ? "#047857" : "#6ee7b7") : ink
    readonly property string batteryIcon: {
        const level = Math.round(Math.max(0, Math.min(100, batteryPercent)) / 10) * 10
        return "battery-" + String(level).padStart(3, "0") + (power === 1 ? "-charging" : "") + "-symbolic"
    }
    IslandConfig.Translations { id: translations }

    // Coalesce the fields of a status update. The first valid sample after
    // startup, a settings change or a device reconnect is only a baseline.
    property int lastVolume: -1
    property bool lastMuted: false
    property int lastPower: -1
    onVolumeChanged: Qt.callLater(sample)
    onMutedChanged: Qt.callLater(sample)
    onPowerChanged: Qt.callLater(sample)
    onNativeVolumeChanged: { lastVolume = -1; Qt.callLater(sample) }
    onNativePowerChanged: { lastPower = -1; Qt.callLater(sample) }
    onWatchVolumeChanged: { lastVolume = -1; Qt.callLater(sample) }
    onWatchPowerChanged: { lastPower = -1; Qt.callLater(sample) }
    onBlockedChanged: if (blocked) dismiss()
    Component.onCompleted: Qt.callLater(sample)

    function sample() {
        const v = watchVolume ? volume : -1
        const p = watchPower ? power : -1
        const volumeEvent = v >= 0 && lastVolume >= 0 && (v !== lastVolume || muted !== lastMuted)
        const powerEvent = p >= 0 && lastPower >= 0 && p !== lastPower
        lastVolume = v
        lastMuted = muted
        lastPower = p
        if (blocked || (showingVolume ? v < 0 : p < 0)) dismiss()
        if (blocked || !(volumeEvent || powerEvent)) return
        activity = volumeEvent ? "volume" : "power"
        timeout.restart()
    }

    function dismiss() { timeout.stop() }

    Timer {
        id: timeout
        interval: 1000 * Math.max(1, Math.min(8, island.config.indicatorSeconds ?? 2)) + island.motion.expand
    }

    implicitWidth: Math.max(Math.round(246 * uiScale), Math.max(row.implicitWidth, powerRow.implicitWidth) + Math.round(32 * uiScale))
    implicitHeight: Math.round(34 * uiScale)
    property real progress: active ? 1 : 0
    Behavior on progress {
        NumberAnimation { duration: island.motion.expand; easing.type: island.motion.easing }
    }
    opacity: Math.max(0, (progress - 0.35) / 0.65)
    visible: opacity > 0
    property real blend: showingVolume ? 1 : 0
    Behavior on blend {
        NumberAnimation { duration: island.motion.quick; easing.type: island.motion.easing }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(12 * island.uiScale)
        opacity: island.blend
        scale: 0.92 + 0.08 * island.opacity * island.blend
        Kirigami.Icon {
            source: island.muted || island.volume <= 0 ? "audio-volume-muted-symbolic"
                : island.volume < 35 ? "audio-volume-low-symbolic"
                : island.volume < 70 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"
            width: Math.round(20 * island.uiScale)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            isMask: true
            color: island.ink
        }
        Rectangle {
            width: Math.round(126 * island.uiScale)
            height: Math.round(6 * island.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            radius: height / 2
            color: Qt.rgba(island.ink.r, island.ink.g, island.ink.b, 0.18)
            Rectangle {
                height: parent.height
                radius: parent.radius
                width: parent.width * Math.min(1, Math.max(0, island.volume / 100))
                color: island.settings.accent
                opacity: island.muted ? 0.35 : 1
                Behavior on width {
                    NumberAnimation { duration: island.motion.quick; easing.type: island.motion.easing }
                }
            }
        }
        IslandLabel {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(46 * island.uiScale)
            horizontalAlignment: Text.AlignRight
            text: island.muted ? translations.i18n("Muted") : Math.max(0, island.volume) + "%"
            elide: Text.ElideRight
            font.pixelSize: Math.round(13 * island.uiScale)
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            color: island.ink
        }
    }

    Row {
        id: powerRow
        anchors.centerIn: parent
        spacing: Math.round(10 * island.uiScale)
        scale: 0.92 + 0.08 * island.opacity * (1 - island.blend)
        opacity: 1 - island.blend
        Kirigami.Icon {
            source: island.batteryIcon
            width: Math.round(22 * island.uiScale)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            isMask: true
            color: island.tint
        }
        IslandLabel {
            anchors.verticalCenter: parent.verticalCenter
            text: island.power === 1 ? translations.i18n("Plugged in") : translations.i18n("On battery")
            font.pixelSize: Math.round(13 * island.uiScale)
            font.weight: Font.DemiBold
            color: island.ink
        }
        IslandLabel {
            anchors.verticalCenter: parent.verticalCenter
            visible: island.batteryPercent >= 0
            text: island.batteryPercent + "%"
            font.pixelSize: Math.round(13 * island.uiScale)
            font.weight: Font.Bold
            color: island.tint
        }
    }
}
