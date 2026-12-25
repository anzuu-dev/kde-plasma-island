pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../contents/ui"

TestCase {
    name: "Widgets"
    visible: true
    when: windowShown
    QtObject {
        id: testConfig
        property int powerSavingMode: 1
        property bool dynamicIsland: true
        property bool volumeIndicator: true
        property bool chargingIndicator: true
        property bool animationsEnabled: true
        property int animationSpeed: 100
        property bool clockUse24h: true
        property bool clockShowSeconds: false
        property bool showWorkspaceWidget: false
        property bool workspaceHideEmpty: false
        property string widgetOrder: ""
        property string widgetZones: ""
        property bool showMediaWidget: false
        property bool mediaAutoHide: true
        property bool showWeatherWidget: false
        property string weatherLocation: "Makassar"
        property string weatherTempUnit: "C"
        property int weatherRefreshInterval: 10
        property string themeMode: "dark"
        property bool albumAccent: false
        property bool showTooltips: false
        property bool showStatusWidget: false
        property bool statusShowNetwork: true
        property bool statusShowBluetooth: true
        property bool statusShowVolume: true
        property bool statusShowBattery: true
        property bool statusShowNetSpeed: false
        property bool statusShowRam: false
        property bool statusShowCpu: false
        property bool statusShowTemp: false
        property bool statusShowActions: false
        property int statusRefreshInterval: 3
        property string accentColor: "#abcdef"
    }

    IslandMotion { id: testMotion; config: testConfig; systemDuration: 200 }
    // Layout tests can see a real desktop player. Keep audio capture idle.
    MediaWidget {
        id: media
        config: testConfig
        motion: testMotion
        _retryBassAfter: Date.now() + 600000
    }
    WeatherWidget { id: weather; config: testConfig; motion: testMotion }
    StatusWidget { id: status; config: testConfig; motion: testMotion }

    Component {
        id: panelComponent
        IslandPanel {
            width: 1200
            height: 54
            settings: QtObject {
                readonly property var config: testConfig
                property real cfgScale: 1
                property bool fullWidth: false
                property int pillRadius: 22
                property real pillOpacity: 0.8
                property color bgColor: "black"
                property color fgColor: "white"
                property color accent: "#abcdef"
                property bool isLight: false
                property color dividerCol: "gray"
            }
        }
    }

    IslandPalette {
        id: testPalette
        mode: "dark"
        customBackground: "#101214"
        customAccent: "#eebb00"
    }

    Component {
        id: workspaceComponent
        WorkspaceWidget {
            motion: testMotion
            config: testConfig
            desktopInfo: QtObject {
                property var desktopIds: ["one", "two", "three"]
                property string currentDesktop: "one"
                property var desktopNames: []
            }
        }
    }

    function cleanup() {
        testConfig.powerSavingMode = 1
        testConfig.animationSpeed = 100
        testConfig.animationsEnabled = true
        testMotion.systemDuration = 200
        testConfig.showMediaWidget = false
        testConfig.mediaAutoHide = true
        testConfig.showWorkspaceWidget = false
        testConfig.workspaceHideEmpty = false
    }

    SignalSpy {
        id: detailsSpy
        target: media
        signalName: "detailsRequested"
    }

    Component {
        id: titleComponent
        MediaTitle {
            title: "Test"
            width: Math.min(implicitWidth, limit)
            foreground: "white"
            uiScale: 1
            scroll: true
            hovered: false
        }
    }

    function test_titleLoop() {
        const line = createTemporaryObject(titleComponent, this)
        const first = findChild(line, "mediaTitle")
        const second = findChild(line, "mediaTitleRepeat")
        verify(!line.moving)
        line.title = "Is It Just Me? (feat. Charlie Puth)"
        tryVerify(() => first.x < -2)
        compare(first.text, line.title)
        verify(first.contentWidth > line.width)
        compare(second.text, line.title)
        compare(second.x - first.x, line.distance)
        const x = first.x
        wait(200)
        verify(first.x < x)
        line.hovered = true
        const held = first.x
        wait(80)
        compare(first.x, held)
        line.hovered = false
        line.scroll = false
        compare(first.x, 0)
        verify(!second.visible)
        line.scroll = true
        tryVerify(() => first.x < 0)
        line.title = "Short"
        tryCompare(first, "x", 0)
        verify(!line.moving)
    }

    function test_artFeedback() {
        testConfig.mediaAutoHide = false
        testConfig.showMediaWidget = true
        const feedback = findChild(media, "artFeedback")
        verify(feedback)
        tryVerify(() => media.visible && media.width > 0)
        const target = feedback.parent
        const size = target.width
        detailsSpy.clear()
        mouseMove(target, 10, 10)
        tryCompare(feedback, "hovered", true)
        mousePress(target, 10, 10)
        compare(feedback.pressed, true)
        compare(feedback.scale, 1)
        compare(target.width, size)
        mouseRelease(target, 10, 10)
        compare(detailsSpy.count, 1)
        compare(feedback.pressed, false)
        testConfig.powerSavingMode = 2
        // Let the waveform enter the row before pressing the cover again.
        // A live player may supply its title while the row is settling.
        tryVerify(() => media.implicitWidth === media.naturalWidth)
        mousePress(target, 10, 10)
        tryCompare(feedback, "scale", 0.94)
        compare(target.width, size)
        mouseRelease(target, 10, 10)
        tryCompare(feedback, "scale", 1)
        compare(detailsSpy.count, 2)
        testConfig.showMediaWidget = false
        testConfig.mediaAutoHide = true
    }

    Component {
        id: eventComponent
        DynamicIsland {
            motion: testMotion
            settings: QtObject {
                readonly property var config: eventConfig
                readonly property real cfgScale: 1
                readonly property color fgColor: "white"
                readonly property color accent: "purple"
                readonly property bool isLight: false
            }
            QtObject {
                id: eventConfig
                property bool showStatusWidget: true
                property bool statusShowVolume: true
                property bool statusShowBattery: true
                property bool dynamicIsland: true
                property bool volumeIndicator: true
                property bool chargingIndicator: true
            }
            volume: -1
            muted: false
            batteryPercent: 82
            power: -1
        }
    }

    function test_dynamicEvents() {
        const event = createTemporaryObject(eventComponent, this)
        event.volume = 20
        event.power = 0
        wait(20)
        verify(!event.active)
        event.volume = 45
        tryCompare(event, "active", true)
        compare(event.activity, "volume")
        compare(event.progress, 1)
        event.dismiss()
        event.muted = true
        tryCompare(event, "active", true)
        event.power = 1
        tryCompare(event, "activity", "power")
        compare(event.batteryIcon, "battery-080-charging-symbolic")
        event.config.chargingIndicator = false
        tryCompare(event, "active", false)
        event.power = 0
        event.volume = -1
        wait(20)
        event.volume = 72
        wait(20)
        verify(!event.active)
        event.blocked = true
        event.volume = 77
        wait(20)
        event.blocked = false
        verify(!event.active)
        event.config.volumeIndicator = false
        event.volume = 80
        wait(20)
        verify(!event.active)
        event.config.volumeIndicator = true
        wait(20)
        verify(!event.active)
        event.volume = 90
        tryCompare(event, "active", true)
        event.config.dynamicIsland = false
        tryCompare(event, "active", false)
    }

    function test_dynamicLayout() {
        testConfig.powerSavingMode = 2
        const panel = createTemporaryObject(panelComponent, this)
        const event = findChild(panel, "dynamicIsland")
        const capsule = findChild(panel, "islandSurface")
        const original = capsule.width
        const preferred = panel.implicitWidth
        event.motion.systemDuration = 200
        event.settings = { config: { showStatusWidget: true, statusShowVolume: true, statusShowBattery: false },
                           cfgScale: 1, fgColor: "white", accent: "purple", isLight: false }
        event.volume = 25
        wait(30)
        event.volume = 50
        tryVerify(() => event.progress > 0 && event.progress < 1)
        tryCompare(event, "progress", 1)
        verify(capsule.width > original)
        compare(panel.implicitWidth, preferred)
        panel.width = 180
        verify(capsule.width <= panel.width)
        panel.width = 1200
        mouseClick(panel, 10, 10)
        tryCompare(event, "active", false)
        tryCompare(capsule, "width", original)
        panel.settings.fullWidth = true
        const full = capsule.width
        event.volume = 75
        tryCompare(event, "progress", 1)
        verify(capsule.width < full)
        wait(1000)
        event.volume = 80
        wait(1400)
        verify(event.active)
        tryCompare(event, "active", false, 1700)
        tryCompare(capsule, "width", full)
    }

    function test_motion() {
        verify(!testMotion.enabled)
        compare(testMotion.standard, 0)
        testConfig.powerSavingMode = 2
        verify(testMotion.enabled)
        compare(testMotion.quick, 120)
        compare(testMotion.standard, 200)
        compare(testMotion.expand, 250)
        verify(media.showWave)
        testConfig.animationSpeed = 200
        compare(testMotion.standard, 100)
        compare(testMotion.loopDuration(1800), 900)
        testConfig.animationSpeed = 50
        compare(testMotion.standard, 400)
        testMotion.systemDuration = 100
        compare(testMotion.standard, 200)
        testMotion.systemDuration = 1
        verify(!testMotion.enabled)
        verify(!media.showWave)
        compare(testMotion.quick, 0)
        testMotion.systemDuration = 200
        testConfig.animationsEnabled = false
        verify(!testMotion.enabled)
        verify(!media.showWave)
        compare(status.pollSeconds, 3)
        testConfig.animationsEnabled = true
        verify(media.showWave)
    }

    ClockWidget { id: clockWidget; config: testConfig; x: 300 }

    function test_clock() {
        const timer = findChild(clockWidget, "clockTimer")
        verify(timer.running)
        verify(timer.interval > 0 && timer.interval <= 60005)
        const midnight = new Date(2026, 5, 4, 0, 4, 5)
        compare(clockWidget.formatTime(midnight), "00:04")
        testConfig.clockUse24h = false
        compare(clockWidget.formatTime(midnight), "12:04 AM")
        testConfig.clockShowSeconds = true
        compare(clockWidget.formatTime(new Date(2026, 5, 4, 12, 4, 5)), "12:04:05 PM")
        verify(timer.interval > 0 && timer.interval <= 1005)
        const before = clockWidget.now.getTime()
        tryVerify(() => clockWidget.now.getTime() > before, 1500)
        clockWidget.visible = false
        verify(!timer.running)
        testConfig.clockUse24h = true
        testConfig.clockShowSeconds = false
        clockWidget.visible = true
        verify(timer.running)
    }

    function test_workspaceSelection() {
        testConfig.powerSavingMode = 2
        const cfg = testConfig
        cfg.showWorkspaceWidget = true
        const workspace = createTemporaryObject(workspaceComponent, this)
        const marker = findChild(workspace, "workspaceSelection")
        tryVerify(() => marker.visible)
        wait(250)
        const start = marker.x
        workspace.desktopInfo.currentDesktop = "three"
        tryVerify(() => marker.x > start && marker.x < start + 58)
        tryCompare(marker, "x", start + 58)
        testConfig.animationsEnabled = false
        workspace.desktopInfo.currentDesktop = "two"
        compare(marker.x, start + 29)
        testConfig.powerSavingMode = 1
        testConfig.animationsEnabled = true
        workspace.desktopInfo.currentDesktop = "one"
        compare(marker.x, start)
        const tracker = findChild(workspace, "windowTracker")
        compare(tracker.item, null)
        cfg.workspaceHideEmpty = true
        verify(tracker.item)
        cfg.workspaceHideEmpty = false
        compare(tracker.item, null)
        // The real window list must not overwrite our simulated desktops.
        tracker.sourceComponent = null
        cfg.workspaceHideEmpty = true
        workspace.nonEmptyMap = {three: true}
        workspace.desktopInfo.currentDesktop = "three"
        marker.target.parent.forceLayout()
        tryCompare(marker, "x", start)
        compare(marker.target.vdId, "three")
        cfg.workspaceHideEmpty = false
        compare(tracker.item, null)
        cfg.showWorkspaceWidget = false
    }

    function test_palette() {
        compare(testPalette.background.toString(), "#101214")
        testPalette.mode = "system"
        verify(testPalette.system)
        verify(testPalette.foreground !== testPalette.background)
        verify(testPalette.accent.a > 0)
        testPalette.mode = "light"
        verify(testPalette.light)
        const saved = testPalette.customBackground
        testPalette.customBackground = testPalette.defaultPreset.bg.toUpperCase()
        compare(testPalette.background.toString(), "#f4f4f5")
        testPalette.customBackground = saved
        compare(testPalette.background.toString(), saved)
        compare(testPalette.accent.toString(), "#eebb00")
        testPalette.mode = "dark"
    }

    function test_popupTheme() {
        testConfig.showMediaWidget = true
        testConfig.mediaAutoHide = false
        const panel = createTemporaryObject(panelComponent, this)
        const pill = findChild(panel, "islandSurface")
        const popup = findChild(panel, "islandDetails")
        const surface = findChild(popup.mainItem, "detailsSurface")
        popup.media.detailsRequested(popup.media)
        tryCompare(popup, "visible", true)
        for (const light of [false, true]) {
            panel.settings.isLight = light
            panel.settings.bgColor = light ? "#fafafa" : "#203341"
            panel.settings.fgColor = light ? "#222222" : "#ffffff"
            panel.settings.pillRadius = light ? 13 : 21
            panel.settings.accent = light ? "#145f60" : "#85e8b2"
            for (const opacity of [0.82, 0, 1]) {
                panel.settings.pillOpacity = opacity
                for (const key of ["baseColor", "light", "radius", "opacity", "shading", "outline", "shadow"])
                    compare(surface[key], pill[key], key)
                compare(popup.mainItem.opacity, 1)
                compare(popup.ink, panel.settings.fgColor)
                compare(popup.accent, panel.settings.accent)
            }
        }
        popup.dismiss()
    }

    function test_panel() {
        const cfg = testConfig
        cfg.mediaAutoHide = false
        cfg.showMediaWidget = true
        const panel = createTemporaryObject(panelComponent, this)
        verify(panel)
        findChild(panel, "islandDetails").media._retryBassAfter = Date.now() + 600000
        wait(350)
        verify(panel.powerSaving)
        verify(!media.useFallback)
        const popup = findChild(panel, "islandDetails")
        verify(popup)
        popup.media.detailsRequested(popup.media)
        tryCompare(popup, "visible", true)
        compare(popup.section, "media")
        popup.media.detailsRequested(popup.media)
        tryCompare(popup, "visible", false)
        const savedWidth = panel.naturalWidth
        cfg.powerSavingMode = 2
        if (popup.motion.enabled)
            tryVerify(() => panel.naturalWidth > savedWidth + 100)
        else
            compare(panel.naturalWidth, savedWidth)
        verify(!panel.powerSaving)
        for (const zones of [false, true]) {
            panel.settings.fullWidth = zones
            for (const w of [1200, 250, 180, 1200]) {
                panel.width = w
                wait(50)
                compare(panel.compactMedia, w < 500)
                verify(panel.fittedWidth > 0 && panel.fittedWidth <= w)
                if (w === 1200) tryVerify(() => Math.abs(panel.fittedWidth + 16 - panel.naturalWidth) < 2)
            }
        }
        cfg.powerSavingMode = 0
        wait(50)
        compare(typeof panel.powerSaving, "boolean")
        cfg.showMediaWidget = false
        cfg.mediaAutoHide = true
        cfg.powerSavingMode = 1
    }

    function test_disabledModulesAndKeyboardSwitch() {
        const panel = createTemporaryObject(panelComponent, this, {width: 190, y: 70})
        const popup = findChild(panel, "islandDetails")
        const loader = findChild(popup.mainItem, "detailLoader")
        for (const name of ["media", "weather", "wifi", "bluetooth", "volume", "battery",
                            "cpu", "ram", "temp", "network"]) {
            popup.toggle(name, popup.clock)
            verify(!popup.visible, name)
            compare(loader.item, null)
        }
        verify(!findChild(panel, "statusPollTimer").running)
        testConfig.showMediaWidget = true
        testConfig.mediaAutoHide = false
        popup.toggle("media", popup.media)
        popup.requestActivate()
        tryVerify(() => popup.active)
        popup.toggle("calendar", popup.clock)
        tryVerify(() => loader.item.activeFocus)
        loader.item.pick(new Date(2024, 0, 1))
        keyClick(Qt.Key_Left)
        compare(loader.item.year, 2023)
        compare(loader.item.month, 11)
        compare(loader.item.selected.getDate(), 31)
        keyClick(Qt.Key_Escape)
        tryCompare(popup, "visible", false)
        compare(loader.item, null)
    }

    function test_calendar() {
        const panel = createTemporaryObject(panelComponent, this, {width: 190, y: 70})
        const popup = findChild(panel, "islandDetails")
        const loader = findChild(popup.mainItem, "detailLoader")
        popup.clock.now = new Date(2024, 1, 29, 23, 59)
        mouseClick(popup.clock)
        tryCompare(popup, "section", "calendar")
        const calendar = loader.item
        compare(calendar.objectName, "calendarDetails")
        compare(calendar.selected.getDate(), 29)
        calendar.locale = Qt.locale("en_US")
        compare(calendar.dayAt(0).getDay(), 0)
        calendar.locale = Qt.locale("de_DE")
        compare(calendar.dayAt(0).getDay(), 1)
        compare(calendar.dayAt(calendar.offset + 28).getDate(), 29)
        popup.clock.now = new Date(2024, 2, 1, 0, 0)
        compare(calendar.month, 2)
        compare(calendar.selected.getDate(), 1)
        calendar.pick(new Date(2025, 11, 31))
        calendar.moveMonth(1)
        compare(calendar.year, 2026)
        compare(calendar.month, 0)
        compare(calendar.selected.getDate(), 31)
        calendar.moveMonth(1)
        compare(calendar.selected.getDate(), 28)
        popup.requestActivate()
        tryVerify(() => popup.active)
        tryVerify(() => calendar.activeFocus)
        keyClick(Qt.Key_Right)
        tryCompare(calendar, "month", 2)
        compare(calendar.selected.getDate(), 1)
        keyClick(Qt.Key_Up)
        compare(calendar.selected.getDate(), 22)
        keyClick(Qt.Key_PageUp)
        compare(calendar.month, 0)
        mouseClick(findChild(calendar, "todayButton"))
        verify(calendar.sameDay(calendar.selected, popup.clock.now))
        popup.dismiss()
        compare(loader.item, null)
    }

    Component {
        id: fakeAudio
        QtObject {
            property QtObject speakers: QtObject { property string description: "Speakers" }
            property QtObject phones: QtObject { property string description: "Headphones" }
            property var outputs: [speakers, phones]
            property var sink: outputs[0] ?? null
            property bool muted: false
            property int percent: 33
            property bool writable: true
            property int writes: 0
            function select(device) { sink = device }
            function setPercent(level) { writes++; percent = level }
            function toggleMute() { writes++; muted = !muted }
        }
    }

    function test_audioPopup() {
        const panel = createTemporaryObject(panelComponent, this, {width: 190, y: 70})
        const popup = findChild(panel, "islandDetails")
        const loader = findChild(popup.mainItem, "detailLoader")
        const indicator = findChild(panel, "dynamicIsland")
        const control = findChild(panel, "volumeButton")
        const backend = createTemporaryObject(fakeAudio, this)
        popup.status.audio = backend
        popup.status.config = Object.assign({}, testConfig, {
            showStatusWidget: true, statusShowBattery: false, statusShowNetwork: false, statusShowBluetooth: false
        })
        indicator.settings = {config: popup.status.config, cfgScale: 1, fgColor: "white", accent: "purple", isLight: false}
        verify(indicator.watchVolume)
        wait(40)
        mouseClick(control)
        tryCompare(popup, "section", "volume")
        const slider = findChild(loader.item, "volumeSlider")
        const mute = findChild(loader.item, "muteButton")
        compare(popup.visualParent, control)
        compare(backend.writes, 0)
        compare(slider.value, 33)
        verify(indicator.blocked)
        backend.percent = 64
        compare(slider.value, 64)
        compare(backend.writes, 0)
        mouseClick(slider, slider.width * 0.8, slider.height / 2)
        tryVerify(() => backend.percent > 70 && backend.percent < 95)
        compare(indicator.volume, backend.percent)
        mouseClick(mute)
        verify(backend.muted)
        wait(30)
        verify(!indicator.active)
        verify(popup.visible)
        const list = findChild(loader.item, "outputList")
        tryVerify(() => !!list.itemAtIndex(1))
        const second = list.itemAtIndex(1)
        verify(second)
        mouseClick(second)
        compare(backend.sink, backend.outputs[1])
        verify(second.chosen)
        mousePress(slider, slider.width / 2, slider.height / 2)
        verify(slider.pressed)
        backend.select(backend.outputs[0])
        backend.percent = 38
        const previousWrites = backend.writes
        mouseMove(slider, slider.width * 0.7, slider.height / 2)
        mouseRelease(slider, slider.width * 0.7, slider.height / 2)
        compare(backend.writes, previousWrites)
        compare(slider.value, 38)
        verify(!second.chosen)
        backend.percent = 98
        popup.status.adjustVolume(1)
        compare(backend.percent, 100)
        verify(!backend.muted)
        backend.writable = false
        verify(!slider.enabled)
        backend.outputs = []
        backend.sink = null
        backend.percent = -1
        verify(!mute.enabled && !slider.enabled)
        verify(popup.visible)
        const writes = backend.writes
        popup.status.adjustVolume(1)
        popup.status.toggleMute()
        compare(backend.writes, writes)
        backend.outputs = [backend.speakers]
        backend.sink = backend.outputs[0]
        backend.percent = 45
        backend.writable = true
        verify(mute.enabled && slider.enabled)
        popup.dismiss()
        mouseClick(control, control.width / 2, control.height / 2, Qt.MiddleButton)
        verify(backend.muted)
        verify(!popup.visible)
    }

    function test_detailRouting() {
        testConfig.showMediaWidget = true
        testConfig.mediaAutoHide = false
        const panel = createTemporaryObject(panelComponent, this, {width: 190, y: 70})
        const popup = findChild(panel, "islandDetails")
        const loader = findChild(popup.mainItem, "detailLoader")
        const event = findChild(panel, "dynamicIsland")
        const track = findChild(panel, "trackInfo")
        const battery = findChild(panel, "batteryButton")
        compare(loader.item, null)
        let requests = 0
        popup.weather.createRequest = () => ({
            open: () => {}, send: () => { requests++ }, abort: () => {}
        })
        popup.weather.config = Object.assign({}, testConfig, {showWeatherWidget: true})
        popup.status.nativeBattery = {percent: 68, pluggedIn: false, chargeLabel: "discharging"}
        popup.status.config = Object.assign({}, testConfig, {
            showStatusWidget: true, statusShowNetwork: false, statusShowBluetooth: false, statusShowVolume: false
        })
        tryVerify(() => battery.visible && track.visible && requests > 0)
        wait(50)
        mouseClick(track)
        tryCompare(popup, "visible", true)
        compare(popup.visualParent, track)
        compare(loader.item.objectName, "mediaDetails")
        verify(event.blocked)
        mouseClick(popup.weather)
        tryCompare(popup, "section", "weather")
        compare(loader.item.objectName, "weatherDetails")
        compare(popup.visualParent, popup.weather)
        verify(findChild(popup.mainItem, "refreshWeather").visible)
        popup.weather.cancelRequest()
        popup.weather.loading = false
        const before = requests
        mouseClick(findChild(popup.mainItem, "refreshWeather"))
        compare(requests, before + 1)
        // Switching during a close must cancel that close and the deferred outside tap.
        panel.settings.config.powerSavingMode = 2
        popup.motion.systemDuration = 200
        popup.dismiss()
        verify(popup.dismissing)
        mouseClick(battery)
        tryCompare(popup, "section", "battery")
        tryCompare(popup, "progress", 1)
        wait(250)
        verify(popup.visible && !popup.dismissing)
        panel.settings.config.powerSavingMode = 1
        compare(popup.visualParent, battery)
        compare(loader.item.objectName, "batteryDetails")
        verify(!findChild(popup.mainItem, "refreshWeather").visible)
        popup.toggle("unknown", track)
        compare(popup.section, "battery")
        popup.status.config = Object.assign({}, popup.status.config, {statusShowBattery: false})
        popup.status.nativeBattery = null
        tryCompare(popup, "visible", false)
        compare(loader.item, null)
        verify(!event.blocked)
        mouseClick(track)
        tryCompare(popup, "visible", true)
        mouseClick(track)
        tryCompare(popup, "visible", false)
        compare(loader.item, null)
        mouseClick(popup.weather)
        tryCompare(popup, "visible", true)
        popup.requestActivate()
        tryVerify(() => popup.active)
        keyClick(Qt.Key_Escape)
        tryCompare(popup, "visible", false)
        compare(loader.item, null)
    }

    function test_detailTransitions() {
        testConfig.powerSavingMode = 2
        testConfig.showMediaWidget = true
        testConfig.mediaAutoHide = false
        const panel = createTemporaryObject(panelComponent, this)
        const popup = findChild(panel, "islandDetails")
        popup.media._retryBassAfter = Date.now() + 600000
        popup.motion.systemDuration = 200
        compare(popup.remainingText(0, "charging"), "")
        compare(popup.remainingText(900000, "full"), "")
        verify(popup.remainingText(5400000, "discharging").includes("30"))
        popup.media.detailsRequested(popup.media)
        tryVerify(() => popup.progress > 0 && popup.progress < 1)
        tryCompare(popup, "progress", 1)
        popup.dismiss()
        verify(popup.dismissing)
        popup.media.detailsRequested(popup.media)
        wait(300)
        verify(popup.visible)
        compare(popup.progress, 1)
        mouseClick(findChild(popup.mainItem, "closeDetails"))
        tryCompare(popup, "visible", false)
        testConfig.animationsEnabled = false
        popup.media.detailsRequested(popup.media)
        compare(popup.progress, 1)
        mouseClick(panel, 2, 2)
        tryCompare(popup, "visible", false)
        popup.media.detailsRequested(popup.media)
        testConfig.showMediaWidget = false
        tryCompare(popup, "visible", false)
        testConfig.mediaAutoHide = true
    }

    function test_savingInterval() {
        testConfig.powerSavingMode = 1
        compare(status.pollSeconds, 10)
        testConfig.statusRefreshInterval = 30
        compare(status.pollSeconds, 30)
        testConfig.statusRefreshInterval = 3
        testConfig.powerSavingMode = 2
        compare(status.pollSeconds, 3)
    }

    function test_locationChange() {
        testConfig.weatherTempUnit = "C"
        weather.applyWeather({
            current_condition: [{ temp_C: "30", temp_F: "86", weatherCode: "116",
                humidity: "72", windspeedKmph: "10", FeelsLikeC: "34", FeelsLikeF: "93" }],
            nearest_area: [{ areaName: [{ value: "Makassar" }] }]
        })
        compare(weather.feelsLike, "34")
        compare(weather.city, "Makassar")
        verify(weather.updatedAt > 0)
        testConfig.weatherTempUnit = "F"
        compare(weather.temp, "86°F")
        compare(weather.feelsLike, "93")
        let aborted = false
        weather._activeXhr = { abort: function() {
            compare(weather._activeXhr, null)
            aborted = true
        }}
        testConfig.weatherLocation = "Tokyo"
        verify(aborted)
        compare(weather.temp, "--")
        compare(weather.city, "")
        compare(weather.wind, "")
        compare(weather.humidity, "")
        compare(weather._cachedTempC, "")
        compare(weather._cachedTempF, "")
        compare(weather.feelsLike, "")
        compare(weather.updatedAt, 0)
    }

    Component {
        id: artworkComponent
        MediaArtwork {
            width: 48
            height: 48
            radius: 8
            motion: testMotion
            url: ""
        }
    }

    function test_artworkTransition() {
        testConfig.powerSavingMode = 2
        const art = createTemporaryObject(artworkComponent, this)
        const icon = Qt.resolvedUrl("../contents/icons/plasma-island.svg").toString()
        const other = Qt.resolvedUrl("../contents/screenshot.png").toString()
        art.url = icon
        tryCompare(art, "ready", true)
        const first = art.current
        tryCompare(first, "opacity", 1)
        art.url = other
        tryVerify(() => art.current !== null && art.current !== first)
        tryCompare(first, "opacity", 0)
        compare(art.current.request, other)
        art.url = icon
        art.url = other
        tryCompare(art.current, "opacity", 1)
        compare(art.current.request, other)
        art.url = ""
        verify(!art.ready)
    }

    Component {
        id: timelineComponent
        MediaTimeline {
            width: 300
            expanded: true
            media: player
            MediaWidget {
                id: player
                config: testConfig
                motion: testMotion
                visible: false
            }
        }
    }

    function test_metadataRecords() {
        const player = createTemporaryObject(timelineComponent, this).media
        const paused = ["plasma-browser-integration", "Paused", "A", "Song", "file:///cover", 10, 5]
        const playing = ["demo", "Playing", "", "", "", 0, 0]
        for (const pair of [[paused, playing], [playing, paused]]) {
            player.applyMetadata(pair.map(row => row.join(player.fieldSeparator)).join(player.recordSeparator + "\n"))
            compare(player.activePlayer, "demo")
        }
        playing.splice(2, 5, "A:::B", "Part:::Two\nLive", "", 225000000, 83000000)
        player.applyMetadata(playing.join(player.fieldSeparator) + player.recordSeparator)
        compare(player.title, "Part:::Two\nLive")
        compare(player.artist, "A:::B")
        compare(player.duration, 225)
        compare(player.elapsed, 83)
        compare(player.albumArt, "")
    }

    function test_batterySource() {
        const panel = createTemporaryObject(panelComponent, this)
        const popup = findChild(panel, "islandDetails")
        const indicator = findChild(panel, "dynamicIsland")
        const widget = popup.status
        widget.nativeBattery = {percent: 62, pluggedIn: true, chargeLabel: "charging", remainingMsec: 600000}
        const sample = ["", "", "", "", "", "", "15", "Discharging", ""].join("|||")
        widget.applyTelemetry(sample)
        compare(indicator.batteryPercent, 62)
        compare(indicator.power, 1)
        compare(widget.batteryPercent, 62)
        verify(widget.batteryCharging)
        compare(popup.remainingMs, 600000)
        verify(widget.buildPollCmd().endsWith(" 0 0 2>/dev/null # island_all"))
        widget.nativeBattery = null
        compare(widget.batteryPercent, -1)
        widget.applyTelemetry(sample)
        compare(indicator.batteryPercent, 15)
        compare(indicator.power, 0)
        compare(popup.remainingMs, 0)
    }

    function test_mediaTimeline() {
        const line = createTemporaryObject(timelineComponent, this)
        const player = line.media
        const slider = findChild(line, "mediaSeek")
        compare(line.formatTime(0), "0:00")
        compare(line.formatTime(3665.9), "1:01:05")
        verify(!line.visible)
        player.applyMetadata(["demo", "Paused", "Aster", "Evening Tide", "", 225000000, 83000000].join(player.fieldSeparator))
        compare(player.elapsed, 83)
        compare(player.duration, 225)
        verify(line.visible)
        verify(!slider.enabled)
        fuzzyCompare(slider.value, 83 / 225, 0.0001)
        player.applyMetadata(["demo", "Paused", "Aster", "Other", "", 60000000, 70000000].join(player.fieldSeparator))
        compare(player.elapsed, 60)
        player.applyMetadata(["demo", "Paused", "", "Stream", "", "", ""].join(player.fieldSeparator))
        verify(!line.visible)
        player.applyMetadata("")
        compare(player.duration, 0)
        compare(player.elapsed, 0)
        verify(!player.seekable)
    }

    function test_cancelPendingAudio() {
        let aborted = false
        media._bassRequest = { abort: function() {
            compare(media._bassRequest, null)
            aborted = true
        }}
        media.hasLiveAudio = true
        media.stopBassAnalyzer()
        verify(aborted)
        verify(!media.hasLiveAudio)
        compare(media.fftBands, [])
    }

    Component { id: monitorComponent; SystemMonitor {} }

    Component { id: mockConnections; MockConnections {} }

    function test_connectivity() {
        const panel = createTemporaryObject(panelComponent, this, {width: 190, y: 70})
        const popup = findChild(panel, "islandDetails")
        const loader = findChild(popup.mainItem, "detailLoader")
        const widget = popup.status
        const wifi = widget.wifiSession
        const bt = widget.bluetoothSession
        const net = createTemporaryObject(mockConnections, this)
        const blue = createTemporaryObject(mockConnections, this, {wifi: false})
        wifi.source = bt.source = ""
        wifi.backend = net
        bt.backend = blue
        widget.config = Object.assign({}, testConfig, {
            showStatusWidget: true, statusShowVolume: false, statusShowBattery: false
        })
        const badge = findChild(widget, "wifiBadge")
        const radio = findChild(widget, "btBadge")
        wait(60)
        mouseClick(badge)
        tryCompare(popup, "section", "wifi")
        compare(popup.visualParent, badge)
        compare(net.writes, 0)
        const list = findChild(loader.item, "connectionList")
        tryVerify(() => !!list.itemAtIndex(2))
        verify(!findChild(list.itemAtIndex(2), "connectionAction").visible)
        mouseClick(findChild(loader.item, "refreshNetworks"))
        compare(net.action, "scan")
        verify(wifi.busy)
        net.result(wifi.serial, true)
        verify(!wifi.busy)
        const connect = findChild(list.itemAtIndex(1), "connectionAction")
        mouseClick(connect)
        compare(net.action, "connect")
        compare(net.key, "b")
        verify(!connect.enabled)
        const ticket = wifi.serial
        popup.dismiss()
        verify(wifi.busy)
        net.result(ticket, false)
        verify(!wifi.busy && wifi.error !== "")
        mouseClick(badge)
        tryCompare(popup, "section", "wifi")
        verify(findChild(loader.item, "connectionNotice").visible)
        wifi.request("disconnect", net.rows[0])
        net.result(ticket, false)
        verify(wifi.busy)
        net.rows = net.rows.map(row => Object.assign({}, row, {online: false}))
        tryCompare(wifi, "busy", false)
        compare(wifi.error, "")
        compare(net.writes, 3)
        mouseClick(radio)
        tryCompare(popup, "section", "bluetooth")
        compare(blue.writes, 0)
        compare(popup.visualParent, radio)
        const picker = findChild(loader.item, "adapterPicker")
        verify(picker.visible)
        picker.activated(1)
        compare(blue.adapterId, "usb")
        wait(50)
        compare(blue.writes, 0)
        mouseClick(findChild(loader.item, "bluetoothPower"))
        compare(blue.action, "off")
        blue.powered = false
        tryCompare(bt, "busy", false)
        verify(!widget.bluetoothOn)
        blue.powered = true
        bt.request("connect", blue.rows[1])
        verify(bt.busy)
        blue.available = false
        tryCompare(bt, "busy", false)
        verify(bt.error !== "")
        popup.dismiss()
        compare(blue.writes, 2)
        wifi.backend = null
        mouseClick(badge)
        tryCompare(popup, "section", "wifi")
        verify(findChild(loader.item, "connectionNotice").visible)
        verify(findChild(loader.item, "connectionSettings").enabled)
        verify(!findChild(loader.item, "refreshNetworks").enabled)
        popup.dismiss()
        compare(net.writes, 3)
    }

    function test_systemHistory() {
        const monitor = createTemporaryObject(monitorComponent, this)
        monitor.sample(["70 100", "75 6291456 8388608", "52 coretemp Core_0:42", "eth0:120:80 wlan0:10:10"], 1000, 3)
        compare(monitor.latest.cpu, null)
        compare(monitor.latest.rx, null)
        compare(monitor.latest.ram, 75)
        compare(monitor.latest.used, 6291456)
        compare(monitor.sensors[0].label, "Core 0")
        monitor.sample(["130 200", "", "", "wlan0:20:50 eth0:510:240"], 3000, 3)
        compare(monitor.latest.cpu, 40)
        compare(monitor.latest.rx, 200)
        compare(monitor.latest.tx, 100)
        compare(monitor.latest.temp, null)
        compare(monitor.latest.ram, null)
        compare(monitor.sensors.length, 0)
        // One counter resets even though the sum increases.
        monitor.sample(["5 10", "", "", "eth0:1:270 wlan0:600:90"], 5000, 3)
        compare(monitor.latest.cpu, null)
        compare(monitor.latest.rx, null)
        compare(monitor.latest.tx, null)
        monitor.sample(["", "", "", "eth0:99:420 wlan1:900:380"], 7000, 3)
        compare(monitor.latest.rx, null)
        monitor.sample(["", "", "", "eth0:199:520 wlan1:1000:480"], 27000, 3)
        verify(monitor.latest.gap)
        compare(monitor.latest.rx, null)
        for (let i = 1; i <= 100; ++i)
            monitor.sample(["", "", "0 coretemp", "eth0:100:200"], 27000 + i * 3000, 3)
        compare(monitor.history.length, 60)
        compare(monitor.history[0].time, 150000)
        compare(monitor.latest.rx, 0)
        compare(monitor.latest.temp, 0)
        monitor.sample([], 2000, 3)
        compare(monitor.history.length, 1)
        compare(monitor.latest.rx, null)
    }

    function test_systemPopup() {
        const panel = createTemporaryObject(panelComponent, this, {width: 190, y: 70})
        const popup = findChild(panel, "islandDetails")
        const loader = findChild(popup.mainItem, "detailLoader")
        const widget = popup.status
        const timer = findChild(widget, "statusPollTimer")
        widget.config = Object.assign({}, testConfig, {
            showStatusWidget: true, statusShowBattery: false, statusShowNetwork: false,
            statusShowBluetooth: false, statusShowVolume: false, statusShowCpu: true,
            statusShowNetSpeed: true, statusShowTemp: true, statusShowRam: true
        })
        tryVerify(() => widget.monitor.history.length > 0)
        verify(widget.monitor.latest.total > 0)
        compare(timer.interval, 10000)
        verify(timer.running)
        widget.monitor.reset()
        for (let i = 0; i < 5; ++i)
            widget.monitor.sample([(50 + i * 40) + " " + (100 + i * 100), "75 6291456 8388608",
                "42 coretemp", "eth0:" + i * 1000 + ":" + i * 150], i * 10000, 10)
        wait(40)
        for (const metric of ["cpu", "ram", "temp", "network", "cpu"]) {
            const button = findChild(panel, "metric_" + metric)
            mouseClick(button)
            tryCompare(popup, "section", metric)
            compare(popup.visualParent, button)
            compare(loader.item.objectName, "systemDetails")
            compare(findChild(loader.item, "historyChart").elapsed, 40000)
            compare(widget.sensorDetails, metric === "temp")
            if (metric === "ram") verify(findChild(loader.item, "metricInfo").text.includes("6.00"))
            if (metric === "network") compare(findChild(loader.item, "metricInfo").text, "eth0")
            wait(40)
        }
        mouseClick(findChild(panel, "metric_cpu"))
        tryCompare(popup, "visible", false)
        compare(loader.item, null)
        compare(findChild(widget, "statusPollTimer"), timer)
        compare(widget.monitor.history.length, 5)
        widget.config = Object.assign({}, widget.config, {showStatusWidget: false})
        verify(!timer.running)
        compare(widget.monitor.history.length, 0)
    }

    function test_status() {
        status.applyTelemetry("1 2|||12|||50|||100|||1|||Volume: 0.42 [MUTED]|||73|||Charging|||Lab|||A|\n")
        compare(status.wifiSsid, "Lab|||A|")
        compare(status.volumePercent, 42)
        verify(status.volumeMuted)
        verify(status.bluetoothOn)
        compare(status.batteryPercent, 73)
        verify(status.batteryCharging)
        compare(status.batteryLabel, "Charging")
        compare(status.batteryIcon, "battery-070-charging-symbolic")
        status.polledState = "full"
        compare(status.batteryLabel, "Full")
        compare(status.batteryIcon, "battery-070-symbolic")
        status.applyTelemetry(["", "", "", "", "0", "", "", "", ""].join("|||"))
        compare(status.volumePercent, -1)
        compare(status.batteryPercent, -1)
        verify(!status.wifiConnected)
    }
}
