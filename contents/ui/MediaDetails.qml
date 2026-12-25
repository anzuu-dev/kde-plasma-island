pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: view
    objectName: "mediaDetails"
    required property var popup
    readonly property var translations: popup.strings
    spacing: 14

    DetailSummary {
        popup: view.popup
        album: true
        symbol: "audio-x-generic-symbolic"
        title: view.popup.media.title || view.translations.i18n("No media")
        subtitle: view.popup.media.artist || view.popup.media.playbackStatus
    }
    MediaTimeline {
        Layout.fillWidth: true
        media: view.popup.media
        expanded: view.popup.visible && view.popup.isMedia
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 12
        DetailAction {
            popup: view.popup
            visible: !!view.popup.media.backend?.shuffleAvailable
            highlighted: !!view.popup.media.backend?.shuffled
            label: highlighted ? view.translations.i18n("Turn shuffle off") : view.translations.i18n("Shuffle")
            symbol: "media-playlist-shuffle-symbolic"
            onClicked: view.popup.media.sendControl("shuffle")
        }
        DetailAction {
            popup: view.popup
            enabled: view.popup.media.supports("previous")
            label: view.translations.i18n("Previous")
            symbol: "media-skip-backward-symbolic"
            onClicked: view.popup.media.sendControl("previous")
        }
        DetailAction {
            popup: view.popup
            primary: true
            enabled: view.popup.media.supports("play-pause")
            label: view.popup.media.playing ? view.translations.i18n("Pause") : view.translations.i18n("Play")
            symbol: view.popup.media.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
            onClicked: view.popup.media.sendControl("play-pause")
        }
        DetailAction {
            popup: view.popup
            enabled: view.popup.media.supports("next")
            label: view.translations.i18n("Next")
            symbol: "media-skip-forward-symbolic"
            onClicked: view.popup.media.sendControl("next")
        }
        DetailAction {
            popup: view.popup
            readonly property string mode: view.popup.media.backend?.repeatMode ?? "off"
            visible: !!view.popup.media.backend?.repeatAvailable
            highlighted: mode !== "off"
            label: mode === "off" ? view.translations.i18n("Repeat playlist")
                : mode === "playlist" ? view.translations.i18n("Repeat track") : view.translations.i18n("Turn repeat off")
            symbol: mode === "track" ? "media-playlist-repeat-song-symbolic" : "media-playlist-repeat-symbolic"
            onClicked: view.popup.media.sendControl("repeat")
        }
    }
}
