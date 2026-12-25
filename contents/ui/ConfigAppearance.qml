// ConfigAppearance.qml — Pill appearance settings for Plasma Island
// Features: Opacity slider, radius spinbox, color inputs with swatches, live preview & clean theme presets
pragma ComponentBehavior: Bound
import QtQuick
import "../config" as IslandConfig
import QtQuick.Controls as QC
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }

    // KCM auto-syncs any property named cfg_<entryName>
    property alias  cfg_pillOpacity:      opacitySlider.value
    property alias  cfg_pillBorderRadius: radiusSpin.value
    property alias  cfg_widgetScale:      scaleSlider.value
    property string cfg_themeMode:        "dark"
    property string cfg_pillBackground:   previewColors.defaultPreset.bg
    property string cfg_accentColor:      previewColors.defaultPreset.accent
    property alias cfg_surfaceGradient: gradientSwitch.checked
    property alias cfg_surfaceBorder: borderSwitch.checked
    property alias cfg_surfaceShadow: shadowSwitch.checked
    property alias cfg_albumAccent: albumSwitch.checked
    property alias  cfg_showTooltips:     tooltipsSwitch.checked
    property bool   unsavedChanges:       liveSync.unsavedChanges

    function saveConfig() {
        liveSync.commitSaved()
    }

    IslandMotion { id: previewMotion; config: liveSync.config }

    LiveConfigSync {
        id: liveSync
        targetPage: page
        keys: [
            "pillOpacity", "pillBorderRadius", "widgetScale",
            "surfaceGradient", "surfaceBorder", "surfaceShadow",
            "albumAccent", "themeMode", "pillBackground", "accentColor", "showTooltips"
        ]
    }

    IslandPalette {
        id: previewColors
        mode: page.cfg_themeMode
        customBackground: page.cfg_pillBackground
        customAccent: page.cfg_accentColor
    }

    onCfg_pillBackgroundChanged: {
        if (bgField.text !== cfg_pillBackground) bgField.text = cfg_pillBackground
    }
    onCfg_accentColorChanged: {
        if (accentField.text !== cfg_accentColor) accentField.text = cfg_accentColor
    }

    // Apply values, not a persistent preset ID. Every setting stays editable.
    readonly property var presets: [
        { label: translations.i18n("Minimal"), mode: "light", bg: "#fafafa", accent: "#0f766e", opacity: 0.96, radius: 12, flat: true },
        { label: translations.i18n("Glass"), mode: "dark", bg: "#182336", accent: "#7dd3fc", opacity: 0.68, radius: 24 },
        { label: translations.i18n("Midnight"), mode: "dark", bg: "#0e1325", accent: "#818cf8", opacity: 0.94, radius: 22 },
        { label: "Nord", mode: "dark", bg: "#2e3440", accent: "#88c0d0", opacity: 0.96, radius: 14 },
        { label: "Catppuccin", mode: "dark", bg: "#1e1e2e", accent: "#cba6f7", opacity: 0.96, radius: 22 },
        previewColors.defaultPreset,
        { label: translations.i18n("OLED Black"), mode: "dark", bg: "#000000", accent: "#38bdf8", opacity: 1, radius: 22, flat: true },
        { label: translations.i18n("KDE Adaptive"), mode: "system", opacity: 0.92, radius: 22 }
    ]

    function applyPreset(preset) {
        cfg_themeMode = preset.mode
        if (preset.mode !== "system") {
            cfg_pillBackground = preset.bg
            cfg_accentColor = preset.accent
        }
        cfg_pillOpacity = preset.opacity
        cfg_pillBorderRadius = preset.radius
        cfg_surfaceGradient = !preset.flat
        cfg_surfaceBorder = !preset.flat
        cfg_surfaceShadow = !preset.flat
    }

    function matchesPreset(preset) {
        return cfg_themeMode === preset.mode
            && (preset.mode === "system" || (cfg_pillBackground.toLowerCase() === preset.bg
                && cfg_accentColor.toLowerCase() === preset.accent))
            && Math.abs(cfg_pillOpacity - preset.opacity) < 0.001 && cfg_pillBorderRadius === preset.radius
            && cfg_surfaceGradient === !preset.flat && cfg_surfaceBorder === !preset.flat && cfg_surfaceShadow === !preset.flat
    }

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: translations.i18n("Appearance presets")
        }
        Item {
            Kirigami.FormData.label: translations.i18n("Live")
            implicitWidth:  328
            implicitHeight: 68
            Layout.preferredWidth:  implicitWidth
            Layout.preferredHeight: implicitHeight
            Layout.minimumWidth:    implicitWidth
            Layout.minimumHeight:   implicitHeight

            Rectangle {
                id: previewBackdrop
                readonly property bool previewLight: previewColors.light
                readonly property color fgColor: previewColors.foreground

                anchors.fill: parent
                radius: 10
                clip:   true
                color:  previewLight ? "#e2e8f0" : "#0b0c10"
                border.width: 1
                border.color: previewLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.06)

                Item {
                    id: previewPill
                    readonly property real previewScale: Math.min(1.18, Math.max(0.60, scaleSlider.value))
                    readonly property bool isFullWidthBar: liveSync.config?.pillFullWidth ?? false

                    anchors.centerIn: parent
                    width:   Math.round((isFullWidthBar ? 268 : 200) * previewScale)
                    height:  Math.round(44 * previewScale)
                    Behavior on width { NumberAnimation { duration: previewMotion.standard; easing.type: previewMotion.easing } }

                    // Background capsule (only this layer uses opacitySlider.value so text remains visible at 0%)
                    IslandSurface {
                        anchors.fill: parent
                        light: previewBackdrop.previewLight
                        radius:  Math.round(radiusSpin.value * previewPill.previewScale)
                        shading: page.cfg_surfaceGradient
                        outline: page.cfg_surfaceBorder
                        shadow: page.cfg_surfaceShadow
                        baseColor: previewColors.background
                        opacity: opacitySlider.value
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(10 * previewPill.previewScale)

                        QC.Label {
                            text: "15:20"
                            color: previewBackdrop.fgColor
                            font.pixelSize: Math.round(14 * previewPill.previewScale)
                            font.bold: true
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(18 * previewPill.previewScale)
                            color: previewBackdrop.previewLight ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.2)
                        }

                        RowLayout {
                            spacing: Math.round(4 * previewPill.previewScale)
                            Kirigami.Icon {
                                source: "weather-few-clouds-symbolic"
                                Layout.preferredWidth: Math.round(14 * previewPill.previewScale)
                                Layout.preferredHeight: Math.round(14 * previewPill.previewScale)
                                isMask: true
                                color: previewBackdrop.fgColor
                            }
                            QC.Label {
                                text: "31°C"
                                color: previewBackdrop.fgColor
                                font.pixelSize: Math.round(12 * previewPill.previewScale)
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(18 * previewPill.previewScale)
                            color: previewBackdrop.previewLight ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.2)
                        }

                        Rectangle {
                            readonly property int dotSize: Math.round(10 * previewPill.previewScale)
                            Layout.preferredWidth: dotSize
                            Layout.preferredHeight: dotSize
                            radius: dotSize / 2
                            color: previewColors.accent
                        }
                        QC.Label {
                            text: translations.i18n("Playing")
                            color: previewBackdrop.fgColor
                            font.pixelSize: Math.round(11 * previewPill.previewScale)
                        }
                    }
                }
            }
        }

        GridLayout {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            Kirigami.FormData.label: translations.i18n("Preset")
            Repeater {
                model: page.presets
                QC.Button {
                    id: preset
                    required property var modelData
                    readonly property bool selected: page.matchesPreset(modelData)
                    readonly property bool adaptive: modelData.mode === "system"
                    readonly property color swatch: adaptive ? Kirigami.Theme.highlightColor : modelData.accent
                    Layout.preferredWidth: 160
                    Layout.preferredHeight: 40
                    Accessible.name: modelData.label
                    Accessible.checked: selected
                    onClicked: page.applyPreset(modelData)
                    background: Rectangle {
                        radius: 9
                        color: preset.adaptive ? Kirigami.Theme.backgroundColor : preset.modelData.bg
                        border.width: preset.selected || preset.visualFocus ? 2 : 1
                        border.color: preset.selected || preset.visualFocus ? preset.swatch : Qt.rgba(0.5, 0.5, 0.5, 0.35)
                        opacity: preset.down ? 0.7 : preset.hovered ? 0.88 : 1
                    }
                    contentItem: RowLayout {
                        spacing: 8
                        Rectangle {
                            Layout.leftMargin: 6
                            implicitWidth: 12
                            implicitHeight: 12
                            radius: 6
                            color: preset.swatch
                        }
                        QC.Label {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: preset.modelData.label
                            elide: Text.ElideRight
                            font.weight: preset.selected ? Font.Bold : Font.Medium
                            color: preset.adaptive ? Kirigami.Theme.textColor
                                : preset.modelData.mode === "light" ? "#18181b" : "white"
                        }
                        Kirigami.Icon {
                            visible: preset.selected
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            source: "dialog-ok-symbolic"
                            isMask: true
                            color: preset.swatch
                        }
                    }
                }
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: translations.i18n("Capsule")
        }

        // Opacity slider
        RowLayout {
            Kirigami.FormData.label: translations.i18n("Background opacity")
            spacing: 8

            QC.Slider {
                id: opacitySlider
                value: previewColors.defaultPreset.opacity
                from: 0.0; to: 1.0; stepSize: 0.01
                Layout.preferredWidth: 180
            }
            QC.Label {
                text: Math.round(opacitySlider.value * 100) + "%"
                font.pixelSize: 12
                Layout.preferredWidth: 36
            }
        }

        // Corner radius
        QC.SpinBox {
            id: radiusSpin
            value: previewColors.defaultPreset.radius
            from: 0; to: 60; stepSize: 2
            Kirigami.FormData.label: translations.i18n("Corner radius")
            textFromValue: function(value) { return translations.i18n("%1 px", value) }
        }

        RowLayout {
            Kirigami.FormData.label: translations.i18n("Surface")
            QC.CheckBox { id: gradientSwitch; text: translations.i18n("Gradient"); checked: true }
            QC.CheckBox { id: borderSwitch; text: translations.i18n("Border"); checked: true }
            QC.CheckBox { id: shadowSwitch; text: translations.i18n("Shadow"); checked: true }
        }

        // Widget scale slider
        RowLayout {
            Kirigami.FormData.label: translations.i18n("Widget size")
            spacing: 8

            QC.Slider {
                id: scaleSlider
                value: 1
                from: 0.60; to: 1.80; stepSize: 0.05
                Layout.preferredWidth: 180
            }
            QC.Label {
                text: Math.round(scaleSlider.value * 100) + "%"
                font.pixelSize: 12
                Layout.preferredWidth: 36
            }
        }

        // Color mode selector
        QC.ComboBox {
            implicitContentWidthPolicy: QC.ComboBox.WidestText
            implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
            id: themeModeCombo
            Kirigami.FormData.label: translations.i18n("Color mode")
            model: [translations.i18n("Dark Mode"), translations.i18n("Light Mode"), translations.i18n("Follow KDE")]
            currentIndex: previewColors.system ? 2 : previewColors.light ? 1 : 0
            onActivated: {
                const nextMode = ["dark", "light", "system"][currentIndex]
                page.cfg_themeMode = nextMode
                const darkDefaults  = ["#1e1f22", "#0b0d12", "#0d0e11", "#0f172a", "#0f1a14"]
                const lightDefaults = ["#f4f4f5", "#ffffff", "#e0f2fe", "#faf3e8", "#e2e8f0", "#faf5ef"]
                for (const preset of page.presets) {
                    if (preset.mode === "dark") darkDefaults.push(preset.bg)
                    if (preset.mode === "light") lightDefaults.push(preset.bg)
                }
                if (nextMode === "light" && darkDefaults.includes(bgField.text.toLowerCase())) {
                    bgField.text = "#f4f4f5"
                } else if (nextMode === "dark" && lightDefaults.includes(bgField.text.toLowerCase())) {
                    bgField.text = previewColors.defaultPreset.bg
                }
            }
        }

        // Background color
        RowLayout {
            visible: !previewColors.system
            Kirigami.FormData.label: translations.i18n("Background color")
            spacing: 8

            QC.TextField {
                id: bgField
                text: previewColors.defaultPreset.bg
                Layout.preferredWidth: 110
                placeholderText: previewColors.defaultPreset.bg
                maximumLength: 7
                validator: RegularExpressionValidator { regularExpression: /^#[0-9a-fA-F]{0,6}$/ }
                color: (/^#[0-9a-fA-F]{6}$/.test(text) || text.length === 0) ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
                onTextChanged: {
                    if (/^#[0-9a-fA-F]{6}$/.test(text)) page.cfg_pillBackground = text
                }
            }
            Rectangle {
                Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 6
                color: /^#[0-9a-fA-F]{6}$/.test(bgField.text) ? bgField.text : previewColors.defaultPreset.bg
                border.width: 1
                border.color: bgSwatchMouse.containsMouse ? Kirigami.Theme.highlightColor : Qt.rgba(0,0,0,0.35)

                MouseArea {
                    id: bgSwatchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        bgColorDialog.selectedColor = /^#[0-9a-fA-F]{6}$/.test(bgField.text) ? bgField.text : previewColors.defaultPreset.bg
                        bgColorDialog.open()
                    }
                }
                QC.ToolTip.visible: bgSwatchMouse.containsMouse
                QC.ToolTip.text:    translations.i18n("Click to pick background color")
                QC.ToolTip.delay:   400
            }
        }

        // Accent color
        RowLayout {
            visible: !previewColors.system
            Kirigami.FormData.label: translations.i18n("Accent color")
            spacing: 8

            QC.TextField {
                id: accentField
                text: previewColors.defaultPreset.accent
                Layout.preferredWidth: 110
                placeholderText: previewColors.defaultPreset.accent
                maximumLength: 7
                validator: RegularExpressionValidator { regularExpression: /^#[0-9a-fA-F]{0,6}$/ }
                color: (/^#[0-9a-fA-F]{6}$/.test(text) || text.length === 0) ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
                onTextChanged: {
                    if (/^#[0-9a-fA-F]{6}$/.test(text)) page.cfg_accentColor = text
                }
            }
            Rectangle {
                Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 12
                color: /^#[0-9a-fA-F]{6}$/.test(accentField.text) ? accentField.text : previewColors.defaultPreset.accent
                border.width: 1
                border.color: accentSwatchMouse.containsMouse ? Kirigami.Theme.highlightColor : Qt.rgba(0,0,0,0.35)

                MouseArea {
                    id: accentSwatchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        accentColorDialog.selectedColor = /^#[0-9a-fA-F]{6}$/.test(accentField.text) ? accentField.text : previewColors.defaultPreset.accent
                        accentColorDialog.open()
                    }
                }
                QC.ToolTip.visible: accentSwatchMouse.containsMouse
                QC.ToolTip.text:    translations.i18n("Click to pick accent color")
                QC.ToolTip.delay:   400
            }
        }

        QC.Switch {
            id: albumSwitch
            Kirigami.FormData.label: translations.i18n("Use album colors for media")
        }

        // Hover tooltips toggle
        QC.Switch {
            id: tooltipsSwitch
            checked: true
            Kirigami.FormData.label: translations.i18n("Show hover tooltips")
        }

        // ── 3. Quick Presets (4 Diverse Themes for Current Color Mode) ──
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            visible: !previewColors.system
            Kirigami.FormData.label: translations.i18n("Color pairs")
        }

        RowLayout {
            visible: !previewColors.system
            Kirigami.FormData.label: translations.i18n("Theme")
            spacing: 8

            Repeater {
                model: page.cfg_themeMode === "light"
                       ? [
                             { label: translations.i18n("Cloud"), bg: "#f4f4f5", accent: "#7c3aed" },
                             { label: translations.i18n("Snow"),  bg: "#ffffff", accent: "#2563eb" },
                             { label: translations.i18n("Sky"),   bg: "#e0f2fe", accent: "#0284c7" },
                             { label: translations.i18n("Sand"),  bg: "#faf3e8", accent: "#d97706" }
                         ]
                       : [
                             { label: translations.i18n("Charcoal"), bg: "#1e1f22", accent: "#8b5cf6" },
                             { label: translations.i18n("Obsidian"), bg: "#0b0d12", accent: "#3b82f6" },
                             { label: translations.i18n("Ocean"),    bg: "#0f172a", accent: "#06b6d4" },
                             { label: translations.i18n("Emerald"),  bg: "#0f1a14", accent: "#22c55e" }
                         ]

                Rectangle {
                    id: presetBtn
                    required property var modelData
                    readonly property bool selected: bgField.text.toLowerCase() === modelData.bg
                                                     && accentField.text.toLowerCase() === modelData.accent

                    Layout.preferredWidth: 76; Layout.preferredHeight: 28; radius: 14
                    color:  themeArea.containsMouse
                            ? Qt.rgba(128/255, 128/255, 128/255, 0.28)
                            : (selected ? Qt.rgba(128/255, 128/255, 128/255, 0.22) : Qt.rgba(128/255, 128/255, 128/255, 0.12))
                    border.width: 1
                    border.color: selected ? modelData.accent : Qt.rgba(128/255, 128/255, 128/255, 0.28)

                    Behavior on color { ColorAnimation { duration: previewMotion.quick; easing.type: previewMotion.easing } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 5

                        Rectangle {
                            width:  10; height: 10; radius: 5
                            color:  presetBtn.modelData.bg
                            border.width: 1
                            border.color: Qt.rgba(128/255, 128/255, 128/255, 0.5)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Rectangle {
                            width:  5; height: 5; radius: 2.5
                            color:  presetBtn.modelData.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        QC.Label {
                            text:           presetBtn.modelData.label
                            font.pixelSize: 11
                            font.weight:    presetBtn.selected ? Font.Bold : Font.Normal
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: themeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked: {
                            bgField.text     = presetBtn.modelData.bg
                            accentField.text = presetBtn.modelData.accent
                        }
                    }
                }
            }
        }
    }

    Dialogs.ColorDialog {
        id: bgColorDialog
        title: translations.i18n("Select Background Color")
        onAccepted: bgField.text = selectedColor.toString().slice(0, 7)
    }

    Dialogs.ColorDialog {
        id: accentColorDialog
        title: translations.i18n("Select Accent Color")
        onAccepted: accentField.text = selectedColor.toString().slice(0, 7)
    }
}
