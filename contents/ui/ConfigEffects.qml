pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QC
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "../config" as IslandConfig

KCM.SimpleKCM {
    id: page
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }
    property alias cfg_animationsEnabled: animations.checked
    property alias cfg_animationSpeed: speed.value
    property alias cfg_animationStyle: styleBox.currentIndex
    property alias cfg_hoverEffects: hoverSwitch.checked
    property alias cfg_popupTransitions: popups.checked
    property alias cfg_mediaTransitions: mediaSwitch.checked
    property alias cfg_scrollTitles: titles.checked
    property alias cfg_showWaveform: waveform.checked
    property alias cfg_waveformStyle: waveformStyle.currentIndex
    property alias cfg_dynamicIsland: dynamicMode.checked
    property alias cfg_volumeIndicator: volumeEvents.checked
    property alias cfg_chargingIndicator: chargingEvents.checked
    property alias cfg_indicatorSeconds: seconds.value
    property bool unsavedChanges: liveSync.unsavedChanges

    function saveConfig() { liveSync.commitSaved() }

    LiveConfigSync {
        id: liveSync
        targetPage: page
        keys: [
            "animationsEnabled", "animationSpeed", "animationStyle", "hoverEffects",
            "popupTransitions", "mediaTransitions", "scrollTitles", "showWaveform",
            "waveformStyle", "dynamicIsland", "volumeIndicator", "chargingIndicator", "indicatorSeconds"
        ]
    }

    IslandMotion {
        id: previewMotion
        config: ({
            powerSavingMode: liveSync.config?.powerSavingMode ?? 2,
            animationsEnabled: page.cfg_animationsEnabled,
            animationSpeed: page.cfg_animationSpeed,
            animationStyle: page.cfg_animationStyle,
            showWaveform: page.cfg_showWaveform,
            waveformStyle: page.cfg_waveformStyle
        })
    }

    IslandPalette {
        id: previewPalette
        mode: liveSync.config?.themeMode ?? "dark"
        customBackground: liveSync.config?.pillBackground ?? ""
        customAccent: liveSync.config?.accentColor ?? ""
    }

    component Choice: QC.ComboBox {
        implicitContentWidthPolicy: QC.ComboBox.WidestText
        implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    }

    Kirigami.FormLayout {
        QC.Switch {
            id: animations
            Kirigami.FormData.label: translations.i18n("Enable animations")
            checked: true
        }

        Choice {
            id: styleBox
            Kirigami.FormData.label: translations.i18n("Animation style")
            enabled: animations.checked
            model: [translations.i18n("Smooth"), translations.i18n("Spring"), translations.i18n("Linear")]
        }

        QC.SpinBox {
            id: speed
            Kirigami.FormData.label: translations.i18n("Animation speed")
            enabled: animations.checked
            from: 50
            to: 200
            stepSize: 10
            value: 100
            textFromValue: function(value) { return translations.i18n("%1%", value) }
        }

        QC.Label {
            Layout.maximumWidth: 320
            wrapMode: Text.WordWrap
            text: previewMotion.powerSaving ? translations.i18n("Power saving is active. Animations are paused.")
                : previewMotion.systemDuration <= 1 ? translations.i18n("Animations are disabled in KDE.")
                : translations.i18n("100% follows KDE’s animation speed. Power saving pauses animations.")
        }

        QC.CheckBox {
            id: hoverSwitch
            text: translations.i18n("Highlight controls on hover")
            checked: true
        }
        QC.CheckBox {
            id: popups
            text: translations.i18n("Animate detail panels")
            enabled: animations.checked
            checked: true
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: translations.i18n("Media")
        }
        QC.CheckBox {
            id: mediaSwitch
            text: translations.i18n("Animate track and cover changes")
            enabled: animations.checked
            checked: true
        }
        QC.CheckBox {
            id: titles
            text: translations.i18n("Scroll long titles")
            enabled: animations.checked
            checked: true
        }
        QC.CheckBox {
            id: waveform
            text: translations.i18n("Show audio visualizer")
            enabled: animations.checked
            checked: true
        }
        Choice {
            id: waveformStyle
            Kirigami.FormData.label: translations.i18n("Visualizer style")
            enabled: animations.checked && waveform.checked
            model: [translations.i18n("Mirrored bars"), translations.i18n("Dots"), translations.i18n("Fine lines")]
        }
        RowLayout {
            spacing: 12
            Item {
                Layout.preferredWidth: 168
                Layout.preferredHeight: 42
                IslandSurface {
                    anchors.fill: parent
                    baseColor: previewPalette.background
                    light: previewPalette.light
                    radius: liveSync.config?.pillBorderRadius ?? previewPalette.defaultPreset.radius
                    opacity: liveSync.config?.pillOpacity ?? previewPalette.defaultPreset.opacity
                    shading: liveSync.config?.surfaceGradient ?? true
                    outline: liveSync.config?.surfaceBorder ?? true
                    shadow: liveSync.config?.surfaceShadow ?? true
                }
                MediaWaveform {
                    anchors.centerIn: parent
                    width: 124
                    height: 28
                    visible: previewMotion.waveform
                    motion: previewMotion
                    foreground: previewPalette.foreground
                    accent: previewPalette.accent
                    active: visible && demo.running
                    live: false
                    bands: []
                }
                Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: previewPalette.accent
                    anchors.verticalCenter: parent.verticalCenter
                    x: demo.running ? parent.width - width - 14 : 14
                    Behavior on x {
                        NumberAnimation { duration: previewMotion.duration(450); easing.type: previewMotion.spatialEasing; easing.overshoot: 1 }
                    }
                }
            }
            QC.Button {
                objectName: "previewEffects"
                text: translations.i18n("Preview")
                enabled: previewMotion.enabled && !demo.running
                onClicked: demo.restart()
            }
            Timer {
                id: demo
                interval: Math.max(1200, previewMotion.duration(600))
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: translations.i18n("Dynamic Island")
        }
        QC.Switch {
            id: dynamicMode
            Kirigami.FormData.label: translations.i18n("Temporary indicators")
            checked: true
        }
        QC.CheckBox {
            id: volumeEvents
            text: translations.i18n("Volume and mute")
            enabled: dynamicMode.checked
            checked: true
        }
        QC.CheckBox {
            id: chargingEvents
            text: translations.i18n("Charger connected or disconnected")
            enabled: dynamicMode.checked
            checked: true
        }
        QC.SpinBox {
            id: seconds
            Kirigami.FormData.label: translations.i18n("Display time")
            enabled: dynamicMode.checked && (volumeEvents.checked || chargingEvents.checked)
            from: 1
            to: 8
            value: 2
            textFromValue: function(value) { return translations.i18n("%1 s", value) }
        }
        QC.Label {
            Layout.maximumWidth: 320
            wrapMode: Text.WordWrap
            text: translations.i18n("Indicators use the volume and battery modules enabled under Modules. Click an indicator to dismiss it.")
        }
    }
}
