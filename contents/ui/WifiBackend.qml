pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.networkmanagement as NM
import org.kde.plasma.plasma5support as P5Support
import "../config" as IslandConfig

QtObject {
    id: wifi
    readonly property IslandConfig.Translations strings: IslandConfig.Translations {}
    readonly property NM.AvailableDevices devices: NM.AvailableDevices {}
    readonly property NM.EnabledConnections radio: NM.EnabledConnections {}
    readonly property bool available: devices.wirelessDeviceAvailable
    readonly property bool powered: available && radio.networkingEnabled && radio.wirelessEnabled && !blocked
    readonly property bool blocked: !radio.wirelessHwEnabled
    readonly property string adapterId: ""
    readonly property string powerAction: ""
    property bool checkedTools: false
    property bool hasBus: false
    property bool hasScan: false
    readonly property bool canScan: powered && hasScan
    readonly property string notice: !available ? strings.i18n("No Wi-Fi adapter or NetworkManager service")
        : blocked ? strings.i18n("Wi-Fi is blocked by a hardware switch")
        : !powered ? strings.i18n("Wi-Fi is off. Enable it in settings.")
        : !checkedTools ? strings.i18n("Checking Wi-Fi controls…")
        : !hasBus ? strings.i18n("Connection controls require busctl.")
        : !hasScan ? strings.i18n("Refresh requires nmcli.")
        : !rows.length ? strings.i18n("No networks in the cache. Try Refresh.") : ""
    signal result(int ticket, bool success)

    // NetworkModel observes NetworkManager's cache. Only the refresh button scans.
    property var entries: []
    readonly property Instantiator networks: Instantiator {
        model: NM.NetworkModel {}
        delegate: QtObject {
            required property var model
            readonly property var record: model.Type === NM.Enums.Wireless && model.DevicePath
                ? wifi.describe(model) : null
        }
        onObjectAdded: (index, object) => wifi.entries = wifi.entries.concat([object])
        onObjectRemoved: (index, object) => wifi.entries = wifi.entries.filter(item => item !== object)
    }
    readonly property var rows: {
        if (!powered) return []
        return sortedRows(entries.map(item => item?.record).filter(Boolean))
    }
    function sortedRows(list) {
        const counts = new Map()
        for (const item of list) counts.set(item.title, (counts.get(item.title) ?? 0) + 1)
        for (let i = 0; i < list.length; i++) {
            const item = list[i]
            if (counts.get(item.title) > 1) {
                const profile = item.saved ? item.profile.split("/").pop() + "/" : ""
                const id = profile + item.ap.split("/").pop()
                list[i] = Object.assign({}, item, {note: item.deviceName + " #" + id + " · " + item.note})
            }
        }
        return list.sort((a,b) => Number(b.online) - Number(a.online) || Number(b.saved) - Number(a.saved)
                         || b.strength - a.strength)
    }

    function describe(model) {
        const profile = model.ConnectionPath || ""
        const device = model.DevicePath || ""
        const ap = model.SpecificPath || ""
        const online = model.ConnectionState === NM.Enums.Activated
        const changing = model.ConnectionState === NM.Enums.Activating || model.ConnectionState === NM.Enums.Deactivating
        const saved = /^\/org\/freedesktop\/NetworkManager\/Settings\/\d+$/.test(profile)
        const hasAp = /^\/org\/freedesktop\/NetworkManager\/AccessPoint\/\d+$/.test(ap)
        const title = model.Ssid || strings.i18n("Hidden network")
        const strength = Math.max(0, Math.min(100, Number(model.Signal) || 0))
        const label = online ? strings.i18n("Connected")
            : model.ConnectionState === NM.Enums.Deactivating ? strings.i18n("Disconnecting…")
            : changing ? strings.i18n("Connecting…")
            : saved ? strings.i18n("Saved") : strings.i18n("Not saved")
        return {profile, device, ap, online, changing, saved, title, strength,
            key: [device, profile, ap].join(":"),
            deviceName: model.DeviceName || device.split("/").pop(),
            icon: "network-wireless-connected-" + (Math.max(1, Math.ceil(strength / 25)) * 25) + "-symbolic",
            note: strength + "% · " + label + (saved && model.Name && model.Name !== title ? " · " + model.Name : ""),
            allowed: hasBus && saved && /^\/org\/freedesktop\/NetworkManager\/Devices\/\d+$/.test(device)
                     && (online || (hasAp && model.ConnectionState === NM.Enums.Deactivated))}
    }

    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../scripts/wifi.sh").toString()
        .replace(/^file:\/\//, "")).replace(/'/g, "'\\''")
    readonly property P5Support.DataSource commands: P5Support.DataSource {
        engine: "executable"
        connectedSources: []
        Component.onCompleted: connectSource("command -v busctl >/dev/null && echo bus; command -v nmcli >/dev/null && echo scan # island_tools")
        onNewData: function(source, data) {
            const output = (data["stdout"] || "").trim().split("\n")
            if (source.endsWith("# island_tools")) {
                wifi.hasBus = output.includes("bus")
                wifi.hasScan = output.includes("scan")
                wifi.checkedTools = true
            } else {
                const match = /# island_wifi_(\d+)$/.exec(source)
                if (match) wifi.result(Number(match[1]), output.includes("OK"))
            }
            disconnectSource(source)
        }
    }
    function run(action, row, ticket) {
        let args = "scan"
        if (action !== "scan") {
            // Never interpolate a display name, SSID or user input into a command.
            if (!row?.allowed || !["connect", "disconnect"].includes(action)
                || !/^\/org\/freedesktop\/NetworkManager\/Settings\/\d+$/.test(row.profile)
                || !/^\/org\/freedesktop\/NetworkManager\/Devices\/\d+$/.test(row.device)
                || (action === "connect" && !/^\/org\/freedesktop\/NetworkManager\/AccessPoint\/\d+$/.test(row.ap))) {
                result(ticket, false)
                return
            }
            args = [action, row.profile, row.device].join(" ") + (action === "connect" ? " " + row.ap : "")
        }
        commands.connectSource(`bash '${helper}' ${args} >/dev/null 2>&1 && echo OK # island_wifi_${ticket}`)
    }
}
