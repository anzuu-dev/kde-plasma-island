import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kirigami.platform as Platform

QtObject {
    id: palette
    readonly property var defaultPreset: ({
        label: "Tokyo Night", mode: "dark", bg: "#1a1b26", accent: "#7aa2f7", opacity: 0.96, radius: 16
    })
    required property string mode
    required property string customBackground
    required property string customAccent
    readonly property bool system: mode === "system"
    readonly property bool light: system
        ? Platform.ColorUtils.brightnessForColor(background) === Platform.ColorUtils.Light
        : mode === "light"
    readonly property color background: system ? Kirigami.Theme.backgroundColor
        : mode === "light" && customBackground.toLowerCase() === defaultPreset.bg ? "#f4f4f5"
        : valid(customBackground) ? customBackground : mode === "light" ? "#f4f4f5" : defaultPreset.bg
    readonly property color foreground: system ? Kirigami.Theme.textColor : light ? "#18181b" : "#ffffff"
    readonly property color accent: system ? Kirigami.Theme.highlightColor
        : valid(customAccent) ? customAccent : defaultPreset.accent

    function valid(value) { return /^#[0-9a-fA-F]{6}$/.test(value) }
}
