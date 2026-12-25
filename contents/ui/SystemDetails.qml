pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

ColumnLayout {
    id: view
    objectName: "systemDetails"
    required property var popup
    readonly property string metric: popup.section
    readonly property var status: popup.status
    readonly property var monitor: status.monitor
    readonly property var strings: popup.strings
    readonly property var current: monitor.latest
    readonly property bool network: metric === "network"
    readonly property bool temperature: metric === "temp"
    readonly property color ink: popup.ink
    readonly property color primary: popup.accent
    readonly property color secondary: popup.settings.isLight ? "#b45309" : "#ffc078"
    readonly property var values: monitor.history.map(p => p[chart.field]).filter(v => Number.isFinite(v))
    readonly property bool pending: !current || (network && current.rx == null && monitor.interfaces.length > 0)
        || (metric === "cpu" && current.cpu == null && !!monitor.previousCpu)
    spacing: 12

    function format(value) {
        if (!Number.isFinite(value)) return "—"
        if (network) return status.formatSpeed(value)
        return Math.round(value) + (temperature ? "°C" : "%")
    }
    function elapsed(ms) {
        const seconds = Math.round(ms / 1000)
        return seconds < 60 ? strings.i18n("%1 s", seconds)
            : strings.i18n("%1 min %2 s", Math.floor(seconds / 60), seconds % 60)
    }

    component Reading: ColumnLayout {
        id: reading
        required property string label
        required property string value
        required property color tint
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.minimumWidth: 0
        spacing: 3
        RowLayout {
            spacing: 6
            Rectangle { implicitWidth: 7; implicitHeight: 7; radius: 4; color: reading.tint }
            DetailCaption { color: view.ink; text: reading.label; Layout.fillWidth: true }
        }
        DetailCaption {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: view.ink
            font.pixelSize: view.network ? 20 : 24
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            opacity: 1
            text: reading.value
            Accessible.name: reading.label + " " + reading.value
        }
    }

    RowLayout {
        spacing: 12
        Reading {
            label: view.network ? view.strings.i18n("Download") : view.strings.i18n("Current")
            value: view.format(view.current?.[chart.field])
            tint: view.primary
        }
        Reading {
            label: view.network ? view.strings.i18n("Upload") : view.strings.i18n("Average")
            value: view.network ? view.format(view.current?.tx)
                : view.format(view.values.length ? view.values.reduce((a,b) => a + b, 0) / view.values.length : null)
            tint: view.network ? view.secondary : Qt.rgba(view.ink.r, view.ink.g, view.ink.b, 0.5)
        }
        Reading {
            visible: !view.network
            label: view.strings.i18n("Peak")
            value: view.format(view.values.length ? Math.max(...view.values) : null)
            tint: Qt.rgba(view.ink.r, view.ink.g, view.ink.b, 0.5)
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 152
        radius: 13
        color: view.popup.subtle
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 2
            DetailCaption {
                color: view.ink
                font.pixelSize: 11
                text: view.format(chart.maximum)
            }
            HistoryChart {
                id: chart
                objectName: "historyChart"
                Layout.fillWidth: true
                Layout.fillHeight: true
                history: view.monitor.history
                metric: view.metric
                primary: view.primary
                secondary: view.secondary
                ink: view.ink
            }
            RowLayout {
                Layout.fillWidth: true
                DetailCaption {
                    color: view.ink
                    font.pixelSize: 11
                    text: view.format(chart.minimum)
                }
                Item { Layout.fillWidth: true }
                DetailCaption {
                    color: view.ink
                    font.pixelSize: 11
                    text: chart.elapsed > 0 ? view.strings.i18n("Last %1", view.elapsed(chart.elapsed)) : ""
                }
                Item { Layout.fillWidth: true }
                DetailCaption {
                    color: view.ink
                    font.pixelSize: 11
                    text: view.strings.i18n("Now")
                }
            }
        }
    }

    DetailCaption {
        objectName: "metricInfo"
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        maximumLineCount: 3
        color: view.ink
        text: {
            if (view.pending) return view.strings.i18n("Waiting for the next sample…")
            if (view.current?.[chart.field] == null) return view.strings.i18n("Reading unavailable")
            if (view.metric === "ram")
                return view.strings.i18n("%1 GiB used of %2 GiB", (view.current.used / 1048576).toFixed(2),
                                         (view.current.total / 1048576).toFixed(2))
            if (view.network) return view.monitor.interfaces.join("  ·  ")
            if (view.temperature) return view.monitor.sensor
            return view.strings.i18n("All CPU cores")
        }
    }
    ListView {
        id: readings
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(104, count * 26)
        visible: view.temperature && count > 0
        clip: true
        model: view.temperature ? view.monitor.sensors : []
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}
        delegate: RowLayout {
            id: sensor
            required property var modelData
            width: readings.width - 22
            height: 26
            DetailCaption { Layout.fillWidth: true; color: view.ink; text: sensor.modelData.label }
            DetailCaption { color: view.ink; opacity: 1; text: view.format(sensor.modelData.value) }
        }
    }
}
