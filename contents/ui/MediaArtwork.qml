pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

Item {
    id: cover
    required property string url
    required property IslandMotion motion
    required property real radius
    property CoverImage current: null
    property CoverImage pending: null
    readonly property bool ready: current !== null
    property bool initialized: false

    // Decode into the back buffer so a slow image never flashes a blank frame.
    function load() {
        if (!initialized) return
        if (!url) {
            pending = null
            current = null
            first.source = ""
            second.source = ""
            return
        }
        if (current && current.request === url) {
            pending = null
            return
        }
        pending = current === first ? second : first
        pending.request = url
        pending.source = url
        settle()
    }

    function settle() {
        if (!pending || pending.request !== url) return
        if (pending.status === Image.Ready) {
            current = pending
            pending = null
        } else if (pending.status === Image.Error) {
            pending = null
            current = null
        }
    }

    onUrlChanged: load()
    Component.onCompleted: { initialized = true; load() }

    component CoverImage: Image {
        id: buffer
        property string request: ""
        anchors.fill: parent
        asynchronous: true
        sourceSize: Qt.size(Math.round(cover.width * 2), Math.round(cover.height * 2))
        fillMode: Image.PreserveAspectCrop
        opacity: cover.current === buffer ? 1 : 0
        onStatusChanged: if (cover.pending === buffer) cover.settle()
        Behavior on opacity {
            enabled: cover.motion.mediaTransitions
            NumberAnimation { duration: cover.motion.standard; easing.type: cover.motion.easing }
        }
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: cover.radius
        visible: false
        layer.enabled: cover.ready && GraphicsInfo.api !== GraphicsInfo.Software
    }

    Item {
        anchors.fill: parent
        visible: cover.ready
        layer.enabled: cover.ready && GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
        }

        CoverImage { id: first }
        CoverImage { id: second }
    }
}
