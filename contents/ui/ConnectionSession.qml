pragma ComponentBehavior: Bound
import QtQuick
import "../config" as IslandConfig

// Keep the model alive across a system authentication prompt, even if the
// dialog loses focus. A successful command alone does not prove a state change.
QtObject {
    id: session
    required property bool active
    required property string source
    readonly property IslandConfig.Translations strings: IslandConfig.Translations {}
    readonly property Loader loader: Loader {
        active: (session.active || session.busy) && session.source.length > 0
        source: session.source
    }
    property var backend: loader.item
    readonly property var rows: backend?.rows ?? []
    readonly property bool busy: operation !== ""
    property string operation: ""
    property string targetKey: ""
    property string targetAdapter: ""
    property string error: ""
    property int serial: 0
    property bool sawTransition: false
    signal confirmed()
    readonly property Timer deadline: Timer {
        interval: session.operation === "connect" ? 60000 : 15000
        onTriggered: session.finish(false)
    }
    readonly property Connections response: Connections {
        target: session.backend
        function onResult(ticket, success) {
            if (ticket !== session.serial || !session.busy) return
            if (!success || session.operation === "scan") session.finish(success)
            else Qt.callLater(session.check)
        }
    }

    function finish(success) {
        if (!busy) return
        deadline.stop()
        error = success ? "" : operation === "scan" ? strings.i18n("Refresh failed. Try again.")
            : strings.i18n("The change failed or was canceled. Check settings and try again.")
        if (success) confirmed()
        targetKey = ""
        targetAdapter = ""
        operation = ""
    }

    // Only explicit control activation enters this function.
    function request(action, row = null) {
        if (!active || busy || !backend) return
        if (row) {
            const current = rows.find(item => item.key === row.key)
            if (!current || !current.allowed || current.changing || current.online !== row.online) return
            if (action !== (current.online ? "disconnect" : "connect")) return
            row = current
        } else if (action === "scan") {
            if (!backend.canScan) return
        } else if (!action || action !== backend.powerAction) return
        error = ""
        targetKey = row?.key ?? ""
        targetAdapter = backend.adapterId
        sawTransition = false
        serial++
        operation = action
        deadline.restart()
        try {
            backend.run(action, row, serial)
        } catch (exception) {
            finish(false)
        }
    }

    readonly property string observed: {
        if (!busy || operation === "scan") return ""
        if (!backend) return "failed"
        if (operation === "unblock") return backend.blocked ? "" : "done"
        if (backend.adapterId !== targetAdapter || !backend.available) return "failed"
        if (operation === "on" || operation === "off")
            return backend.powered === (operation === "on") ? "done" : ""
        if (!backend.powered || backend.blocked) return "failed"
        const row = rows.find(item => item.key === targetKey)
        if (!row) return operation === "disconnect" ? "done" : "failed"
        if (row.changing) return "changing"
        if (row.online === (operation === "connect")) return "done"
        return sawTransition ? "failed" : ""
    }
    onObservedChanged: Qt.callLater(check)
    function check() {
        if (observed === "changing") sawTransition = true
        else if (observed === "failed" || observed === "done") finish(observed === "done")
    }
}
