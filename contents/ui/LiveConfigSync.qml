// LiveConfigSync.qml — Real-time live preview for Plasma 6 KCM config pages
// Writes live changes to Plasmoid.configuration immediately while tracking unsavedChanges and reverting on Discard/Cancel.
import QtQuick
import org.kde.plasma.plasmoid

QtObject {
    id: sync

    required property var targetPage
    required property var keys
    property var deferredKeys: []

    property bool unsavedChanges: false
    property var  _savedSnapshot: ({})
    property bool _ready:         false

    property var config: Plasmoid.configuration

    function _valuesEqual(a, b) {
        if (typeof a === "number" && typeof b === "number") {
            return Math.abs(a - b) < 0.0005
        }
        return String(a) === String(b)
    }

    function _recomputeDirty() {
        let dirty = false
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            if (!_valuesEqual(targetPage["cfg_" + k], _savedSnapshot[k])) {
                dirty = true
                break
            }
        }
        unsavedChanges = dirty
    }

    function syncKey(k) {
        if (!_ready) return
        const cfg = sync.config
        const propName = "cfg_" + k
        if (!deferredKeys.includes(k) && cfg && (propName in targetPage)) {
            const val = targetPage[propName]
            if (!_valuesEqual(cfg[k], val)) {
                cfg[k] = val
            }
        }
        _recomputeDirty()
    }

    function commitSaved() {
        const next = {}
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            next[k] = targetPage["cfg_" + k]
        }
        for (const key of deferredKeys) {
            if (config && keys.includes(key) && !_valuesEqual(config[key], next[key]))
                config[key] = next[key]
        }
        _savedSnapshot = next
        unsavedChanges = false
    }

    function init() {
        const cfg = sync.config
        const snap = {}
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            const propName = "cfg_" + k
            snap[k] = (cfg && cfg[k] !== undefined) ? cfg[k] : targetPage[propName]
            const sig = targetPage[propName + "Changed"]
            if (sig && sig.connect) {
                sig.connect(function() { sync.syncKey(k) })
            }
        }
        _savedSnapshot = snap
        _ready = true
        _recomputeDirty()
    }

    Component.onCompleted: Qt.callLater(init)

    Component.onDestruction: {
        if (!unsavedChanges) return
        const cfg = sync.config
        if (!cfg) return
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            if (!deferredKeys.includes(k) && k in _savedSnapshot) {
                cfg[k] = _savedSnapshot[k]
            }
        }
    }
}
