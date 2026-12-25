pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: view
    objectName: "connectionDetails"
    required property var popup
    readonly property bool wifi: popup.section === "wifi"
    readonly property ConnectionSession session: wifi ? popup.status.wifiSession : popup.status.bluetoothSession
    readonly property var backend: session.backend
    readonly property var strings: popup.strings
    readonly property color ink: popup.ink
    readonly property color accent: popup.accent
    readonly property var adapters: wifi ? [] : backend?.adapters ?? []
    readonly property var connected: session.rows.filter(item => item.online)
    readonly property string notice: {
        if (!backend) return wifi ? strings.i18n("Wi-Fi controls unavailable. The plasma-nm module is required.")
                                  : strings.i18n("Bluetooth controls unavailable. The BluezQt module is required.")
        if (session.busy) {
            switch (session.operation) {
            case "scan": return strings.i18n("Refreshing networks…")
            case "connect": return strings.i18n("Connecting…")
            case "disconnect": return strings.i18n("Disconnecting…")
            default: return strings.i18n("Updating Bluetooth…")
            }
        }
        return session.error || backend.notice
    }
    spacing: 10

    component PillButton: Controls.Button {
        id: button
        property bool selected: false
        horizontalPadding: 11
        implicitHeight: 31
        opacity: enabled ? 1 : 0.55
        Accessible.name: text
        contentItem: DetailCaption {
            text: button.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: view.ink
            opacity: 1
            font.weight: Font.DemiBold
        }
        background: Rectangle {
            radius: height / 2
            color: button.selected || button.hovered
                ? Qt.rgba(view.accent.r, view.accent.g, view.accent.b, button.down ? 0.4 : 0.22)
                : view.popup.subtle
            border.width: button.visualFocus ? 2 : 0
            border.color: view.ink
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Rectangle {
            implicitWidth: 38
            implicitHeight: 38
            radius: 12
            color: Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.17)
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 21
                height: 21
                isMask: true
                color: view.ink
                source: view.wifi ? (view.connected.length ? view.connected[0].icon : "network-wireless-disconnected-symbolic")
                    : "preferences-system-bluetooth-symbolic"
            }
        }
        DetailCaption {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            font.pixelSize: 16
            font.weight: Font.DemiBold
            color: view.ink
            opacity: 1
            text: !view.backend?.available ? view.strings.i18n("Unavailable")
                : view.wifi ? (view.connected[0]?.title || view.strings.i18n("Not connected"))
                : view.backend?.powered ? view.strings.i18n("On") : view.strings.i18n("Off")
        }
        DetailAction {
            objectName: "refreshNetworks"
            visible: view.wifi
            popup: view.popup
            label: view.strings.i18n("Refresh Wi-Fi networks")
            symbol: "view-refresh-symbolic"
            enabled: !!view.backend?.canScan && !view.session.busy
            onClicked: view.session.request("scan")
        }
        PillButton {
            objectName: "bluetoothPower"
            visible: !view.wifi && !!view.backend?.powerAction
            enabled: !view.session.busy
            text: view.backend?.powerAction === "unblock" ? view.strings.i18n("Unblock")
                : view.backend?.powered ? view.strings.i18n("Turn off") : view.strings.i18n("Turn on")
            onClicked: view.session.request(view.backend.powerAction)
        }
    }
    Controls.ComboBox {
        id: picker
        objectName: "adapterPicker"
        implicitHeight: 36
        leftPadding: 12
        rightPadding: 36
        contentItem: DetailCaption {
            color: view.ink
            opacity: 1
            text: picker.displayText
            verticalAlignment: Text.AlignVCenter
        }
        indicator: Kirigami.Icon {
            x: picker.width - 28
            y: (picker.height - height) / 2
            width: 16
            height: 16
            source: "arrow-down-symbolic"
            isMask: true
            color: view.ink
        }
        background: Rectangle {
            color: view.popup.subtle
            radius: 10
            border.width: picker.visualFocus ? 2 : 0
            border.color: view.ink
        }
        visible: view.adapters.length > 1
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        enabled: !view.session.busy
        Accessible.name: view.strings.i18n("Bluetooth adapter")
        model: view.adapters.map(a => (a.name || a.systemName) + " · " + a.address)
        currentIndex: view.adapters.indexOf(view.backend?.adapter)
        onActivated: index => {
            const chosen = view.adapters[index]
            if (chosen && !view.session.busy) {
                view.session.error = ""
                view.backend.selection = chosen.ubi
            }
        }
    }
    DetailCaption {
        objectName: "connectionNotice"
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.Wrap
        color: view.session.error ? (view.popup.settings.isLight ? "#991b1b" : "#fda4af") : view.ink
        text: view.notice
    }
    DetailCaption {
        visible: list.count > 0
        Layout.fillWidth: true
        color: view.ink
        font.weight: Font.DemiBold
        text: view.wifi ? view.strings.i18n("Available networks") : view.strings.i18n("Paired devices")
    }
    ListView {
        id: list
        objectName: "connectionList"
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(260, count * 62)
        visible: count > 0
        clip: true
        model: view.session.rows
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}
        delegate: Item {
            id: entry
            required property var modelData
            readonly property bool pending: view.session.busy && view.session.targetKey === modelData.key
            width: list.width - (list.contentHeight > list.height ? 14 : 0)
            height: 62
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: 12
                color: entry.modelData.online ? Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.13) : view.popup.subtle
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 9
                Kirigami.Icon {
                    implicitWidth: 18
                    implicitHeight: 18
                    source: entry.modelData.icon
                    isMask: true
                    color: view.ink
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 3
                    DetailCaption {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        opacity: 1
                        color: view.ink
                        text: entry.modelData.title
                    }
                    DetailCaption {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        font.pixelSize: 11
                        color: view.ink
                        text: entry.modelData.note
                    }
                }
                PillButton {
                    objectName: "connectionAction"
                    Layout.maximumWidth: 116
                    Layout.minimumWidth: 0
                    visible: entry.modelData.allowed
                    enabled: !view.session.busy && !entry.modelData.changing
                    selected: !entry.modelData.online
                    text: entry.pending ? "…" : entry.modelData.online ? view.strings.i18n("Disconnect") : view.strings.i18n("Connect")
                    Accessible.name: text + " " + entry.modelData.title + " " + entry.modelData.note
                    onClicked: view.session.request(entry.modelData.online ? "disconnect" : "connect", entry.modelData)
                }
            }
        }
    }
    PillButton {
        objectName: "connectionSettings"
        Layout.fillWidth: true
        text: view.wifi ? view.strings.i18n("Network settings") : view.strings.i18n("Bluetooth settings")
        onClicked: {
            view.popup.status.openConnectionSettings(view.wifi ? "wifi" : "bluetooth")
            view.popup.dismiss()
        }
    }
}
