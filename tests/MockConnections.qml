import QtQuick

// Explicit completions let tests simulate delayed device changes and cancellation.
QtObject {
    property bool wifi: true
    property bool available: true
    property bool powered: true
    property bool blocked: false
    property bool anyPowered: powered
    property string notice: ""
    property bool canScan: wifi && powered
    property string powerAction: wifi || !available ? "" : powered ? "off" : "on"
    property var adapters: [{name: "Internal", address: "00:00:00:00:00:01", ubi: "internal"},
                            {name: "USB", address: "00:00:00:00:00:02", ubi: "usb"}]
    property string selection: "internal"
    property var adapter: adapters.find(a => a.ubi === selection)
    property string adapterId: wifi ? "" : selection
    property var rows: wifi ? [
        {key: "a", title: "Studio", icon: "network-wireless-connected-100-symbolic", online: true,
         note: "92% · Connected", allowed: true, changing: false},
        {key: "b", title: "Garden", icon: "network-wireless-connected-75-symbolic", online: false,
         note: "71% · Saved", allowed: true, changing: false},
        {key: "c", title: "Guest", icon: "network-wireless-connected-50-symbolic", online: false,
         note: "48% · Not saved", allowed: false, changing: false}
    ] : [
        {key: "d", title: "Studio headphones", icon: "audio-headphones", online: true,
         note: "Connected", allowed: true, changing: false},
        {key: "e", title: "Wireless mouse", icon: "input-mouse", online: false,
         note: "Paired", allowed: true, changing: false}
    ]
    property int writes: 0
    property string action: ""
    property string key: ""
    signal result(int ticket, bool success)
    function run(op, row, ticket) {
        writes++
        action = op
        key = row?.key ?? ""
    }
}
