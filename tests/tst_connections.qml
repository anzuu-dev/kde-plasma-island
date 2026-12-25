pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../contents/ui"

TestCase {
    id: test
    name: "Connections"
    when: windowShown

    function optionalBackend(file, properties) {
        const component = Qt.createComponent("../contents/ui/" + file)
        if (component.status === Component.Error && component.errorString().includes("is not installed"))
            skip("Optional KDE module is unavailable")
        compare(component.status, Component.Ready, component.errorString())
        const backend = createTemporaryObject(component, test, properties)
        verify(backend)
        return backend
    }

    function test_wifiIdentifiers() {
        const backend = optionalBackend("WifiBackend.qml", {})
        tryCompare(backend, "checkedTools", true)
        const base = "/org/freedesktop/NetworkManager/"
        const model = {Ssid: "Studio", Name: "Studio", Signal: 69, ConnectionState: 4,
                       DevicePath: base + "Devices/4", DeviceName: "wlan0",
                       ConnectionPath: base + "Settings/3", SpecificPath: base + "AccessPoint/8"}
        backend.hasBus = true
        const first = backend.describe(model)
        const second = backend.describe(Object.assign({}, model, {SpecificPath: base + "AccessPoint/9"}))
        const rows = backend.sortedRows([first, second])
        verify(rows[0].allowed && rows[1].allowed)
        verify(rows[0].key !== rows[1].key)
        verify(rows[0].note !== rows[1].note)
        const hidden = backend.describe(Object.assign({}, model, {Ssid: "", ConnectionPath: ""}))
        verify(hidden.title.length > 0)
        verify(!hidden.allowed)
        verify(!backend.describe(Object.assign({}, model, {SpecificPath: ""})).allowed)
        backend.hasBus = false
        verify(!backend.describe(model).allowed)
    }

    Component {
        id: fakeManager
        QtObject {
            id: radio
            property bool operational: true
            property bool bluetoothBlocked: false
            property var rfkill: ({state: 0})
            property QtObject call: QtObject {
                property int error: 0
                property bool isFinished: false
                signal finished(var call)
            }
            property QtObject speaker: QtObject {
                property bool paired: true
                property bool blocked: false
                property bool connected: false
                property string ubi: "speaker"
                property string friendlyName: "Speaker"
                function connectToDevice() { return radio.call }
                function disconnectFromDevice() { return radio.call }
            }
            property QtObject adapter: QtObject {
                property string ubi: "one"
                property bool powered: true
                property var devices: [radio.speaker, {paired: false}]
            }
            property var adapters: [adapter]
        }
    }
    Component { id: sessionFactory; ConnectionSession { active: true; source: "" } }

    function test_mockBluetooth() {
        const manager = createTemporaryObject(fakeManager, test)
        const backend = optionalBackend("BluetoothBackend.qml", {manager})
        const session = createTemporaryObject(sessionFactory, test, {backend})
        verify(backend.manager === manager)
        compare(session.rows.length, 1)
        manager.speaker.blocked = true
        verify(!session.rows[0].allowed)
        manager.speaker.blocked = false
        session.request("connect", session.rows[0])
        verify(session.busy)
        manager.call.error = 2
        manager.call.finished(manager.call)
        verify(!session.busy && session.error !== "")
        verify(!manager.speaker.connected)
        session.request("connect", session.rows[0])
        manager.call.error = 0
        manager.call.finished(manager.call)
        verify(session.busy)
        manager.speaker.connected = true
        tryCompare(session, "busy", false)
        compare(session.error, "")
        session.request("disconnect", session.rows[0])
        manager.speaker.connected = false
        tryCompare(session, "busy", false)
        manager.bluetoothBlocked = true
        compare(backend.powerAction, "unblock")
        manager.rfkill = {state: 2}
        verify(backend.hardBlocked)
        compare(backend.powerAction, "")
        manager.operational = false
        verify(!backend.available)
    }

    function test_timeoutAndLateReply() {
        const backend = createTemporaryObject(mock, test)
        const session = createTemporaryObject(sessionFactory, test, {backend})
        session.request("scan")
        const expired = session.serial
        session.deadline.interval = 10
        tryCompare(session, "busy", false)
        verify(session.error.length > 0)
        session.deadline.interval = 15000
        session.request("scan")
        backend.result(expired, false)
        verify(session.busy)
        compare(session.error, "")
        backend.result(session.serial, true)
        verify(!session.busy && !session.deadline.running)
    }

    function test_authCanceled() {
        const backend = createTemporaryObject(mock, test)
        const session = createTemporaryObject(sessionFactory, test, {backend})
        session.request("connect", backend.rows[1])
        backend.rows = [Object.assign({}, backend.rows[1], {changing: true})]
        tryCompare(session, "sawTransition", true)
        backend.rows = [Object.assign({}, backend.rows[0], {changing: false})]
        tryCompare(session, "busy", false)
        verify(session.error.length > 0)
        verify(!session.rows[0].online)
    }
    Component { id: mock; MockConnections {} }
}
