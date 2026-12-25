import QtQuick
import org.kde.plasma.private.mpris as Mpris

Mpris.Mpris2Model {
    id: model
    readonly property string title: currentPlayer?.track ?? ""
    readonly property string artist: currentPlayer?.artist ?? ""
    readonly property string albumArt: currentPlayer?.artUrl ?? ""
    readonly property string status: {
        const state = currentPlayer?.playbackStatus
        if (state === Mpris.PlaybackStatus.Playing) return "Playing"
        if (state === Mpris.PlaybackStatus.Paused) return "Paused"
        return "Stopped"
    }

    // MPRIS positions are in microseconds. Keep UI calculations in seconds.
    readonly property real duration: Math.max(0, currentPlayer?.length ?? 0) / 1000000
    readonly property real elapsed: Math.max(0, currentPlayer?.position ?? 0) / 1000000
    readonly property bool controllable: !!currentPlayer?.canControl
    readonly property bool seekable: controllable && currentPlayer.canSeek && duration > 0 && status !== "Stopped"
    readonly property bool shuffleAvailable: controllable && currentPlayer.shuffle !== Mpris.ShuffleStatus.Unknown
    readonly property bool shuffled: currentPlayer?.shuffle === Mpris.ShuffleStatus.On
    readonly property bool repeatAvailable: controllable && currentPlayer.loopStatus !== Mpris.LoopStatus.Unknown
    readonly property string repeatMode: currentPlayer?.loopStatus === Mpris.LoopStatus.Track ? "track"
        : currentPlayer?.loopStatus === Mpris.LoopStatus.Playlist ? "playlist" : "off"

    function supports(action) {
        if (!controllable) return false
        switch (action) {
        case "previous": return currentPlayer.canGoPrevious
        case "next": return currentPlayer.canGoNext
        case "play-pause": return status === "Playing" ? currentPlayer.canPause : currentPlayer.canPlay
        case "shuffle": return shuffleAvailable
        case "repeat": return repeatAvailable
        default: return false
        }
    }

    function seek(seconds) {
        if (seekable && Number.isFinite(seconds))
            currentPlayer.position = Math.round(Math.max(0, Math.min(seconds, duration)) * 1000000)
    }

    function control(action) {
        if (!supports(action)) return
        const player = model.currentPlayer
        switch (action) {
        case "previous": player.Previous(); break
        case "next": player.Next(); break
        case "play-pause": player.PlayPause(); break
        case "shuffle":
            player.shuffle = shuffled ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On
            break
        case "repeat":
            player.loopStatus = repeatMode === "off" ? Mpris.LoopStatus.Playlist
                : repeatMode === "playlist" ? Mpris.LoopStatus.Track : Mpris.LoopStatus.None
            break
        }
    }
}
