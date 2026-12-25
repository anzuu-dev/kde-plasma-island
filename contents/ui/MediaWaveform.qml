pragma ComponentBehavior: Bound
import QtQuick

// Default bars map directly to FFT ranges. Other styles resample the same spectrum.
Item {
    id: wave
    required property IslandMotion motion
    required property color accent
    required property color foreground
    required property bool active
    required property bool live
    required property var bands
    property real phase: 0
    readonly property int style: motion.config?.waveformStyle ?? 0
    readonly property int count: style === 1 ? 19 : style === 2 ? 37 : 29
    readonly property real pitch: width / count
    opacity: active ? 1 : 0.48
    Behavior on opacity { NumberAnimation { duration: wave.motion.standard; easing.type: wave.motion.easing } }

    NumberAnimation on phase {
        from: 0
        to: Math.PI * 2
        duration: wave.motion.loopDuration(3600)
        loops: Animation.Infinite
        running: wave.active && !wave.live
    }

    Repeater {
        model: wave.count
        Rectangle {
            id: bar
            required property int index
            readonly property real t: index / (wave.count - 1)
            readonly property real envelope: 0.72 + Math.sin(t * Math.PI) * 0.28
            readonly property real level: {
                if (!wave.active) return 0.22 + 0.12 * Math.cos(index * 1.9)
                if (!wave.live) {
                    const pulse = Math.sin(phaseOffset + wave.phase * 2)
                    const ripple = Math.cos(index * 1.65 - wave.phase * 3)
                    return 0.14 + 0.62 * Math.abs(0.6 * pulse + 0.4 * ripple)
                }
                const band = t * Math.max(0, wave.bands.length - 1)
                const i = Math.floor(band)
                const a = wave.bands[i] || 0
                const b = wave.bands[Math.min(i + 1, wave.bands.length - 1)] || 0
                return Math.pow(Math.max(0, Math.min(1, a + (b - a) * (band - i))), 0.8)
            }
            readonly property real phaseOffset: index * 0.79 + Math.sin(index * 1.27)
            width: Math.max(1, wave.pitch * (wave.style === 2 ? 0.45 : 0.68))
            x: (index + 0.5) * wave.pitch - width / 2
            readonly property real amplitude: width + (wave.height * 0.96 - width) * level * envelope
            readonly property real offset: wave.active ? level - 0.5 : 0.16 * Math.sin(index * 0.8)
            y: (wave.height - height) / 2 + (wave.style === 1 ? offset * wave.height * 0.65 : 0)
            Behavior on y {
                enabled: wave.style === 1 && wave.motion.enabled && (wave.live || !wave.active)
                NumberAnimation { duration: Math.min(110, wave.motion.quick); easing.type: Easing.OutQuad }
            }
            height: wave.style === 1 ? width : Math.max(width, amplitude)
            radius: width / 2
            color: Qt.tint(wave.accent, Qt.rgba(wave.foreground.r, wave.foreground.g, wave.foreground.b, 0.08 + t * 0.36))
            Behavior on height {
                enabled: wave.motion.enabled && (wave.live || !wave.active)
                NumberAnimation { duration: Math.min(110, wave.motion.quick); easing.type: Easing.OutQuad }
            }
            Behavior on color { ColorAnimation { duration: wave.motion.standard; easing.type: wave.motion.easing } }
        }
    }
}
