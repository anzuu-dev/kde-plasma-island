pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: view
    objectName: "batteryDetails"
    required property var popup
    readonly property var translations: popup.strings
    spacing: 14
    readonly property string estimate: view.popup.remainingText(view.popup.remainingMs, view.popup.status.batteryState)

    DetailSummary {
        popup: view.popup
        symbol: view.popup.status.batteryIcon
        iconColor: view.popup.status.batteryInk
        title: view.popup.status.batteryPercent + "%"
        subtitle: view.popup.status.batteryLabel + (view.estimate ? " · " + view.estimate : "")
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16
        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: 20
                Rectangle {
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: 14
                    radius: 3
                    color: view.popup.subtle
                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: parent.width * Math.max(0, Math.min(1, view.popup.status.batteryPercent / 5 - parent.index))
                        color: view.popup.accent
                        Behavior on width {
                            NumberAnimation { duration: view.popup.motion.standard; easing.type: view.popup.motion.easing }
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            DetailCaption {
                color: view.popup.ink
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: view.translations.i18n("Widget power saving")
            }
            DetailCaption {
                color: view.popup.ink
                font.weight: Font.DemiBold
                opacity: 1
                text: view.popup.motion.powerSaving ? view.translations.i18n("On") : view.translations.i18n("Off")
            }
        }
    }
}
