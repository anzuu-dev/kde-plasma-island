pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.private.volume as Audio

// Use the device default flag shared by Plasma 6.0 and newer SinkModel versions.
QtObject {
    id: monitor
    property var rows: []
    readonly property var outputs: rows.map(row => row?.device).filter(device =>
        device && device.name !== "auto_null" && "default" in device)
    readonly property var sink: outputs.find(device => device?.default) ?? null
    readonly property int percent: sink ? Math.round(sink.volume * 100 / 65536) : -1
    readonly property bool muted: !!sink?.muted
    readonly property bool writable: !!sink && sink.volumeWritable !== false

    readonly property Instantiator devices: Instantiator {
        model: Audio.SinkModel {}
        delegate: QtObject {
            required property var model
            readonly property var device: model.PulseObject
        }
        onObjectAdded: (index, object) => monitor.rows = monitor.rows.concat([object])
        onObjectRemoved: (index, object) => monitor.rows = monitor.rows.filter(row => row !== object)
    }

    function select(device) {
        if (device && outputs.includes(device) && !device.default) device.default = true
    }
    function setPercent(value) {
        if (writable && Number.isFinite(value))
            sink.volume = Math.round(Math.max(0, Math.min(100, value)) * 65536 / 100)
    }
    function toggleMute() {
        if (sink) sink.muted = !sink.muted
    }
}
