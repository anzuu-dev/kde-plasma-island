import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    readonly property Translations strings: Translations { id: translations }
    ConfigCategory {
        name:   translations.i18n("General")
        icon:   "configure"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name:   translations.i18n("Appearance")
        icon:   "preferences-desktop-color"
        source: "ConfigAppearance.qml"
    }
    ConfigCategory {
        name:   translations.i18n("Animations & Effects")
        icon:   "preferences-desktop-effects"
        source: "ConfigEffects.qml"
    }
    ConfigCategory {
        name:   translations.i18n("Modules")
        icon:   "view-grid"
        source: "ConfigModules.qml"
    }
}
