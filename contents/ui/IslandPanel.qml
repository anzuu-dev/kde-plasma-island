pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: fullRep
    required property var settings
    readonly property real uiScale: settings.cfgScale
    readonly property int hPad: Math.round(16 * uiScale)
    readonly property int vPad: Math.round(5 * uiScale)
    readonly property bool powerSaving: panelMotion.powerSaving

    IslandMotion {
        id: panelMotion
        watchCharger: config.showStatusWidget && config.statusShowBattery
        config: fullRep.settings.config
    }

    IslandDetails {
        id: details
        objectName: "islandDetails"
        pillSurface: pill
        clock: clockWidget
        media: mediaWidget
        weather: weatherWidget
        status: statusWidget
        settings: fullRep.settings
        motion: panelMotion
    }

    // A tap on the host panel may leave the dialog focused on Wayland.
    // Observe it passively and let the tapped module switch sections first.
    TapHandler {
        id: outsideTap
        enabled: details.visible
        property int pressedRequest: -1
        onPressedChanged: if (pressed) pressedRequest = details.requestId
        onTapped: {
            const request = pressedRequest
            Qt.callLater(() => {
                if (details.visible && details.requestId === request) details.dismiss()
            })
        }
    }

    // Fit the height first. Drop the waveform before shrinking text and buttons.
    readonly property real naturalWidth: contentArea.naturalWidth + 2 * hPad + 16
    readonly property real naturalHeight: contentArea.height + 2 * vPad
    readonly property real heightFit: height > 0 ? Math.min(1, height / naturalHeight) : 1
    readonly property bool compactMedia: width > 0 && width < naturalWidth * heightFit * 0.97
    readonly property real fittedWidth: (contentArea.compactWidth + 2 * hPad) * frame.scale
    implicitWidth: Math.min(Screen.width > 0 ? Screen.width : 1920,
                            Math.ceil(naturalWidth) + (settings.fullWidth ? 220 : 0))
    implicitHeight: Math.max(36, Math.round(54 * uiScale))
    Layout.fillWidth: settings.fullWidth
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.minimumWidth: Math.min(implicitWidth, Math.max(120, Math.ceil(naturalWidth * 0.45)))
    Layout.minimumHeight: Math.min(28, implicitHeight)
    Layout.maximumHeight: implicitHeight

    Item {
        id: frame
        anchors.centerIn: parent
        width: fullRep.width / fullRep.heightFit
        height: fullRep.naturalHeight
        scale: Math.min(fullRep.heightFit, fullRep.width / Math.max(1, contentArea.compactWidth + 2 * fullRep.hPad + 16))

        // Keep the surface separate so opacity never fades the controls.
        IslandSurface {
            id: pill
            objectName: "islandSurface"
            anchors.centerIn: parent
            readonly property real restingWidth: contentArea.width + 2 * fullRep.hPad
            readonly property real eventWidth: Math.min(indicator.implicitWidth, frame.width - 16)
            // Fade the controls before moving the capsule edge across them.
            readonly property real resizeProgress: Math.max(0, (indicator.progress - 0.15) / 0.85)
            width: restingWidth + (Math.max(0, eventWidth) - restingWidth) * resizeProgress
            height: fullRep.naturalHeight
            scale: 1 + 0.018 * Math.sin(indicator.progress * Math.PI)
            radius:  Math.round(fullRep.settings.pillRadius * fullRep.uiScale)
            baseColor: fullRep.settings.bgColor
            shading: fullRep.settings.config.surfaceGradient ?? true
            outline: fullRep.settings.config.surfaceBorder ?? true
            shadow: fullRep.settings.config.surfaceShadow ?? true
            light: fullRep.settings.isLight
            opacity: fullRep.settings.pillOpacity
        }

        // 3-Zone Content Area or Ordered Row (driven by widgetOrder config)
        Item {
            id: contentArea
            property bool layoutReady: false
            Component.onCompleted: Qt.callLater(() => layoutReady = true)
            enabled: !indicator.active && opacity > 0.5
            opacity: Math.max(0, 1 - indicator.progress * 3.2)
            scale: 0.96 + 0.04 * opacity
            readonly property real gap: Math.round(9 * fullRep.uiScale)

            readonly property var defaultOrder: ["clock", "weather", "workspace", "media", "status"]
            readonly property var defaultZones: ({
                "clock": "left", "weather": "left", "workspace": "left", "media": "center", "status": "right"
            })
            readonly property var parsedOrder: {
                const raw = (fullRep.settings.config.widgetOrder || "").split(",").map(s => s.trim()).filter(s => s !== "")
                const valid = { "clock": true, "weather": true, "workspace": true, "media": true, "status": true }
                const seen = {}
                const out = []
                for (let i = 0; i < raw.length; i++) {
                    if (valid[raw[i]] && !seen[raw[i]]) {
                        seen[raw[i]] = true
                        out.push(raw[i])
                    }
                }
                for (let i = 0; i < defaultOrder.length; i++) {
                    if (!seen[defaultOrder[i]]) {
                        seen[defaultOrder[i]] = true
                        out.push(defaultOrder[i])
                    }
                }
                return out
            }
            readonly property var parsedZones: {
                const map = { "clock": defaultZones["clock"], "weather": defaultZones["weather"],
                              "workspace": defaultZones["workspace"], "media": defaultZones["media"],
                              "status": defaultZones["status"] }
                const validZ = { "left": true, "center": true, "right": true }
                const raw = (fullRep.settings.config.widgetZones || "").split(",")
                for (let i = 0; i < raw.length; i++) {
                    const pair = raw[i].split(":")
                    if (pair.length === 2) {
                        const k = pair[0].trim()
                        const z = pair[1].trim()
                        if (map[k] !== undefined && validZ[z]) map[k] = z
                    }
                }
                return map
            }

            // Compute positions, divider geometry, and compactWidth in one unified pass
            readonly property var layoutPlan: plan(false)
            readonly property real naturalWidth: plan(true).compactWidth

            function plan(natural) {
                const infoMap = {
                    "clock":     { vis: true,                  w: clockWidget.implicitWidth },
                    "weather":   { vis: weatherWidget.showWidget,   w: weatherWidget.implicitWidth },
                    "workspace": { vis: workspaceWidget.showWidget, w: workspaceWidget.implicitWidth },
                    "media":     { vis: natural ? mediaWidget.shouldShow : mediaWidget.visible,
                                     w: natural ? mediaWidget.naturalWidth : mediaWidget.implicitWidth },
                    "status":    { vis: statusWidget.visible,  w: statusWidget.implicitWidth }
                }

                const visKeys = []
                for (let i = 0; i < parsedOrder.length; i++) {
                    const k = parsedOrder[i]
                    if (infoMap[k] && infoMap[k].vis) visKeys.push(k)
                }

                const needsDiv = (a, b) => !((a === "weather" && b === "workspace") || (a === "workspace" && b === "weather"))

                // Helper to lay out a tight sequence of keys with internal gaps and dividers
                function packGroup(keys) {
                    const rel = {}
                    const divs = []
                    let rx = 0
                    for (let i = 0; i < keys.length; i++) {
                        const k = keys[i]
                        if (i > 0) {
                            if (needsDiv(keys[i - 1], k)) {
                                divs.push(rx + gap)
                                rx += gap * 2 + 1
                            } else {
                                rx += gap
                            }
                        }
                        rel[k] = rx
                        rx += infoMap[k].w
                    }
                    return { rel: rel, divs: divs, w: rx, keys: keys }
                }

                // Calculate tight sequential layout (compact mode & 1.0x width measurement)
                const packedAll = packGroup(visKeys)
                const tightWidth = packedAll.w

                if (!fullRep.settings.fullWidth) {
                    return { x: packedAll.rel, divs: packedAll.divs, compactWidth: tightWidth }
                }

                // 3-Zone layout driven explicitly by parsedZones (Left | Center | Right)
                const leftKeys = [], centerKeys = [], rightKeys = []
                for (let i = 0; i < visKeys.length; i++) {
                    const k = visKeys[i]
                    const z = parsedZones[k] || "left"
                    if (z === "left") leftKeys.push(k)
                    else if (z === "center") centerKeys.push(k)
                    else rightKeys.push(k)
                }

                const leftG   = packGroup(leftKeys)
                const centerG = packGroup(centerKeys)
                const rightG  = packGroup(rightKeys)

                const minZoneCount = (leftKeys.length > 0 ? 1 : 0) + (centerKeys.length > 0 ? 1 : 0) + (rightKeys.length > 0 ? 1 : 0)
                const minFullW = leftG.w + centerG.w + rightG.w + Math.max(0, minZoneCount - 1) * gap
                if (natural) return { compactWidth: minFullW }
                const availW = Math.max(minFullW, frame.width - fullRep.hPad * 2 - 16)

                const leftX   = 0
                const rightX  = rightKeys.length > 0 ? Math.max(leftG.w + (leftKeys.length > 0 ? gap : 0), availW - rightG.w) : availW
                const minMid  = leftKeys.length > 0 ? (leftX + leftG.w + gap) : 0
                const maxMid  = rightKeys.length > 0 ? (rightX - gap - centerG.w) : (availW - centerG.w)
                const centerX = centerKeys.length > 0 ? Math.max(minMid, Math.min(maxMid, (availW - centerG.w) / 2)) : 0

                const fullX = {}
                const fullDivs = []
                function emitZone(g, baseX) {
                    for (let i = 0; i < g.keys.length; i++) fullX[g.keys[i]] = baseX + g.rel[g.keys[i]]
                    for (let d = 0; d < g.divs.length; d++) fullDivs.push(baseX + g.divs[d])
                }
                emitZone(leftG, leftX)
                emitZone(centerG, centerX)
                emitZone(rightG, rightX)

                return { x: fullX, divs: fullDivs, compactWidth: minFullW }
            }

            readonly property real compactWidth: layoutPlan.compactWidth

            width:  fullRep.settings.fullWidth
                    ? Math.max(compactWidth, frame.width - fullRep.hPad * 2 - 16)
                    : compactWidth
            height: Math.max(clockWidget.implicitHeight, weatherWidget.implicitHeight,
                             workspaceWidget.implicitHeight, mediaWidget.implicitHeight,
                             statusWidget.implicitHeight)
            anchors.centerIn: parent

            // Vertical dividers placed dynamically between separated modules
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    width: 1
                    height: Math.round(16 * fullRep.uiScale)
                    color: fullRep.settings.dividerCol
                    visible: index < contentArea.layoutPlan.divs.length
                    x: visible ? contentArea.layoutPlan.divs[index] : 0
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on x {
                        enabled: contentArea.layoutReady && panelMotion.enabled
                        NumberAnimation { duration: panelMotion.standard; easing.type: panelMotion.easing }
                    }
                }
            }

            ClockWidget {
                id: clockWidget
                onDetailsRequested: details.toggle("calendar", clockWidget)
                config: fullRep.settings.config
                isLight: fullRep.settings.isLight
                foreground: fullRep.settings.fgColor
                uiScale: fullRep.uiScale
                x: contentArea.layoutPlan.x["clock"] || 0
                anchors.verticalCenter: parent.verticalCenter
                Behavior on x {
                    enabled: contentArea.layoutReady && panelMotion.enabled
                    NumberAnimation { duration: panelMotion.standard; easing.type: panelMotion.easing }
                }
            }

            WeatherWidget {
                id: weatherWidget
                motion: panelMotion
                config: fullRep.settings.config
                onDetailsRequested: details.toggle("weather", weatherWidget)
                isLight: fullRep.settings.isLight
                foreground: fullRep.settings.fgColor
                uiScale: fullRep.uiScale
                x: contentArea.layoutPlan.x["weather"] || 0
                anchors.verticalCenter: parent.verticalCenter
                Behavior on x {
                    enabled: contentArea.layoutReady && panelMotion.enabled
                    NumberAnimation { duration: panelMotion.standard; easing.type: panelMotion.easing }
                }
            }

            WorkspaceWidget {
                id: workspaceWidget
                accent: fullRep.settings.accent
                config: fullRep.settings.config
                motion: panelMotion
                isLight: fullRep.settings.isLight
                foreground: fullRep.settings.fgColor
                uiScale: fullRep.uiScale
                x: contentArea.layoutPlan.x["workspace"] || 0
                anchors.verticalCenter: parent.verticalCenter
                Behavior on x {
                    enabled: contentArea.layoutReady && panelMotion.enabled
                    NumberAnimation { duration: panelMotion.standard; easing.type: panelMotion.easing }
                }
            }

            MediaWidget {
                id: mediaWidget
                config: fullRep.settings.config
                onDetailsRequested: anchor => details.toggle("media", anchor)
                baseAccent: fullRep.settings.accent
                compact: fullRep.compactMedia
                motion: panelMotion
                isLight: fullRep.settings.isLight
                foreground: fullRep.settings.fgColor
                uiScale: fullRep.uiScale
                x: contentArea.layoutPlan.x["media"] || 0
                anchors.verticalCenter: parent.verticalCenter
                Behavior on x {
                    enabled: contentArea.layoutReady && panelMotion.enabled
                    NumberAnimation { duration: panelMotion.standard; easing.type: panelMotion.easing }
                }
            }

            StatusWidget {
                id: statusWidget
                accent: fullRep.settings.accent
                config: fullRep.settings.config
                sensorDetails: details.section === "temp" && details.visible
                connectionPage: details.section
                onConnectivityRequested: (page, anchor) => details.toggle(page, anchor)
                onMetricRequested: (metric, anchor) => details.toggle(metric, anchor)
                onVolumeDetailsRequested: anchor => details.toggle("volume", anchor)
                onBatteryDetailsRequested: anchor => details.toggle("battery", anchor)
                motion: panelMotion
                isLight: fullRep.settings.isLight
                foreground: fullRep.settings.fgColor
                uiScale: fullRep.uiScale
                x: contentArea.layoutPlan.x["status"] || 0
                anchors.verticalCenter: parent.verticalCenter
                Behavior on x {
                    enabled: contentArea.layoutReady && panelMotion.enabled
                    NumberAnimation { duration: panelMotion.standard; easing.type: panelMotion.easing }
                }
            }
        }

        DynamicIsland {
            id: indicator
            objectName: "dynamicIsland"
            anchors.centerIn: parent
            settings: fullRep.settings
            motion: panelMotion
            blocked: details.visible
            nativeVolume: statusWidget.liveVolume
            volume: statusWidget.volumePercent
            muted: statusWidget.volumeMuted
            nativePower: !!statusWidget.nativeBattery
            batteryPercent: statusWidget.batteryPercent
            power: nativePower ? (statusWidget.nativeBattery.pluggedIn ? 1 : 0)
                : statusWidget.batteryPercent < 0 ? -1
                : statusWidget.batteryState === "discharging" ? 0
                : ["charging", "full", "not charging"].includes(statusWidget.batteryState) ? 1 : -1
            scale: Math.min(1, pill.width / implicitWidth)
        }
    }

    // Keep wheel input at its original position while the capsule contracts.
    MouseArea {
        anchors.fill: parent
        enabled: indicator.active
        cursorShape: Qt.PointingHandCursor
        onClicked: indicator.dismiss()
        onWheel: function(wheel) {
            wheel.accepted = indicator.showingVolume && wheel.angleDelta.y !== 0
            if (wheel.accepted) statusWidget.adjustVolume(wheel.angleDelta.y)
        }
    }
}
