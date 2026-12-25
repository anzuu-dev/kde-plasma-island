pragma ComponentBehavior: Bound
import QtQuick
import "../config" as IslandConfig
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmaCore.Dialog {
    id: dialog
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }
    required property ClockWidget clock
    required property MediaWidget media
    required property WeatherWidget weather
    required property StatusWidget status
    required property IslandSurface pillSurface
    required property var settings
    required property IslandMotion motion
    // Incremented on every accepted tap, including a reopen during dismissal.
    property int requestId: 0
    property string section: ""
    readonly property bool isMetric: ["cpu", "ram", "temp", "network"].includes(section)
    readonly property bool isMedia: section === "media"
    readonly property bool isWeather: section === "weather"
    readonly property bool available: canOpen(section)
    function canOpen(name) {
        switch (name) {
        case "wifi": return status.showWidget && status.config.statusShowNetwork
        case "bluetooth": return status.showWidget && status.config.statusShowBluetooth
        case "calendar": return clock.visible
        case "volume": return status.showWidget && status.config.statusShowVolume
        case "media": return media.shouldShow
        case "weather": return weather.showWidget
        case "battery": return status.showWidget && settings.config.statusShowBattery && status.batteryPercent >= 0
        default: return status.supportsMetric(name)
        }
    }
    readonly property bool isBattery: section === "battery"
    readonly property color ink: settings.fgColor
    readonly property color accent: isMedia ? media.accent
        : isBattery && (status.batteryCharging || status.batteryPercent < 20) ? status.batteryInk : settings.accent
    readonly property color subtle: Qt.rgba(ink.r, ink.g, ink.b, 0.065)
    readonly property string sourceName: media.backend?.currentPlayer?.identity || media.activePlayer
    readonly property real remainingMs: status.nativeBattery?.smoothedRemainingMsec
        || status.nativeBattery?.remainingMsec || 0
    property bool dismissing: false
    property real progress: 0

    function remainingText(ms, state) {
        if (!Number.isFinite(ms) || ms <= 0 || (state !== "charging" && state !== "discharging")) return ""
        const minutes = Math.max(1, Math.round(ms / 60000))
        const time = minutes < 60 ? translations.i18n("%1 min", minutes)
            : translations.i18n("%1 h %2 min", Math.floor(minutes / 60), minutes % 60)
        return state === "charging" ? translations.i18n("Full in about %1", time)
            : translations.i18n("About %1 left", time)
    }

    type: PlasmaCore.Dialog.AppletPopup
    location: Plasmoid.location ?? PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Dialog.NoBackground
    hideOnWindowDeactivate: true
    visible: false
    // Avoid changing section from inside its own availability binding.
    onAvailableChanged: if (!available && visible) Qt.callLater(closeUnavailable)
    function closeUnavailable() {
        if (!available) visible = false
    }

    // Plasma may hide the window directly on focus loss. Cancel any pending
    // close so it cannot dismiss a newly opened section.
    onVisibleChanged: {
        if (!visible) {
            transition.stop()
            dismissing = false
            progress = 0
            section = ""
            visualParent = null
        }
    }

    function dismiss() {
        if (!visible || dismissing) return
        transition.stop()
        if (!motion.popupTransitions || progress <= 0) {
            visible = false
            return
        }
        dismissing = true
        transition.start()
    }

    function toggle(name, anchor) {
        if (!anchor || !canOpen(name)) return
        requestId++
        if (visible && section === name && !dismissing) {
            dismiss()
            return
        }
        transition.stop()
        dismissing = false
        section = name
        visualParent = anchor
        progress = motion.popupTransitions ? (visible ? 0.6 : 0) : 1
        visible = true
        if (section === "calendar" && content.item) (content.item as Item).forceActiveFocus()
        else card.forceActiveFocus()
        if (motion.popupTransitions) transition.start()
    }

    mainItem: Item {
        id: card
        readonly property bool bottomEdge: dialog.location === PlasmaCore.Types.BottomEdge
        readonly property int edgeGap: 14
        width: 348
        height: body.implicitHeight + 32 + edgeGap
        opacity: dialog.progress
        scale: 0.92 + 0.08 * dialog.progress
        transformOrigin: bottomEdge ? Item.Bottom : Item.Top
        Behavior on height {
            enabled: dialog.visible && !dialog.dismissing && dialog.motion.popupTransitions && card.height > 32 + card.edgeGap
            NumberAnimation { duration: dialog.motion.standard; easing.type: dialog.motion.easing }
        }
        // Only the background inherits panel transparency. Controls stay legible.
        IslandSurface {
            objectName: "detailsSurface"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: card.bottomEdge ? 0 : card.edgeGap
            anchors.bottomMargin: card.bottomEdge ? card.edgeGap : 0
            baseColor: dialog.pillSurface.baseColor
            light: dialog.pillSurface.light
            shading: dialog.pillSurface.shading
            outline: dialog.pillSurface.outline
            shadow: dialog.pillSurface.shadow
            radius: dialog.pillSurface.radius
            opacity: dialog.pillSurface.opacity
        }

        Keys.onEscapePressed: dialog.dismiss()

        NumberAnimation {
            id: transition
            target: dialog
            property: "progress"
            to: dialog.dismissing ? 0 : 1
            duration: dialog.dismissing ? dialog.motion.quick : dialog.motion.standard
            easing.type: dialog.motion.easing
            onFinished: if (dialog.dismissing) dialog.visible = false
        }

        ColumnLayout {
            id: body
            anchors.centerIn: parent
            anchors.verticalCenterOffset: (card.bottomEdge ? -card.edgeGap / 2 : card.edgeGap / 2)
                + (1 - dialog.progress) * (card.bottomEdge ? 8 : -8)
            enabled: !dialog.dismissing
            width: parent.width - 36
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    implicitWidth: 8
                    implicitHeight: 8
                    radius: 4
                    color: dialog.accent
                }
                DetailCaption {
                    color: dialog.ink
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.weight: Font.DemiBold
                    opacity: 0.88
                    text: dialog.isMedia ? dialog.sourceName || translations.i18n("Media player")
                        : dialog.isWeather ? dialog.weather.city || dialog.weather.locationLabel
                        : dialog.section === "calendar" ? ((content.item as CalendarDetails)?.heading ?? "")
                        : dialog.section === "volume" ? translations.i18n("Audio output")
                        : dialog.section === "wifi" ? translations.i18n("Wi-Fi")
                        : dialog.section === "bluetooth" ? translations.i18n("Bluetooth")
                        : dialog.isMetric ? dialog.status.metricTitle(dialog.section)
                        : translations.i18n("Battery")
                }
                DetailCaption {
                    color: dialog.ink
                    visible: dialog.isMedia && dialog.media.hasMedia
                    text: dialog.media.playing ? translations.i18n("Playing") : translations.i18n("Paused")
                }
                DetailAction {
                    popup: dialog
                    objectName: "refreshWeather"
                    visible: dialog.isWeather
                    small: true
                    label: translations.i18n("Refresh weather")
                    symbol: "view-refresh-symbolic"
                    enabled: !dialog.weather.loading
                    onClicked: dialog.weather.fetchWeather()
                }
                DetailAction {
                    popup: dialog
                    objectName: "closeDetails"
                    small: true
                    label: translations.i18n("Close")
                    symbol: "window-close-symbolic"
                    onClicked: dialog.dismiss()
                }
            }

            Loader {
                id: content
                objectName: "detailLoader"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                opacity: status === Loader.Ready ? 1 : 0
                Behavior on opacity {
                    enabled: dialog.motion.popupTransitions
                    NumberAnimation { duration: dialog.motion.quick; easing.type: dialog.motion.easing }
                }
                sourceComponent: dialog.isMedia ? mediaPage : dialog.isWeather ? weatherPage
                    : dialog.isBattery ? batteryPage : dialog.section === "calendar" ? calendarPage
                    : dialog.section === "volume" ? volumePage : dialog.isMetric ? systemPage
                    : dialog.section === "wifi" || dialog.section === "bluetooth" ? connectionsPage : null
            }
            Component { id: connectionsPage; ConnectionDetails { popup: dialog } }
            Component { id: systemPage; SystemDetails { popup: dialog } }
            Component { id: calendarPage; CalendarDetails { popup: dialog } }
            Component { id: volumePage; VolumeDetails { popup: dialog } }
            Component { id: mediaPage; MediaDetails { popup: dialog } }
            Component { id: weatherPage; WeatherDetails { popup: dialog } }
            Component { id: batteryPage; BatteryDetails { popup: dialog } }
        }
    }
}
