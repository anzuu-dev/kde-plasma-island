pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "../config" as IslandConfig

ColumnLayout {
    id: timeline
    required property MediaWidget media
    required property bool expanded
    visible: expanded && media.duration > 0
    spacing: 0
    IslandConfig.Translations { id: translations }

    function formatTime(seconds) {
        const total = Math.floor(Math.max(0, seconds))
        const h = Math.floor(total / 3600)
        const m = String(Math.floor(total / 60) % 60)
        return (h ? h + ":" + m.padStart(2, "0") : m) + ":" + String(total % 60).padStart(2, "0")
    }

    // MPRIS does not emit position updates continuously. Only query an open player.
    function refresh() {
        if (expanded && media.duration > 0 && !slider.pressed) media.backend?.currentPlayer?.updatePosition()
    }
    onExpandedChanged: Qt.callLater(refresh)
    Connections {
        target: timeline.media
        function onTrackKeyChanged() { Qt.callLater(timeline.refresh) }
        function onPlayingChanged() { Qt.callLater(timeline.refresh) }
    }
    Timer {
        interval: 1000
        running: timeline.visible && timeline.media.playing && !!timeline.media.backend && !slider.pressed
        repeat: true
        onTriggered: timeline.refresh()
    }

    Controls.Slider {
        id: slider
        objectName: "mediaSeek"
        Layout.fillWidth: true
        implicitHeight: 24
        from: 0
        to: 1
        enabled: timeline.media.seekable
        Accessible.name: translations.i18n("Playback position")
        property string dragTrack: ""
        property var dragPlayer: null
        property bool dragging: false
        Binding {
            target: slider
            property: "value"
            value: timeline.media.duration > 0 ? timeline.media.elapsed / timeline.media.duration : 0
            when: !slider.dragging
            restoreMode: Binding.RestoreNone
        }

        onPressedChanged: {
            if (pressed) {
                dragTrack = timeline.media.trackKey
                dragPlayer = timeline.media.backend?.currentPlayer ?? null
                dragging = true
            } else if (dragging) {
                if (timeline.expanded && enabled && dragTrack === timeline.media.trackKey
                        && dragPlayer === (timeline.media.backend?.currentPlayer ?? null))
                    timeline.media.seek(value * timeline.media.duration)
                dragging = false
            }
        }
        onMoved: if (!pressed && !dragging) timeline.media.seek(value * timeline.media.duration)
        background: Rectangle {
            x: slider.leftPadding
            y: (slider.height - height) / 2
            width: slider.availableWidth
            height: 5
            radius: height / 2
            color: Qt.rgba(timeline.media.foreground.r, timeline.media.foreground.g, timeline.media.foreground.b, 0.16)
            Rectangle {
                width: parent.width * slider.position
                height: parent.height
                radius: parent.radius
                color: timeline.media.accent
            }
        }
        handle: Rectangle {
            implicitWidth: 12
            implicitHeight: 12
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: (slider.height - height) / 2
            radius: width / 2
            visible: slider.enabled
            color: timeline.media.accent
            scale: slider.pressed || (timeline.media.motion.hoverEffects && slider.hovered) ? 1.2 : 1
            Behavior on scale {
                NumberAnimation { duration: timeline.media.motion.quick; easing.type: timeline.media.motion.easing }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        component Timestamp: Text {
            color: timeline.media.foreground
            opacity: 0.76
            font.pixelSize: 11
            font.features: { "tnum": 1 }
        }
        Timestamp { text: timeline.formatTime(slider.dragging ? slider.value * timeline.media.duration : timeline.media.elapsed) }
        Item { Layout.fillWidth: true }
        Timestamp { text: timeline.formatTime(timeline.media.duration) }
    }
}
