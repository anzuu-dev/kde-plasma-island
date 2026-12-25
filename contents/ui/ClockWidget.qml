// ClockWidget.qml — Plasma Island for KDE Plasma 6
// Anti-Jitter: Uses OpenType Tabular Numbers (tnum) + TextMetrics-measured fixed width
import QtQuick
import "../config" as IslandConfig
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: root
    required property var config
    signal detailsRequested()
    IslandConfig.Translations { id: translations }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: translations.i18n("Open calendar")
    Accessible.onPressAction: detailsRequested()
    Keys.onReturnPressed: detailsRequested()
    Keys.onEnterPressed: detailsRequested()
    Keys.onSpacePressed: detailsRequested()
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 10
        color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b,
            click.pressed ? 0.18 : click.containsMouse && (root.config.hoverEffects ?? true) ? 0.1 : 0)
        border.color: root.foreground
        border.width: root.activeFocus ? 1 : 0
    }
    MouseArea {
        id: click
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            tip.hideToolTip()
            root.detailsRequested()
        }
        PlasmaCore.ToolTipArea {
            id: tip
            anchors.fill: parent
            active: root.config.showTooltips !== false
            location: Plasmoid.location ?? PlasmaCore.Types.Floating
            mainText: translations.i18n("Open calendar")
            interactive: false
        }
    }

    readonly property bool use24h:      root.config.clockUse24h
    readonly property bool showSeconds: root.config.clockShowSeconds
    property bool isLight: root.config.themeMode === "light"
    property color foreground: isLight ? "#18181b" : "white"
    property real uiScale: 1.0

    TextMetrics {
        id: timeMetrics
        font: timeLabel.font
        text: root.showSeconds ? (root.use24h ? "88:88:88" : "88:88:88 PM") : (root.use24h ? "88:88" : "88:88 PM")
    }

    // Dynamic safe width based on widest tabular string and date text prevents both jitter and clipping
    implicitWidth:  Math.ceil(Math.max(timeMetrics.advanceWidth, dateLabel.contentWidth) + Math.round(4 * uiScale))
    implicitHeight: Math.max(col.implicitHeight, Math.round(34 * uiScale))

    property date now: new Date()

    function formatTime(now) {
        let h     = now.getHours()
        const m   = String(now.getMinutes()).padStart(2, '0')
        const s   = String(now.getSeconds()).padStart(2, '0')
        let sfx   = ''
        if (!use24h) {
            sfx = h >= 12 ? ' PM' : ' AM'
            h   = h % 12 || 12
        }
        const hs = String(h).padStart(2, '0')
        return showSeconds ? `${hs}:${m}:${s}${sfx}` : `${hs}:${m}${sfx}`
    }

    function formatDate(now) {
        // Locale-aware short date (e.g. "Wed, 25 Nov")
        return Qt.formatDate(now, "ddd, d MMM")
    }

    // Re-align each tick to wall time so delayed frames never accumulate drift.
    function refresh() {
        clockTimer.stop()
        if (!visible) return
        const current = new Date()
        now = current
        const period = showSeconds ? 1000 : 60000
        clockTimer.interval = period - current.getTime() % period + 5
        clockTimer.start()
    }

    Component.onCompleted: refresh()
    onVisibleChanged: refresh()
    onShowSecondsChanged: refresh()
    Timer {
        id: clockTimer
        objectName: "clockTimer"
        onTriggered: root.refresh()
    }

    Column {
        id: col
        anchors.centerIn: parent
        width: parent.width
        spacing: 0

        IslandLabel {
            id:                  timeLabel
            width:               parent.width
            text:                root.formatTime(root.now)
            font.pixelSize:      Math.round(15 * root.uiScale)
            font.weight:         Font.Bold
            // OpenType Tabular Numbers: all digits 0-9 share exact same width
            font.features:       { "tnum": 1 }
            horizontalAlignment: Text.AlignHCenter
            color:               root.foreground
        }

        IslandLabel {
            id:                  dateLabel
            width:               parent.width
            text:                root.formatDate(root.now)
            font.pixelSize:      Math.round(10 * root.uiScale)
            font.weight:         Font.Normal
            horizontalAlignment: Text.AlignHCenter
            color:               root.foreground
            opacity:             0.72
            font.letterSpacing:  0.2 * root.uiScale
        }
    }
}
