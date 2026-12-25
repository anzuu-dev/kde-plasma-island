// main.qml — Plasma Island for KDE Plasma 6
pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    readonly property var config: Plasmoid.configuration

    // Stay in full capsule representation on desktop and panel
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property int    pillRadius:  root.config.pillBorderRadius
    readonly property real   pillOpacity: root.config.pillOpacity
    readonly property real   cfgScale:    Math.min(1.80, Math.max(0.60, root.config.widgetScale || 1.0))
    readonly property bool   fullWidth:   root.config.pillFullWidth
    IslandPalette {
        id: colors
        mode: root.config.themeMode
        customBackground: root.config.pillBackground
        customAccent: root.config.accentColor
    }
    readonly property bool isLight: colors.light
    readonly property color bgColor: colors.background
    readonly property color fgColor: colors.foreground
    readonly property color accent: colors.accent
    readonly property color  dividerCol:  isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.12)

    fullRepresentation: IslandPanel { settings: root }
}
