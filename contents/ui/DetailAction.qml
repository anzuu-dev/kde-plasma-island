pragma ComponentBehavior: Bound
import QtQuick
import org.kde.kirigami as Kirigami
import QtQuick.Controls as Controls

Controls.ToolButton {
    id: actionButton
    required property var popup
    required property string label
    required property string symbol
    property bool primary: false
    property bool small: false
    readonly property bool hoverHighlight: popup.motion.hoverEffects && hovered
    opacity: enabled ? 1 : 0.36
    Accessible.name: label
    Controls.ToolTip.text: label
    Controls.ToolTip.visible: hovered && popup.settings.config.showTooltips
    Controls.ToolTip.delay: 500
    implicitWidth: primary ? 48 : small ? 30 : 38
    implicitHeight: implicitWidth
    padding: primary ? 12 : small ? 7 : 9
    contentItem: Kirigami.Icon {
        source: actionButton.symbol
        isMask: true
        color: actionButton.popup.ink
        scale: actionButton.down ? 0.85 : 1
        Behavior on scale { NumberAnimation { duration: actionButton.popup.motion.quick; easing.type: actionButton.popup.motion.spatialEasing } }
    }
    background: Rectangle {
        radius: width / 2
        color: !actionButton.hoverHighlight && !actionButton.highlighted && !actionButton.primary
            ? actionButton.popup.subtle : Qt.rgba(actionButton.popup.accent.r, actionButton.popup.accent.g, actionButton.popup.accent.b,
                actionButton.highlighted ? 0.48 : actionButton.hoverHighlight ? 0.34 : 0.26)
        border.width: actionButton.visualFocus ? 2 : 0
        border.color: actionButton.popup.ink
        Behavior on color { ColorAnimation { duration: actionButton.popup.motion.quick; easing.type: actionButton.popup.motion.easing } }
    }
}
