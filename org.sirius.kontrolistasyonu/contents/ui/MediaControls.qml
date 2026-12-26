import QtQuick
import QtQuick.Layouts

RowLayout {
    id: mc
    property var app
    readonly property var be: app.be
    readonly property bool playing: be.mediaStatus === "Playing"
    spacing: 12
    IconButton { app: mc.app; iconNames: ["media-skip-backward", "media-skip-backward-symbolic"]; onClicked: mc.be.mediaCtl("Previous") }
    IconButton {
        app: mc.app
        implicitWidth: 44; implicitHeight: 44; iconSize: 22
        highlighted: true
        iconNames: mc.playing ? ["media-playback-pause", "media-playback-pause-symbolic"] : ["media-playback-start", "media-playback-start-symbolic"]
        onClicked: mc.be.mediaCtl("PlayPause")
    }
    IconButton { app: mc.app; iconNames: ["media-skip-forward", "media-skip-forward-symbolic"]; onClicked: mc.be.mediaCtl("Next") }
}
