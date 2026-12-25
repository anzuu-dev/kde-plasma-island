pragma ComponentBehavior: Bound
import QtQuick
import org.kde.bluezqt 1.0 as Bluez
import "../config" as IslandConfig

QtObject {
    id: bt
    readonly property IslandConfig.Translations strings: IslandConfig.Translations {}
    property var manager: Bluez.Manager
    readonly property var adapters: Array.from(manager.adapters)
    property string selection: ""
    readonly property var adapter: adapters.find(a => a?.ubi === selection) ?? adapters[0] ?? null
    readonly property string adapterId: adapter?.ubi ?? ""
    readonly property bool available: manager.operational && (!!adapter || blocked)
    readonly property bool hardBlocked: manager.rfkill?.state === Bluez.Rfkill.HardBlocked
    readonly property bool blocked: hardBlocked || manager.bluetoothBlocked
    readonly property bool powered: available && !blocked && !!adapter?.powered
    readonly property bool anyPowered: !blocked && adapters.some(a => !!a?.powered)
    readonly property bool canScan: false
    readonly property string powerAction: !available || hardBlocked ? ""
        : blocked ? "unblock" : powered ? "off" : "on"
    readonly property string notice: !manager.operational ? strings.i18n("Bluetooth service unavailable")
        : hardBlocked ? strings.i18n("Bluetooth is blocked by a hardware switch")
        : blocked ? strings.i18n("Bluetooth is blocked")
        : !adapter ? strings.i18n("No Bluetooth adapter found")
        : !powered ? strings.i18n("Bluetooth is off")
        : !rows.length ? strings.i18n("No paired devices. Pair a device in settings.") : ""
    readonly property var rows: {
        if (!powered) return []
        const paired = Array.from(adapter.devices).filter(d => d?.paired)
        return paired.map(device => ({
            key: device.ubi,
            title: device.friendlyName || device.name || device.address,
            icon: /^[a-zA-Z0-9_-]+$/.test(device.icon || "") ? device.icon : "preferences-system-bluetooth-symbolic",
            online: device.connected,
            changing: false,
            allowed: !device.blocked,
            note: device.blocked ? strings.i18n("Blocked")
                : device.connected ? strings.i18n("Connected") : strings.i18n("Paired"),
            device
        })).sort((a,b) => Number(b.online) - Number(a.online))
    }
    signal result(int ticket, bool success)
    property var pendingCall: null
    property int pendingTicket: 0
    readonly property Connections completion: Connections {
        target: bt.pendingCall
        function onFinished(call) { bt.complete(call) }
    }
    function complete(call) {
        if (!call || call !== pendingCall) return
        pendingCall = null
        result(pendingTicket, call.error === Bluez.PendingCall.NoError)
    }
    function run(action, row, ticket) {
        if (action === "unblock") manager.bluetoothBlocked = false
        else if (action === "on" || action === "off") adapter.powered = action === "on"
        else {
            pendingTicket = ticket
            pendingCall = action === "connect" ? row.device.connectToDevice() : row.device.disconnectFromDevice()
            if (!pendingCall) result(ticket, false)
            else if (pendingCall.isFinished) complete(pendingCall)
        }
    }
}
