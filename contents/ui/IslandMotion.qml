import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    id: motion
    required property var config
    readonly property int powerMode: config?.powerSavingMode ?? 0
    property bool watchCharger: false
    readonly property var batteryModel: batteryLoader.monitor?.hasInternalBatteries ? batteryLoader.monitor : null
    readonly property Loader battery: Loader {
        id: batteryLoader
        readonly property var monitor: item
        active: motion.powerMode === 0 || motion.watchCharger
        source: "BatteryMonitor.qml"
    }
    readonly property bool powerSaving: powerMode === 1 || (powerMode === 0 && !!batteryLoader.monitor?.onBattery)

    // KDE clamps longDuration to 1 ms when desktop animations are disabled.
    property int systemDuration: Kirigami.Units.longDuration
    readonly property bool enabled: systemDuration > 1 && !powerSaving && (config?.animationsEnabled ?? true)
    readonly property int speed: Math.max(50, Math.min(200, config?.animationSpeed ?? 100))
    readonly property real scale: systemDuration / 200 * 100 / speed
    readonly property int style: config?.animationStyle ?? 0
    // Overshoot belongs on position and scale only, never opacity or layout widths.
    readonly property int easing: style === 1 ? Easing.OutQuint : style === 2 ? Easing.Linear : Easing.OutCubic
    readonly property int spatialEasing: style === 1 ? Easing.OutBack : easing
    readonly property bool hoverEffects: config?.hoverEffects ?? true
    readonly property bool popupTransitions: enabled && (config?.popupTransitions ?? true)
    readonly property bool mediaTransitions: enabled && (config?.mediaTransitions ?? true)
    readonly property bool waveform: enabled && (config?.showWaveform ?? true)
    readonly property bool scrollTitles: enabled && (config?.scrollTitles ?? true)
    readonly property int quick: duration(120)
    readonly property int standard: duration(200)
    readonly property int expand: duration(250)

    function duration(ms) {
        return enabled ? Math.max(1, Math.round(ms * scale)) : 0
    }

    // Infinite animations must never run with a zero duration.
    function loopDuration(ms) {
        return Math.max(1, Math.round(ms * scale))
    }
}
