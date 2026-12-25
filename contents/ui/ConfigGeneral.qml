// ConfigGeneral.qml — Clock & Weather settings
// Fix: weatherTempUnit is String in schema ("C"/"F"), not Int
//      cfg_ properties must be declared as correct type, not alias to wrong type
import QtQuick
import "../config" as IslandConfig
import QtQuick.Controls as QC
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }

    // ── cfg_ bindings (names MUST match schema entry names exactly) ──
    property alias cfg_powerSavingMode:       powerMode.currentIndex
    property alias cfg_clockUse24h:            use24hSwitch.checked
    property alias cfg_clockShowSeconds:       showSecondsSwitch.checked
    property alias cfg_showWeatherWidget:      weatherSwitch.checked
    property alias cfg_weatherLocation:        locationField.text
    property alias cfg_weatherRefreshInterval: weatherIntervalSpin.value

    // weatherTempUnit is String ("C" / "F") — cannot alias to ComboBox.currentIndex
    // Use explicit string property instead
    property string cfg_weatherTempUnit: "C"
    property bool   unsavedChanges:      liveSync.unsavedChanges

    function saveConfig() {
        liveSync.commitSaved()
    }

    LiveConfigSync {
        id: liveSync
        objectName: "generalSync"
        targetPage: page
        deferredKeys: ["weatherLocation"]
        keys: [
            "powerSavingMode", "clockUse24h", "clockShowSeconds",
            "showWeatherWidget", "weatherLocation",
            "weatherTempUnit", "weatherRefreshInterval"
        ]
    }

    onCfg_weatherTempUnitChanged: {
        tempUnitCombo.currentIndex = (cfg_weatherTempUnit === "F" ? 1 : 0)
    }

    Kirigami.FormLayout {
        QC.ComboBox {
            implicitContentWidthPolicy: QC.ComboBox.WidestText
            implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
            id: powerMode
            Kirigami.FormData.label: translations.i18n("Power saving")
            model: [translations.i18n("On battery"), translations.i18n("Always"), translations.i18n("Never")]
        }

        QC.Label {
            Layout.maximumWidth: 320
            wrapMode: Text.WordWrap
            text: translations.i18n("Disables animations, the waveform and scrolling titles, and checks system status at most once every 10 seconds.")
        }

        // ── Clock ─────────────────────────────────────────────────
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: translations.i18n("🕐  Clock")
        }

        QC.Switch {
            id: use24hSwitch
            Kirigami.FormData.label: translations.i18n("24-hour format")
        }

        QC.Switch {
            id: showSecondsSwitch
            Kirigami.FormData.label: translations.i18n("Show seconds")
        }

        // ── Weather ───────────────────────────────────────────────
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: translations.i18n("☁️  Weather")
        }

        QC.Switch {
            id: weatherSwitch
            Kirigami.FormData.label: translations.i18n("Show weather widget")
        }

        QC.TextField {
            id: locationField
            placeholderText: translations.i18n("Leave empty for auto-detect (by IP)")
            Kirigami.FormData.label: translations.i18n("Location")
            Layout.preferredWidth: 240
            enabled: weatherSwitch.checked
        }

        // Temperature unit: ComboBox synced to String schema key
        QC.ComboBox {
            implicitContentWidthPolicy: QC.ComboBox.WidestText
            implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
            id: tempUnitCombo
            Kirigami.FormData.label: translations.i18n("Temperature unit")
            enabled: weatherSwitch.checked
            model: [translations.i18n("Celsius (°C)"), translations.i18n("Fahrenheit (°F)")]
            Component.onCompleted: {
                currentIndex = page.cfg_weatherTempUnit === "F" ? 1 : 0
            }
            onActivated: {
                page.cfg_weatherTempUnit = currentIndex === 1 ? "F" : "C"
            }
        }

        QC.SpinBox {
            id: weatherIntervalSpin
            from: 1; to: 120; stepSize: 5
            editable: true
            Kirigami.FormData.label: translations.i18n("Refresh interval (minutes)")
            enabled: weatherSwitch.checked
            validator: RegularExpressionValidator { regularExpression: /^\s*\d+\s*.*$/ }
            textFromValue: function(value) { return translations.i18n("%1 min", value) }
            valueFromText: function(text) {
                const m = String(text).match(/\d+/)
                const parsed = m ? parseInt(m[0], 10) : value
                return Math.max(from, Math.min(to, isNaN(parsed) ? value : parsed))
            }
        }
    }
}
