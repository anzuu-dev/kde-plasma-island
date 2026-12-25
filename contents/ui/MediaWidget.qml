// MediaWidget.qml — Plasma Island for KDE Plasma 6
// Layout: [Album Art] [Title / Artist Marquee] [⏮] [▶/⏸] [⏭] [Mirrored Bass Waveform]
// Waveform: mirrored columns driven by 29 PipeWire FFT bands
pragma ComponentBehavior: Bound
import QtQuick
import "../config" as IslandConfig
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

Item {
    id: root
    required property var config
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }

    readonly property bool   showWidget: root.config.showMediaWidget
    readonly property bool   autoHide:   root.config.mediaAutoHide
    property bool isLight: root.config.themeMode === "light"
    property color foreground: isLight ? "#18181b" : "white"
    property real uiScale: 1.0
    property color baseAccent: root.config.accentColor
    signal detailsRequested(Item anchor)
    readonly property bool useAlbum: !!root.config.albumAccent && artReady && shouldShow
    readonly property color accent: useAlbum && coverColors.item?.palette.length
        ? readableAccent(coverColors.item.highlight) : baseAccent
    function readableAccent(color) {
        if (isLight && color.hslLightness > 0.46) return Qt.hsla(color.hslHue, color.hslSaturation, 0.38, 1)
        if (!isLight && color.hslLightness < 0.55) return Qt.hsla(color.hslHue, color.hslSaturation, 0.65, 1)
        return color
    }
    Loader {
        id: coverColors
        active: root.useAlbum
        sourceComponent: Component { Kirigami.ImageColors { source: cover.current } }
    }

    required property IslandMotion motion
    property bool compact: false
    readonly property bool useFallback: showWidget && nativeMedia.status === Loader.Error
    readonly property bool showWave: !compact && motion.waveform
    // Measure without depending on compact mode so the panel can expand again.
    readonly property real naturalWidth: shouldShow ? artBox.width + trackInfo.width
        + controls.implicitWidth + 2 * contentRow.spacing + Math.round(20 * uiScale)
        + (motion.waveform ? waveBox.width + contentRow.spacing : 0) : 0
    readonly property string artist: nativeMedia.item?.artist ?? fallbackArtist
    readonly property string title: nativeMedia.item?.title ?? fallbackTitle
    readonly property string albumArt: nativeMedia.item?.albumArt ?? fallbackArt
    readonly property string playbackStatus: nativeMedia.item?.status ?? fallbackStatus

    Loader {
        id: nativeMedia
        active: root.showWidget
        source: "NativeMedia.qml"
    }

    property string fallbackArtist: ""
    property string fallbackTitle: ""
    property string fallbackArt: ""
    property string fallbackStatus: "Stopped"
    property real fallbackDuration: 0
    property real fallbackElapsed: 0
    property bool fallbackSeekable: false
    property int seekProbe: 0
    readonly property var backend: nativeMedia.item
    readonly property real duration: playbackStatus === "Stopped" ? 0 : (backend?.duration ?? fallbackDuration)
    readonly property real elapsed: Math.min(duration, backend?.elapsed ?? fallbackElapsed)
    readonly property bool seekable: duration > 0 && (backend?.seekable ?? (useFallback && fallbackSeekable))
    readonly property string trackKey: JSON.stringify([backend?.currentPlayer?.identity ?? activePlayer, title, artist, duration])
    property string activePlayer:   ""
    property bool   pendingControl: false
    property int    _syncSeq:       0
    property var controlQueue: []
    property bool controlRunning: false

    // Real-time PipeWire FFT bass analyzer state (with automatic fallback)
    readonly property string bassScriptPath: decodeURIComponent(Qt.resolvedUrl("../scripts/audio_bass.py").toString().replace(/^file:\/\//, ""))
    property int  bassPort:        0
    property real _retryBassAfter: 0
    property bool _bassStarting:   false
    property var  _bassRequest:    null
    property var  fftBands:        []
    property bool hasLiveAudio:    false
    property real _lastLiveMs:     0

    readonly property bool playing:    playbackStatus === "Playing"
    readonly property bool hasMedia:   title !== "" && playbackStatus !== "Stopped"
    readonly property bool shouldShow: showWidget && (!autoHide || hasMedia)
    readonly property bool artReady:   cover.ready

    property bool   _animWidth: false

    Timer {
        id: animWidthReset
        interval: root.motion.expand + 20
        repeat:   false
        onTriggered: root._animWidth = false
    }

    onShouldShowChanged: {
        root._animWidth = root.motion.mediaTransitions
        if (root._animWidth) animWidthReset.restart()
    }

    opacity:        shouldShow ? 1 : 0
    visible:        opacity > 0
    clip:           true
    implicitWidth:  shouldShow ? contentRow.implicitWidth + Math.round(20 * uiScale) : 0
    implicitHeight: Math.round(34 * uiScale)

    Behavior on implicitWidth {
        enabled: root.motion.mediaTransitions && root._animWidth
        NumberAnimation { duration: root.motion.expand; easing.type: root.motion.easing }
    }
    Behavior on opacity {
        enabled: root.motion.mediaTransitions
        NumberAnimation { duration: root.motion.expand; easing.type: root.motion.easing }
    }

    function applyMetadata(out) {
        const lines = out ? out.split(recordSeparator) : []
        let best = null
        let bestScore = -1

        for (let i = 0; i < lines.length; i++) {
            const parts = lines[i].split(fieldSeparator)
            if (parts.length !== 7) continue

            const player = (parts[0] || "").trim()
            const status = (parts[1] || "Stopped").trim()
            const artist = (parts[2] || "").trim()
            const title  = (parts[3] || "").trim()
            const artRaw = (parts[4] || "").trim()

            // Prefer Playing > Paused > Stopped, and Plasma Browser Integration / players with real metadata & artwork
            let score = 0
            if (status === "Playing") score += 200
            else if (status === "Paused") score += 100
            if (player.startsWith("plasma-browser-integration")) score += 20
            if (artist !== "") score += 10
            if (title !== "") score += 5
            if (artRaw !== "" && !artRaw.includes(".org.chromium.Chromium") && !artRaw.includes(".com.google.Chrome")) {
                score += 15
            } else if (artRaw !== "") {
                score += 2
            }

            if (score > bestScore) {
                bestScore = score
                best = { player, status, artist, title, artRaw,
                         duration: Number(parts[5]), position: Number(parts[6]) }
            }
        }

        root.fallbackDuration = Number.isFinite(best?.duration) ? Math.max(0, best.duration / 1000000) : 0
        root.fallbackElapsed = Number.isFinite(best?.position) ? Math.max(0, best.position / 1000000) : 0
        if (best) {
            root.activePlayer   = best.player
            root.fallbackStatus = best.status || "Stopped"
            root.fallbackArtist = best.artist
            root.fallbackTitle = best.title
            const art = best.artRaw
            root.fallbackArt = art.startsWith("file://") || art.startsWith("http://") || art.startsWith("https://")
                            ? art
                            : (art !== "" ? "file://" + art : "")
        } else {
            root.activePlayer   = ""
            root.fallbackStatus = "Stopped"
            root.fallbackArtist = ""
            root.fallbackTitle = ""
            root.fallbackArt = ""
        }
    }

    // ── Single-line MPRIS command ─────────────────────────────────
    // Tracked Plasma 6 compatibility dependency (plasma5support executable engine)
    P5Support.DataSource {
        id: mediaExec
        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            const out = (data["stdout"] || "").trim()

            if (source.includes("# island_control_")) {
                root.controlRunning = false
                Qt.callLater(root.runNextControl)
            } else if (source.includes("island_seek_probe_")) {
                if (source.endsWith("island_seek_probe_" + root.seekProbe))
                    root.fallbackSeekable = out === "true"
            } else if (source.includes("bass_start_")) {
                root._bassStarting = false
                const m = out.match(/PORT:(\d+)/)
                if (!m) root._retryBassAfter = Date.now() + 60000
                if (m) {
                    root.bassPort = Number(m[1])
                    if (!root.waveActive) root.stopBassAnalyzer()
                }
            } else if (source.includes("playerctl_sync_")) {
                if (source.endsWith(`playerctl_sync_${root._syncSeq}`)) {
                    root.pendingControl = false
                    root.applyMetadata(out)
                }
            } else if (source.includes("playerctl_metadata") && !root.pendingControl) {
                root.applyMetadata(out)
            }

            disconnectSource(source)
        }
    }

    function startBassAnalyzer() {
        if (!root.waveActive || root.bassPort > 0 || root._bassStarting) return
        root._bassStarting = true
        const safePath = root.bassScriptPath.replace(/'/g, "'\\''")
        mediaExec.connectSource(
            `command -v parec >/dev/null && python3 -B '${safePath}' --ppid "$(ps -o ppid= -p $$ | tr -d ' ')"  # bass_start_${Date.now()}`
        )
    }

    function stopBassAnalyzer() {
        cancelBassRequest()
        root.hasLiveAudio = false
        root.fftBands = []
        if (root.bassPort > 0) {
            const url = `http://127.0.0.1:${root.bassPort}/stop`
            root.bassPort = 0
            const xhr = new XMLHttpRequest()
            xhr.open("GET", url)
            xhr.send()
        }
    }

    function cancelBassRequest() {
        bassTimeout.stop()
        const xhr = root._bassRequest
        root._bassRequest = null
        if (xhr) xhr.abort()
    }

    function analyzerFailed() {
        root._retryBassAfter = Date.now() + 10000
        root.stopBassAnalyzer()
    }

    Timer {
        id: bassTimeout
        interval: 500
        onTriggered: root.analyzerFailed()
    }

    function pollBassAnalyzer() {
        if (root.bassPort <= 0 || root._bassRequest) return
        const xhr = new XMLHttpRequest()
        root._bassRequest = xhr
        bassTimeout.restart()
        xhr.onerror = function() {
            if (root._bassRequest === xhr) root.analyzerFailed()
        }
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root._bassRequest !== xhr) return
            bassTimeout.stop()
            root._bassRequest = null
            if (xhr.status === 200) {
                try {
                    const d = JSON.parse(xhr.responseText)
                    const arr = Array.isArray(d.bands) && d.bands.length >= 7
                                ? d.bands.map(v => Math.max(0, Math.min(1, Number(v) || 0)))
                                : []
                    const maxBand = Math.max.apply(null, arr)
                    const now = Date.now()
                    if (maxBand > 0.015) {
                        root._lastLiveMs = now
                        root.hasLiveAudio = true
                    } else if (now - root._lastLiveMs > 1500) {
                        root.hasLiveAudio = false
                    }
                    root.fftBands = arr
                } catch(e) { root.analyzerFailed() }
            } else {
                root.analyzerFailed()
            }
        }
        xhr.open("GET", `http://127.0.0.1:${root.bassPort}/bass`)
        xhr.send()
    }

    readonly property bool waveActive: root.visible && root.playing && root.shouldShow && root.showWave
    onWaveActiveChanged: {
        if (!waveActive) stopBassAnalyzer()
    }
    Component.onDestruction: stopBassAnalyzer()

    Timer {
        id: bassPollTimer
        interval: 50
        running:  root.waveActive && root.bassPort > 0
        repeat:   true
        onTriggered: root.pollBassAnalyzer()
    }

    // ASCII record and field separators preserve multiline titles and literal colons.
    readonly property string fieldSeparator: "\u001f"
    readonly property string recordSeparator: "\u001e"
    function buildQueryCmd(tag) {
        const fields = ["playerInstance", "status", "artist", "title", "mpris:artUrl", "mpris:length", "position"]
        const format = fields.map(key => "{{" + key + "}}").join(fieldSeparator) + recordSeparator
        return `timeout 1.5 playerctl -a metadata --format '${format}' 2>/dev/null # ${tag}`
    }

    Timer {
        id: pollTimer
        interval:         root.motion.powerSaving ? 5000 : 1800
        running:          root.useFallback
        repeat:           true
        triggeredOnStart: true
        onTriggered: {
            if (!root.pendingControl) {
                mediaExec.connectSource(root.buildQueryCmd("playerctl_metadata"))
            }
        }
    }

    Timer {
        // Skip transient playback/layout changes and sleep through retry delays.
        objectName: "analyzerStartup"
        running: root.waveActive && root.bassPort === 0 && !root._bassStarting
        interval: running ? Math.max(300, root._retryBassAfter - Date.now()) : 300
        onTriggered: root.startBassAnalyzer()
    }

    Timer {
        id: controlSyncTimer
        interval: 100
        running:  false
        repeat:   false
        onTriggered: {
            mediaExec.connectSource(root.buildQueryCmd("playerctl_sync_" + root._syncSeq))
        }
    }

    readonly property bool validPlayer: /^[a-zA-Z0-9._-]+$/.test(activePlayer)
    onTrackKeyChanged: {
        fallbackSeekable = false
        seekProbe++
        Qt.callLater(probeSeek)
    }

    function probeSeek() {
        if (!useFallback || !validPlayer || duration <= 0) return
        mediaExec.connectSource(`timeout 1 qdbus6 'org.mpris.MediaPlayer2.${activePlayer}' /org/mpris/MediaPlayer2 org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player CanSeek 2>/dev/null # island_seek_probe_${seekProbe}`)
    }

    function supports(action) {
        if (backend) return backend.supports(action)
        return useFallback && validPlayer && ["previous", "play-pause", "next"].includes(action)
    }

    function seek(seconds) {
        if (!seekable || !Number.isFinite(seconds)) return
        const target = Math.max(0, Math.min(duration, seconds))
        if (backend) backend.seek(target)
        else if (useFallback && validPlayer) {
            fallbackElapsed = target
            sendFallback("position " + target.toFixed(3))
        }
    }

    function sendControl(action) {
        if (!supports(action)) return
        if (backend) backend.control(action)
        else sendFallback(action)
    }

    function sendFallback(command) {
        if (!validPlayer || !/^(previous|play-pause|next|position [0-9]+[.][0-9]{3})$/.test(command)) return
        controlSyncTimer.stop()
        pendingControl = true
        controlQueue.push({ player: activePlayer, command, seq: ++_syncSeq })
        runNextControl()
    }

    // Separate playerctl processes can finish out of order. Wait for each exit
    // before sending the next command, then refresh metadata once.
    function runNextControl() {
        if (controlRunning) return
        if (!controlQueue.length) {
            controlSyncTimer.restart()
            return
        }
        const next = controlQueue.shift()
        controlRunning = true
        mediaExec.connectSource(`timeout 2 playerctl -p '${next.player}' ${next.command} 2>/dev/null # island_control_${next.seq}`)
    }

    onTitleChanged: {
        if (root.motion.mediaTransitions && root.shouldShow) trackEntrance.restart()
    }

    // ── Layout ────────────────────────────────────────────────────
    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: Math.round(9 * root.uiScale)

        // 1. Album Art (rounded with 8px corner radius mask)
        Rectangle {
            id: artBox
            MouseArea {
                id: artArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.detailsRequested(artBox)
            }
            readonly property int boxSize: Math.round(32 * root.uiScale)
            width:  boxSize; height: boxSize
            radius: Math.round(8 * root.uiScale)
            color:  root.isLight ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.08)
            anchors.verticalCenter: parent.verticalCenter

            MediaArtwork {
                id: cover
                anchors.fill: parent
                radius: artBox.radius
                url: root.shouldShow ? root.albumArt : ""
                motion: root.motion
            }

            Kirigami.Icon {
                anchors.centerIn: parent
                source:           "music-note-16th-symbolic"
                implicitWidth:    Math.round(16 * root.uiScale)
                implicitHeight:   Math.round(16 * root.uiScale)
                isMask:           true
                color:            root.isLight ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.45)
                visible:          !root.artReady
            }

            IslandFeedback {
                motion: root.motion
                objectName: "artFeedback"
                hovered: artArea.containsMouse
                pressed: artArea.pressed
                ink: "white"
                radius: artBox.radius
            }

            // Subtle 1px inner border for depth
            Rectangle {
                anchors.fill: parent
                radius:       parent.radius
                color:        "transparent"
                border.width: 1
                border.color: root.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.12)
            }
        }

        // 2. Title + Artist (responsive scaled width)
        Column {
            id: trackInfo
            objectName: "trackInfo"
            transform: Translate {
                NumberAnimation on y {
                    id: trackEntrance
                    running: false
                    from: 5 * root.uiScale
                    to: 0
                    duration: root.motion.standard
                    easing.type: root.motion.spatialEasing
                }
            }
            TapHandler { id: titleTap; onTapped: root.detailsRequested(trackInfo) }
            HoverHandler { id: titleHover; cursorShape: Qt.PointingHandCursor }
            opacity: titleTap.pressed ? 0.65 : root.motion.hoverEffects && titleHover.hovered ? 0.84 : 1
            Behavior on opacity { NumberAnimation { duration: root.motion.quick; easing.type: root.motion.easing } }
            spacing: Math.round(1 * root.uiScale)
            width:   Math.min(Math.max(titleClip.implicitWidth, artistMetrics.advanceWidth, Math.round(64 * root.uiScale)), titleClip.limit)
            anchors.verticalCenter: parent.verticalCenter

            TextMetrics {
                id: artistMetrics
                font: artistLabel.font
                text: artistLabel.text
            }

            MediaTitle {
                id: titleClip
                width: parent.width
                title: root.title || translations.i18n("No media")
                foreground: root.foreground
                uiScale: root.uiScale
                scroll: root.motion.scrollTitles && root.playing && root.shouldShow
                hovered: titleHover.hovered
            }

            IslandLabel {
                id:             artistLabel
                textFormat:     Text.PlainText
                text:           root.artist || translations.i18n("Music Player")
                font.pixelSize: Math.round(10 * root.uiScale)
                color:          root.foreground
                opacity:        0.72
                elide:          Text.ElideRight
                width:          parent.width
            }
        }

        // 3. Playback Controls (⏮ ▶/⏸ ⏭)
        Row {
            id: controls
            readonly property int sideBtn: Math.round(24 * root.uiScale)
            readonly property int playBtn: Math.round(26 * root.uiScale)
            spacing: Math.round(2 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter

            component PlaybackButton: Rectangle {
                id: button
                required property string icon
                required property string command
                required property string label
                property bool primary: false
                width: primary ? controls.playBtn : controls.sideBtn
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: primary ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.24) : "transparent"
                enabled: root.supports(command)
                opacity: enabled ? 1 : 0.4
                Accessible.role: Accessible.Button
                Accessible.name: label
                Accessible.onPressAction: root.sendControl(command)
                Behavior on color { ColorAnimation { duration: root.motion.quick; easing.type: root.motion.easing } }

                IslandFeedback {
                    motion: root.motion
                    hovered: controlArea.containsMouse
                    pressed: controlArea.pressed
                    ink: root.foreground
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    source: button.icon
                    scale: controlArea.pressed ? 0.82 : 1
                    Behavior on scale {
                        NumberAnimation { duration: root.motion.quick; easing.type: root.motion.easing }
                    }
                    implicitWidth: Math.round((button.primary ? 15 : 13) * root.uiScale)
                    implicitHeight: implicitWidth
                    isMask: true
                    color: root.foreground
                    opacity: button.primary || (root.motion.hoverEffects && controlArea.containsMouse) ? 1 : 0.8
                }

                MouseArea {
                    id: controlArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sendControl(button.command)
                }
            }

            PlaybackButton {
                icon: "media-skip-backward-symbolic"
                command: "previous"
                label: translations.i18n("Previous")
            }
            PlaybackButton {
                primary: true
                icon: root.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                command: "play-pause"
                label: root.playing ? translations.i18n("Pause") : translations.i18n("Play")
            }
            PlaybackButton {
                icon: "media-skip-forward-symbolic"
                command: "next"
                label: translations.i18n("Next")
            }
        }

        // 4. Mirrored Continuous Soundwave Visualizer — placed to the RIGHT of Next button
        Item {
            id: waveBox
            visible: root.showWave
            width:   Math.round(120 * root.uiScale)
            height:  Math.round(32 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter

            MediaWaveform {
                anchors.fill: parent
                motion: root.motion
                accent: root.accent
                active: root.waveActive
                live: root.hasLiveAudio
                bands: root.fftBands
                foreground: root.foreground
            }
        }
    }
}
