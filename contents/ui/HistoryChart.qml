pragma ComponentBehavior: Bound
import QtQuick

Canvas {
    id: graph
    required property var history
    required property string metric
    required property color primary
    required property color secondary
    required property color ink
    readonly property bool network: metric === "network"
    readonly property string field: network ? "rx" : metric
    readonly property real minimum: metric === "temp" ? Math.min(0, ...history.map(p => p.temp ?? 0)) : 0
    readonly property real maximum: {
        if (network) {
            const peak = Math.max(0, ...history.map(p => Math.max(p.rx ?? 0, p.tx ?? 0)))
            const unit = peak >= 1048576 ? 1048576 : 1024
            return Math.max(1, Math.ceil(peak / unit)) * unit
        }
        if (metric === "temp") return Math.max(100, ...history.map(p => p.temp ?? 0))
        return 100
    }
    readonly property real elapsed: history.length > 1 ? history[history.length - 1].time - history[0].time : 0
    onHistoryChanged: requestPaint()
    onMetricChanged: requestPaint()
    onPrimaryChanged: requestPaint()
    onSecondaryChanged: requestPaint()
    onInkChanged: requestPaint()
    onAvailableChanged: if (available) requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const w = width - 10
        const h = height - 12
        ctx.translate(5, 6)
        ctx.lineWidth = 1
        ctx.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.12)
        ctx.beginPath()
        for (let i = 0; i <= 4; ++i) {
            ctx.moveTo(0, h * i / 4)
            ctx.lineTo(w, h * i / 4)
        }
        ctx.stroke()
        if (!history.length) return
        function drawSeries(key, tint) {
            const gradient = ctx.createLinearGradient(0, 0, 0, h)
            gradient.addColorStop(0, Qt.rgba(tint.r, tint.g, tint.b, 0.29))
            gradient.addColorStop(1, Qt.rgba(tint.r, tint.g, tint.b, 0.015))
            ctx.lineJoin = "round"
            ctx.lineCap = "round"
            ctx.lineWidth = 2
            ctx.strokeStyle = tint
            let start = -1, lastX = 0, lastY = 0
            function endSegment() {
                if (start < 0) return
                ctx.stroke()
                ctx.lineTo(lastX, h)
                ctx.lineTo(start, h)
                ctx.closePath()
                ctx.fillStyle = gradient
                ctx.fill()
                ctx.beginPath()
                ctx.arc(lastX, lastY, 3, 0, Math.PI * 2)
                ctx.fillStyle = tint
                ctx.fill()
                start = -1
            }
            for (const point of history) {
                const value = point[key]
                if (point.gap || !Number.isFinite(value)) endSegment()
                if (!Number.isFinite(value)) continue
                lastX = elapsed > 0 ? w * (point.time - history[0].time) / elapsed : w
                lastY = h * (maximum - value) / (maximum - minimum)
                if (start < 0) {
                    start = lastX
                    ctx.beginPath()
                    ctx.moveTo(lastX, lastY)
                } else ctx.lineTo(lastX, lastY)
            }
            endSegment()
        }
        drawSeries(field, primary)
        if (network) drawSeries("tx", secondary)
    }
}
