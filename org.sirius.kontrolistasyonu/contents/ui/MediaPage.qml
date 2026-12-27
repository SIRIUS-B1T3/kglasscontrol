import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "parsers.js" as P

// Plasma'nın Medya Denetleyicisi penceresini izler: oynatıcı sekmeleri, büyük kapak, ilerleme, karıştır/tekrarla.
Item {
    id: page
    property var app
    readonly property var be: app.be
    readonly property bool playing: be.mediaStatus === "Playing"
    property real localPos: be.mediaPos
    property bool seeking: false
    property real seekFrac: 0

    Connections { target: page.be; function onMediaPosChanged() { if (!page.seeking) page.localPos = page.be.mediaPos } }
    Timer {
        interval: 500; repeat: true; running: page.playing && page.app.popupOpen && !page.seeking
        onTriggered: page.localPos = Math.min(page.be.mediaLen || 1e12, page.localPos + 500000)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            IconButton { app: page.app; flat: true; iconNames: ["go-previous", "arrow-left", "go-previous-symbolic"]; onClicked: app.page = "" }
            Repeater {
                model: page.be.players.length > 1 ? page.be.players : []
                delegate: Item {
                    id: tab
                    required property var modelData
                    readonly property bool sel: page.be.mediaPlayer === modelData.name
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    Item {
                        anchors.centerIn: parent
                        width: 24; height: 24
                        SysIcon { anchors.fill: parent; names: [tab.modelData.desktop, tab.modelData.identity.toLowerCase(), tab.modelData.identity.split(" ")[0].toLowerCase(), "multimedia-player", "applications-multimedia"] }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        height: 2
                        width: tab.sel ? parent.width : 0
                        color: Kirigami.Theme.highlightColor
                        Behavior on width { NumberAnimation { duration: app.dur(220); easing.type: Easing.OutCubic } }
                    }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.be.selectPlayer(tab.modelData.name) }
                    PlasmaComponents3.ToolTip { text: tab.modelData.identity + (tab.modelData.status === "Playing" ? " — çalıyor" : ""); visible: ma2.containsMouse }
                    MouseArea { id: ma2; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                }
            }
            Item { Layout.fillWidth: true; visible: page.be.players.length <= 1 }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            RoundImage {
                id: cover
                anchors.centerIn: parent
                width: Math.max(80, Math.min(parent.width - 24, parent.height - 8))
                height: width
                radius: 14
                fallbackNames: ["media-optical-audio", "media-optical", "audio-x-generic", "folder-music"]
                source: page.be.mediaArt
                scale: page.playing ? 1 : 0.94
                Behavior on scale { NumberAnimation { duration: app.dur(380); easing.type: Easing.OutBack } }
            }
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: page.be.mediaTitle || "Çalan bir şey yok"
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: 17
            font.weight: Font.Bold
            color: Kirigami.Theme.textColor
        }
        PlasmaComponents3.Label {
            Layout.fillWidth: true
            visible: text !== ""
            horizontalAlignment: Text.AlignHCenter
            text: page.be.mediaArtist
            elide: Text.ElideRight
            opacity: 0.82
            color: Kirigami.Theme.textColor
        }

        // ilerleme çubuğu (her zaman görünür)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            opacity: page.be.mediaLen > 0 ? 1 : 0.45
            PlasmaComponents3.Label { text: P.fmtTimeUs(page.seeking ? page.seekFrac * page.be.mediaLen : page.localPos); font.pixelSize: 11; color: Kirigami.Theme.textColor }
            Item {
                id: prog
                Layout.fillWidth: true
                Layout.preferredHeight: 20
                readonly property real frac: page.seeking ? page.seekFrac : Math.max(0, Math.min(1, page.localPos / Math.max(1, page.be.mediaLen)))
                Rectangle {
                    id: tr
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 4; radius: 2
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
                    Rectangle {
                        height: parent.height; radius: 2; color: Kirigami.Theme.highlightColor
                        width: tr.width * prog.frac
                        Behavior on width { enabled: !page.seeking; NumberAnimation { duration: app.dur(480); easing.type: Easing.Linear } }
                    }
                }
                Rectangle {
                    width: pma.pressed ? 18 : 14; height: width; radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(tr.width - width, tr.width * prog.frac - width / 2))
                    color: Kirigami.Theme.backgroundColor
                    border.width: 2; border.color: Kirigami.Theme.highlightColor
                    Behavior on width { NumberAnimation { duration: app.dur(110); easing.type: Easing.OutBack } }
                    Behavior on x { enabled: !page.seeking; NumberAnimation { duration: app.dur(480); easing.type: Easing.Linear } }
                }
                MouseArea {
                    id: pma
                    anchors.fill: parent
                    enabled: (page.be.mediaLen > 0 && page.be.mediaCanSeek) || (page.be.mediaCanSeek && page.be.mediaPlayer !== "")
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    function frac(x) { return Math.max(0, Math.min(1, x / width)) }
                    onPressed: mouse => { if (page.be.mediaLen > 0) { page.seeking = true; page.seekFrac = frac(mouse.x) } }
                    onPositionChanged: mouse => { if (pressed && page.be.mediaLen > 0) page.seekFrac = frac(mouse.x) }
                    onReleased: mouse => {
                        if (page.be.mediaLen > 0) {
                            page.localPos = page.seekFrac * page.be.mediaLen
                            page.be.mediaSeek(page.seekFrac)
                            page.seeking = false
                        } else if (page.be.mediaCanSeek) {
                            page.be.mediaSeekRelative(mouse.x >= width / 2 ? 10 : -10)
                        }
                    }
                }
            }
            PlasmaComponents3.Label { text: "-" + P.fmtTimeUs(Math.max(0, page.be.mediaLen - (page.seeking ? page.seekFrac * page.be.mediaLen : page.localPos))); font.pixelSize: 11; color: Kirigami.Theme.textColor }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 16
            IconButton { app: page.app; flat: true; highlighted: page.be.mediaShuffle; iconNames: ["media-playlist-shuffle", "media-playlist-shuffle-symbolic", "shuffle"]; onClicked: page.be.toggleShuffle() }
            IconButton { app: page.app; flat: true; iconNames: ["media-skip-backward", "media-skip-backward-symbolic"]; onClicked: page.be.mediaCtl("Previous") }
            IconButton {
                app: page.app; highlighted: true; iconSize: 24
                implicitWidth: 48; implicitHeight: 48
                iconNames: page.playing ? ["media-playback-pause", "media-playback-pause-symbolic"] : ["media-playback-start", "media-playback-start-symbolic"]
                onClicked: page.be.mediaCtl("PlayPause")
            }
            IconButton { app: page.app; flat: true; iconNames: ["media-skip-forward", "media-skip-forward-symbolic"]; onClicked: page.be.mediaCtl("Next") }
            IconButton {
                app: page.app; flat: true; highlighted: page.be.mediaLoop !== "None"
                iconNames: page.be.mediaLoop === "Track" ? ["media-playlist-repeat-song", "media-repeat-single", "media-playlist-repeat"] : ["media-playlist-repeat", "media-playlist-repeat-symbolic", "media-repeat-all"]
                onClicked: page.be.cycleLoop()
            }
        }
    }
}
