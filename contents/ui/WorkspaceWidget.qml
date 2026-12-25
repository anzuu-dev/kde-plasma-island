// WorkspaceWidget.qml — Plasma Island for KDE Plasma 6
// Native KDE TaskManager integration: 0ms reactivity, zero polling subprocesses, supports Hide Empty Workspaces
pragma ComponentBehavior: Bound
import QtQuick
import "../config" as IslandConfig
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

Item {
    id: root
    required property var config
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }

    readonly property bool showWidget: root.config.showWorkspaceWidget
    readonly property bool hideEmpty:  root.config.workspaceHideEmpty
    property bool isLight: root.config.themeMode === "light"
    property color foreground: isLight ? "#18181b" : "white"
    readonly property bool showTooltips: root.config.showTooltips !== false
    property real uiScale: 1.0
    visible:        showWidget
    implicitWidth:  showWidget ? pillRow.implicitWidth + Math.round(16 * uiScale) : 0
    implicitHeight: Math.round(34 * uiScale)

    property var nonEmptyMap: ({})

    Timer {
        id: nonEmptyDebounce
        interval: 50
        repeat:   false
        onTriggered: root.refreshNonEmpty()
    }

    property var desktopInfo: TaskManager.VirtualDesktopInfo {
        onDesktopIdsChanged: if (root.hideEmpty) root.refreshNonEmpty()
    }

    Loader {
        id: windowTracker
        objectName: "windowTracker"
        active: root.showWidget && root.hideEmpty
        onLoaded: root.refreshNonEmpty()
        onActiveChanged: if (!active) nonEmptyDebounce.stop()
        sourceComponent: Component {
            TaskManager.TasksModel {
                groupMode: TaskManager.TasksModel.GroupDisabled
                onRowsInserted: nonEmptyDebounce.restart()
                onRowsRemoved: nonEmptyDebounce.restart()
                onDataChanged: nonEmptyDebounce.restart()
                onModelReset: nonEmptyDebounce.restart()
            }
        }
    }

    function refreshNonEmpty() {
        const tasksModel = windowTracker.item as TaskManager.TasksModel
        if (!tasksModel || !windowTracker.active) return
        const map = {}
        const n = tasksModel.count
        for (let i = 0; i < n; i++) {
            const idx = tasksModel.index(i, 0)
            const onAll = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsOnAllVirtualDesktops)
            if (onAll) {
                const ids = root.desktopInfo.desktopIds
                for (let j = 0; j < ids.length; j++) map[String(ids[j])] = true
                break
            }
            const vds = tasksModel.data(idx, TaskManager.AbstractTasksModel.VirtualDesktops)
            if (vds && vds.length) {
                for (let j = 0; j < vds.length; j++) map[String(vds[j])] = true
            }
        }
        root.nonEmptyMap = map
    }

    readonly property int currentIndex: {
        const ids = root.desktopInfo.desktopIds || []
        const cur = String(root.desktopInfo.currentDesktop || "")
        const idx = ids.findIndex(id => String(id) === cur)
        return idx >= 0 ? idx : 0
    }

    // TaskManager.VirtualDesktopInfo is read-only in Plasma 6 QML (no desktop switch invokable),
    // so switching desktops uses KWin's D-Bus VirtualDesktopManager via plasma5support executable engine.
    P5Support.DataSource {
        id: kwin
        engine: "executable"
        connectedSources: []
        onNewData: function(source) { disconnectSource(source) }
    }

    function switchTo(index) {
        const ids = root.desktopInfo.desktopIds || []
        if (index < 0 || index >= ids.length) return
        const uuid = String(ids[index] || "")
        // Validate desktop ID characters before shell interpolation
        if (!/^[0-9a-zA-Z_{}-]+$/.test(uuid) || uuid === String(root.desktopInfo.currentDesktop || "")) return
        kwin.connectSource(
            `qdbus6 org.kde.KWin /VirtualDesktopManager ` +
            `org.freedesktop.DBus.Properties.Set ` +
            `org.kde.KWin.VirtualDesktopManager current "${uuid}" >/dev/null 2>&1 &  # ws_${Date.now()}`
        )
    }

    function cycleWorkspace(delta) {
        const ids = root.desktopInfo.desktopIds || []
        if (ids.length <= 1) return
        const visibleIndices = []
        for (let i = 0; i < ids.length; i++) {
            const idStr = String(ids[i])
            if (!root.hideEmpty || i === root.currentIndex || root.nonEmptyMap[idStr]) {
                visibleIndices.push(i)
            }
        }
        const pos = visibleIndices.indexOf(root.currentIndex)
        if (pos < 0) return
        const nextPos = Math.max(0, Math.min(visibleIndices.length - 1, pos + delta))
        root.switchTo(visibleIndices[nextPos])
    }

    // Scroll wheel gesture to cycle workspaces anywhere on widget
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
            if (event.angleDelta.y > 0) root.cycleWorkspace(-1)
            else if (event.angleDelta.y < 0) root.cycleWorkspace(1)
        }
    }

    required property IslandMotion motion
    property color accent: config.accentColor
    readonly property int dotSize: Math.round(24 * uiScale)

    // Follow the actual delegate position, including gaps removed by hide-empty.
    Rectangle {
        id: selection
        objectName: "workspaceSelection"
        readonly property var target: desktops.count ? desktops.itemAt(root.currentIndex) : null
        visible: !!target && target.visible && target.isCurrent
        x: pillRow.x + (target ? target.x : 0)
        anchors.verticalCenter: parent.verticalCenter
        width: root.dotSize
        height: width
        radius: width / 2
        color: Qt.tint(root.foreground, Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.28))
        Behavior on x {
            enabled: root.showWidget && root.motion.enabled
            NumberAnimation {
                duration: root.motion.standard
                easing.type: root.motion.spatialEasing
                easing.overshoot: root.motion.style === 1 ? 1.15 : 0.85
            }
        }
    }

    Row {
        id: pillRow
        anchors.centerIn: parent
        spacing: Math.round(5 * root.uiScale)

        Repeater {
            id: desktops
            model: root.desktopInfo.desktopIds ? root.desktopInfo.desktopIds.length : 0

            Rectangle {
                id: ws
                required property int index
                readonly property string vdId:      String((root.desktopInfo.desktopIds && root.desktopInfo.desktopIds[ws.index]) || "")
                readonly property bool   isCurrent: vdId !== "" && vdId === String(root.desktopInfo.currentDesktop || "")
                readonly property bool   hasWin:    !!root.nonEmptyMap[vdId]
                readonly property int    btnSize:   root.dotSize

                visible: !root.hideEmpty || isCurrent || hasWin

                // Symmetrical circles guarantee zero layout shift and zero overlapping
                width:  visible ? btnSize : 0
                height: btnSize
                radius: btnSize / 2
                opacity: visible ? 1 : 0
                scale: wsArea.pressed ? 0.9 : (wsArea.containsMouse && root.motion.hoverEffects ? 1.06 : 1.0)
                color:  isCurrent
                        ? "transparent"
                        : (root.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.12))

                Behavior on width {
                    enabled: root.showWidget && root.motion.enabled
                    NumberAnimation { duration: root.motion.standard; easing.type: root.motion.easing }
                }
                Behavior on opacity {
                    enabled: root.showWidget && root.motion.enabled
                    NumberAnimation { duration: root.motion.quick; easing.type: root.motion.easing }
                }
                Behavior on scale {
                    enabled: root.showWidget && root.motion.enabled
                    NumberAnimation { duration: root.motion.quick; easing.type: root.motion.spatialEasing }
                }
                Behavior on color { ColorAnimation { duration: root.motion.standard; easing.type: root.motion.easing } }

                IslandFeedback {
                    motion: root.motion
                    hovered: wsArea.containsMouse
                    pressed: wsArea.pressed
                    ink: ws.isCurrent ? (root.isLight ? "white" : "black") : root.foreground
                }

                IslandLabel {
                    anchors.centerIn: parent
                    Behavior on color { ColorAnimation { duration: root.motion.quick; easing.type: root.motion.easing } }
                    text:             ws.index + 1
                    font.pixelSize:   Math.round(11 * root.uiScale)
                    font.weight:      ws.isCurrent ? Font.Bold : Font.DemiBold
                    color:            ws.isCurrent
                                      ? (root.isLight ? "#ffffff" : "#1e1f22")
                                      : (root.isLight ? Qt.rgba(0, 0, 0, 0.76) : Qt.rgba(1, 1, 1, 0.8))
                }

                MouseArea {
                    id:           wsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked: {
                        wsTip.hideToolTip()
                        root.switchTo(ws.index)
                    }

                    PlasmaCore.ToolTipArea {
                        id:           wsTip
                        anchors.fill: parent
                        visible:      root.showTooltips
                        enabled:      root.showTooltips
                        active:       root.showTooltips
                        interactive:  false
                        location:     Plasmoid.location ?? PlasmaCore.Types.Floating
                        textFormat:   Text.PlainText
                        mainText:     (root.desktopInfo.desktopNames && root.desktopInfo.desktopNames[ws.index])
                                      ? translations.i18n("%1 (%2)", root.desktopInfo.desktopNames[ws.index], ws.index + 1)
                                      : translations.i18n("Workspace %1", ws.index + 1)
                    }
                }
            }
        }
    }
}
