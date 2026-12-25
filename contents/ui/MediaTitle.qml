import QtQuick

Item {
    id: root
    required property string title
    required property color foreground
    required property real uiScale
    required property bool scroll
    required property bool hovered

    readonly property int limit: Math.round(148 * uiScale)
    readonly property bool moving: scroll && metrics.advanceWidth > width
    readonly property real distance: Math.ceil(metrics.advanceWidth) + Math.round(24 * uiScale)
    implicitWidth: Math.ceil(metrics.advanceWidth)
    implicitHeight: first.implicitHeight
    clip: true

    // Keep the full measurement independent of the previously displayed title.
    TextMetrics {
        id: metrics
        text: root.title
        font: first.font
        elide: Text.ElideRight
        elideWidth: root.limit
    }

    IslandLabel {
        id: first
        objectName: "mediaTitle"
        textFormat: Text.PlainText
        text: root.moving ? root.title : metrics.elidedText
        font.pixelSize: Math.round(12 * root.uiScale)
        font.weight: Font.DemiBold
        color: root.foreground
    }

    IslandLabel {
        objectName: "mediaTitleRepeat"
        visible: root.moving
        x: first.x + root.distance
        textFormat: Text.PlainText
        text: first.text
        font: first.font
        color: root.foreground
        Accessible.ignored: true
    }

    // When the second copy reaches x = 0 it exactly replaces the first.
    NumberAnimation {
        id: slide
        target: first
        property: "x"
        running: root.moving
        paused: running && root.hovered
        loops: Animation.Infinite
        from: 0
        to: -root.distance
        duration: Math.round(1000 * root.distance / (15 * root.uiScale))
        onRunningChanged: if (!running) first.x = 0
    }

    function resetPosition() {
        first.x = 0
        if (slide.running) slide.restart()
    }
    onTitleChanged: Qt.callLater(resetPosition)
    onUiScaleChanged: Qt.callLater(resetPosition)
}
