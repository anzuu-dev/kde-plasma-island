pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

RowLayout {
    id: summary
    required property var popup
    required property string title
    required property string subtitle
    required property string symbol
    property color iconColor: popup.ink
    property bool album: false
    Layout.fillWidth: true
    spacing: 14

    Rectangle {
        Layout.preferredWidth: summary.album ? 68 : 60
        Layout.preferredHeight: Layout.preferredWidth
        color: summary.popup.subtle
        radius: 15
        Loader {
            id: cover
            active: summary.album
            anchors.fill: parent
            sourceComponent: MediaArtwork {
                url: summary.popup.media.albumArt
                radius: 15
                motion: summary.popup.motion
            }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 34
            height: 34
            visible: !(cover.item as MediaArtwork)?.ready
            source: summary.symbol
            isMask: true
            color: summary.iconColor
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 3
        DetailCaption {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: summary.popup.ink
            opacity: 1
            font.pixelSize: summary.album ? 18 : 27
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
            maximumLineCount: 2
            text: summary.title
        }
        DetailCaption {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: summary.popup.ink
            font.pixelSize: 13
            text: summary.subtitle
        }
    }
}
