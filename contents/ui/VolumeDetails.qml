pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: view
    objectName: "volumeDetails"
    required property var popup
    readonly property var status: popup.status
    readonly property var audio: status.audio
    readonly property var outputs: audio?.outputs ?? []
    readonly property var strings: popup.strings
    readonly property color ink: popup.ink
    readonly property color accent: popup.accent
    readonly property int level: status.volumePercent
    spacing: 14

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            enabled: view.status.canSetVolume
            onWheel: event => {
                if (event.angleDelta.y !== 0) view.status.adjustVolume(event.angleDelta.y)
            }
        }
        DetailAction {
            objectName: "muteButton"
            popup: view.popup
            enabled: view.level >= 0
            label: view.status.volumeMuted ? view.strings.i18n("Unmute") : view.strings.i18n("Mute")
            symbol: view.status.volumeMuted || view.level <= 0 ? "audio-volume-muted-symbolic"
                : view.level < 35 ? "audio-volume-low-symbolic"
                : view.level < 70 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"
            highlighted: view.status.volumeMuted
            onClicked: view.status.toggleMute()
        }
        Controls.Slider {
            id: slider
            objectName: "volumeSlider"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: 28
            Accessible.name: view.strings.i18n("Volume")
            from: 0
            to: 100
            stepSize: 1
            hoverEnabled: true
            enabled: view.status.canSetVolume
            opacity: !enabled ? 0.35 : view.status.volumeMuted ? 0.6 : 1
            property var dragSink: null
            property bool canceled: false
            Connections {
                target: view.audio
                function onSinkChanged() { if (slider.pressed) slider.canceled = true }
            }
            property bool pendingFallback: false
            Binding {
                target: slider
                property: "value"
                value: Math.max(0, Math.min(100, view.level))
                when: !slider.pressed
                restoreMode: Binding.RestoreNone
            }
            // Only user gestures write. Never send a stale drag to a new output.
            onPressedChanged: {
                if (pressed) {
                    canceled = false
                    dragSink = view.audio?.sink ?? null
                    pendingFallback = false
                } else {
                    if (!canceled && pendingFallback && !view.audio && enabled && view.popup.visible)
                        view.status.setVolume(value)
                    pendingFallback = false
                    dragSink = null
                }
            }
            onMoved: {
                if (pressed && (canceled || dragSink !== (view.audio?.sink ?? null))) return
                if (pressed && !view.audio) pendingFallback = true
                else view.status.setVolume(value)
            }
            background: Rectangle {
                x: slider.leftPadding
                y: (slider.height - height) / 2
                width: slider.availableWidth
                height: 7
                radius: height / 2
                color: Qt.rgba(view.ink.r, view.ink.g, view.ink.b, 0.17)
                Rectangle {
                    anchors.left: slider.mirrored ? undefined : parent.left
                    anchors.right: slider.mirrored ? parent.right : undefined
                    width: parent.width * slider.position
                    height: parent.height
                    radius: parent.radius
                    color: view.accent
                }
            }
            handle: Rectangle {
                implicitWidth: 15
                implicitHeight: 15
                x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                y: (slider.height - height) / 2
                radius: width / 2
                color: view.accent
                border.width: slider.visualFocus ? 2 : 0
                border.color: view.ink
            }
        }
        DetailCaption {
            Layout.preferredWidth: 48
            horizontalAlignment: Text.AlignRight
            color: view.ink
            font.pixelSize: 14
            font.weight: Font.DemiBold
            opacity: 1
            text: view.level < 0 ? "—" : (slider.pressed ? Math.round(slider.value) : view.level) + "%"
        }
    }

    DetailCaption {
        Layout.fillWidth: true
        visible: !view.outputs.length || view.level < 0 || !view.status.canSetVolume
        color: view.ink
        wrapMode: Text.Wrap
        text: view.level < 0 ? view.strings.i18n("No active audio output")
            : !view.status.canSetVolume ? view.strings.i18n("This output has a fixed volume")
            : view.strings.i18n("Output selection unavailable")
    }

    ListView {
        id: devices
        objectName: "outputList"
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(208, count * 52)
        visible: count > 0
        clip: true
        model: view.outputs
        currentIndex: view.outputs.indexOf(view.audio?.sink)
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}
        delegate: Controls.ItemDelegate {
            id: output
            required property var modelData
            required property int index
            objectName: "output" + index
            readonly property bool chosen: modelData === view.audio?.sink
            width: devices.width
            height: 52
            horizontalPadding: 12
            text: modelData?.description || modelData?.name || view.strings.i18n("Audio output")
            Accessible.name: text
            Accessible.selected: chosen
            onClicked: view.audio?.select(modelData)
            contentItem: RowLayout {
                spacing: 10
                Kirigami.Icon {
                    implicitWidth: 19
                    implicitHeight: 19
                    source: output.modelData?.formFactor === "headphones" ? "audio-headphones-symbolic" : "audio-speakers-symbolic"
                    isMask: true
                    color: view.ink
                }
                DetailCaption {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    color: view.ink
                    opacity: output.chosen ? 1 : 0.85
                    text: output.text
                    font.pixelSize: 13
                    font.weight: output.chosen ? Font.DemiBold : Font.Normal
                }
                Kirigami.Icon {
                    visible: output.chosen
                    implicitWidth: 18
                    implicitHeight: 18
                    source: "emblem-ok-symbolic"
                    color: view.accent
                    isMask: true
                }
            }
            background: Item {
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 11
                    color: output.chosen ? Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.18)
                        : output.hovered && view.popup.motion.hoverEffects ? view.popup.subtle : "transparent"
                    border.color: view.ink
                    border.width: output.visualFocus ? 2 : 0
                }
            }
        }
    }
}
