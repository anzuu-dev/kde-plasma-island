import QtQuick

// One timestamp per poll. A null reading is a gap, even when other metrics are valid.
QtObject {
    id: monitor
    property var history: []
    property var previousCpu: null
    property var previousNetwork: null
    property var interfaces: []
    property string sensor: ""
    property var sensors: []
    readonly property var latest: history.length ? history[history.length - 1] : null

    function reset() {
        history = []
        previousCpu = previousNetwork = null
        interfaces = []
        sensor = ""
        sensors = []
    }

    function cpuLoad(field) {
        const last = previousCpu
        previousCpu = null
        if (!/^\d+ \d+$/.test(field)) return null
        const [idle, total] = field.split(" ").map(Number)
        if (total <= 0 || idle > total) return null
        previousCpu = {idle, total}
        if (!last) return null
        const elapsed = total - last.total
        const resting = idle - last.idle
        return elapsed > 0 && resting >= 0 && resting <= elapsed
            ? Math.round(100 * (elapsed - resting) / elapsed) : null
    }

    function networkRates(field, point) {
        const last = previousNetwork
        previousNetwork = null
        interfaces = []
        if (!field) return
        const counters = {}
        for (const token of field.trim().split(/\s+/)) {
            const match = /^([a-zA-Z0-9_.-]+):(\d+):(\d+)$/.exec(token)
            if (!match || match[1] in counters) return
            counters[match[1]] = {rx: Number(match[2]), tx: Number(match[3])}
        }
        const names = Object.keys(counters).sort()
        interfaces = names
        previousNetwork = {time: point.time, counters}
        if (!last || names.length !== Object.keys(last.counters).length) return
        const seconds = (point.time - last.time) / 1000
        if (seconds <= 0) return
        let rx = 0, tx = 0
        for (const name of names) {
            const old = last.counters[name]
            const current = counters[name]
            if (!old || current.rx < old.rx || current.tx < old.tx) return
            rx += current.rx - old.rx
            tx += current.tx - old.tx
        }
        point.rx = rx / seconds
        point.tx = tx / seconds
    }

    function sample(fields, timestamp, interval, detailed = true) {
        const last = latest
        if (last && timestamp <= last.time) reset()
        // Do not average across a sleep/resume or a long interruption.
        const gap = last && timestamp - last.time > interval * 2500
        if (gap) previousCpu = previousNetwork = null
        const point = {time: timestamp, gap: !!gap, cpu: cpuLoad(fields[0] ?? ""),
                       ram: null, used: null, total: null, temp: null, rx: null, tx: null}
        const memory = /^(\d+) (\d+) (\d+)$/.exec(fields[1] ?? "")
        if (memory && +memory[3] > 0 && +memory[2] <= +memory[3] && +memory[1] <= 100) {
            point.ram = Number(memory[1])
            point.used = Number(memory[2])
            point.total = Number(memory[3])
        }
        const readings = (fields[2] ?? "").trim().split(" ")
        const valid = /^-?\d+$/.test(readings[0]) && !!readings[1]
        sensor = valid ? readings[1] : ""
        if (valid) point.temp = Number(readings[0])
        sensors = valid && detailed ? readings.slice(2).filter(s => /^[\w.-]+:-?\d+$/.test(s)).map(s => {
            const [label, value] = s.split(":")
            return {label: label.replace(/_/g, " "), value: Number(value)}
        }) : []
        networkRates(fields[3], point)
        history = history.slice(-59).concat([point])
    }
}
