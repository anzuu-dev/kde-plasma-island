import QtQuick

// Only transform the highlight. The control and its pointer target stay fixed.
Rectangle {
    id: feedback
    required property IslandMotion motion
    required property bool hovered
    required property bool pressed
    required property color ink
    anchors.centerIn: parent
    width: parent.width
    height: parent.height
    radius: height / 2
    color: ink
    opacity: pressed ? 0.21 : motion.hoverEffects && hovered ? 0.11 : 0
    scale: !motion.enabled ? 1 : pressed ? 0.94 : 1
    Behavior on opacity { NumberAnimation { duration: feedback.motion.quick; easing.type: feedback.motion.easing } }
    Behavior on scale { NumberAnimation { duration: feedback.motion.quick; easing.type: feedback.motion.spatialEasing } }
}
