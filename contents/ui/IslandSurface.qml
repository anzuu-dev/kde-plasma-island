pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects

Rectangle {
    id: surface
    required property color baseColor
    required property bool light
    property bool shading: true
    property bool outline: true
    property bool shadow: true
    antialiasing: true
    border.width: outline ? 1 : 0
    border.color: light ? "#22000000" : "#24ffffff"
    gradient: Gradient {
        GradientStop { position: 0; color: !surface.shading ? surface.baseColor : Qt.tint(surface.baseColor, surface.light ? "#70ffffff" : "#14ffffff") }
        GradientStop { position: 0.55; color: surface.baseColor }
        GradientStop { position: 1; color: !surface.shading ? surface.baseColor : Qt.tint(surface.baseColor, surface.light ? "#09000000" : "#18000000") }
    }

    // Composite the whole surface, including the edge, at the configured opacity.
    layer.enabled: shadow && opacity > 0 && GraphicsInfo.api !== GraphicsInfo.Software
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: surface.light ? "#30000000" : "#66000000"
        shadowBlur: 0.48
        shadowVerticalOffset: 2
    }
}
