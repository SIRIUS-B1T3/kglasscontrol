import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "parsers.js" as P

// Üstte duran medya bandı: albüm kapağından bulanık arka plan, ilerleme çubuğu (tıkla/sürükle = ileri sar)
Item {
    id: banner
    property var app
    readonly property var be: app.be
    readonly property bool playing: be.mediaStatus === "Playing"
    readonly property bool hasArt: albumBg.ready
    property real localPos: be.mediaPos
    property bool seeking: false
    property real seekFrac: 0
    property int swipeDir: 1
    property real dragOffset: 0

    implicitHeight: 92

    Connections {
        target: banner.be
        function onMediaPosChanged() { if (!banner.seeking) banner.localPos = banner.be.mediaPos }
        function onMediaPlayerChanged() {
            if (banner.app && banner.app.speed > 0 && banner.app.popupOpen) switchAnim.restart()
        }
    }
    ParallelAnimation {
        id: switchAnim
        NumberAnimation { target: contentWrap; property: "x"; from: banner.swipeDir * 26; to: 0; duration: banner.app ? banner.app.dur(230) : 0; easing.type: Easing.OutCubic }
        NumberAnimation { target: contentWrap; property: "opacity"; from: 0.2; to: 1.0; duration: banner.app ? banner.app.dur(210) : 0; easing.type: Easing.OutQuad }
    }
    Timer {
        interval: 500; repeat: true; running: banner.playing && banner.app.popupOpen && !banner.seeking
        onTriggered: banner.localPos = Math.min(banner.be.mediaLen || 1e12, banner.localPos + 500000)
    }

    // ── arka plan ──
    Rectangle {
        id: plain
        anchors.fill: parent
        radius: app.cardRadius
        color: app.cardColor
        visible: !banner.hasArt
        border.width: app.glass ? 1 : 0
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }
    AlbumBlurBg {
        id: albumBg
        anchors.fill: parent
        source: banner.be.mediaArt
        radius: app.cardRadius
        active: app.cfg.mediaBlurBg
        tintAlpha: 0.28
    }

    // Sola/sağa kaydırarak medya kaynağı değiştir; kısa tıklamayla tam Medya sayfasını aç
    MouseArea {
        id: swipeMa
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property real pressX: 0
        property bool swiped: false
        onPressed: mouse => { pressX = mouse.x; swiped = false; banner.dragOffset = 0 }
        onPositionChanged: mouse => {
            if (!pressed || swiped || banner.be.players.length < 2) return
            var dx = mouse.x - pressX
            banner.dragOffset = Math.max(-24, Math.min(24, dx * 0.45))
            if (Math.abs(dx) >= 34) {
                swiped = true
                banner.swipeDir = dx < 0 ? 1 : -1
                banner.dragOffset = 0
                banner.be.cyclePlayer(banner.swipeDir)
            }
        }
        onReleased: banner.dragOffset = 0
        onCanceled: banner.dragOffset = 0
        onClicked: { if (!swiped) banner.app.openPage("media") }
    }

    // ── içerik (kapak varken açık renk metin/ikon) ──
    Item {
        id: contentClip
        anchors.fill: parent
        clip: true
        Kirigami.Theme.colorSet: banner.hasArt ? (albumBg.isLightCover ? Kirigami.Theme.Window : Kirigami.Theme.Complementary) : Kirigami.Theme.Window
        Kirigami.Theme.inherit: !banner.hasArt
        Kirigami.Theme.textColor: banner.hasArt ? albumBg.contrastFg : banner.Kirigami.Theme.textColor

        Item {
            id: contentWrap
            width: parent.width
            height: parent.height
            transform: Translate {
                x: banner.dragOffset
                Behavior on x { enabled: !swipeMa.pressed; NumberAnimation { duration: banner.app ? banner.app.dur(180) : 0; easing.type: Easing.OutCubic } }
            }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                RoundImage {
                    Layout.preferredWidth: 50
                    Layout.preferredHeight: 50
                    radius: 25
                    fallbackNames: ["folder-music", "audio-x-generic", "multimedia-player"]
                    source: banner.be.mediaArt
                    RotationAnimator on rotation {
                        running: banner.playing && banner.app.speed > 0 && banner.app.popupOpen
                        from: 0; to: 360; duration: 14000; loops: Animation.Infinite
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    QQC2.Label {
                        Layout.fillWidth: true
                        text: banner.be.mediaTitle || "Çalan bir şey yok"
                        elide: Text.ElideRight
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: banner.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        text: banner.be.mediaArtist || (banner.be.mediaTitle ? "" : "Bir oynatıcı başlat")
                        elide: Text.ElideRight
                        font.pixelSize: 11
                        opacity: banner.hasArt ? 0.85 : 0.8
                        color: banner.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                    }
                    // Birden fazla medya kaynağı varsa kompakt geçiş noktaları
                    Row {
                        visible: banner.be.players.length > 1
                        spacing: 4
                        topPadding: 3
                        Repeater {
                            model: banner.be.players
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool activeDot: banner.be.mediaPlayer === modelData.name
                                width: activeDot ? 14 : 5
                                height: 5
                                radius: 2.5
                                color: banner.hasArt ? "white" : Kirigami.Theme.highlightColor
                                opacity: activeDot ? 0.95 : 0.35
                                Behavior on width { NumberAnimation { duration: banner.app.dur(140) } }
                                MouseArea {
                                    anchors.fill: parent; anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: banner.be.selectPlayer(modelData.name)
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    spacing: 2
                    IconButton { app: banner.app; flat: true; iconNames: ["media-skip-backward", "media-skip-backward-symbolic"]; onClicked: banner.be.mediaCtl("Previous") }
                    IconButton {
                        app: banner.app; flat: true; iconSize: 24
                        implicitWidth: 40; implicitHeight: 40
                        iconNames: banner.playing ? ["media-playback-pause", "media-playback-pause-symbolic"] : ["media-playback-start", "media-playback-start-symbolic"]
                        onClicked: banner.be.mediaCtl("PlayPause")
                    }
                    IconButton { app: banner.app; flat: true; iconNames: ["media-skip-forward", "media-skip-forward-symbolic"]; onClicked: banner.be.mediaCtl("Next") }
                }
            }

            // ilerleme çubuğu + süre etiketleri (her zaman görünür)
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16
                spacing: 6
                opacity: banner.be.mediaLen > 0 ? 1 : 0.4
                QQC2.Label {
                    visible: banner.be.mediaLen > 0
                    text: P.fmtTimeUs(banner.seeking ? banner.seekFrac * banner.be.mediaLen : banner.localPos)
                    font.pixelSize: 10
                    opacity: 0.9
                    color: banner.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                }
                Item {
                    id: prog
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    readonly property real frac: banner.seeking ? banner.seekFrac
                                               : Math.max(0, Math.min(1, banner.localPos / Math.max(1, banner.be.mediaLen)))
                    Rectangle {
                        id: pTrack
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 4; radius: 2
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.3)
                        Rectangle {
                            height: parent.height; radius: 2
                            width: pTrack.width * prog.frac
                            color: banner.hasArt ? "white" : Kirigami.Theme.highlightColor
                            Behavior on width { enabled: !banner.seeking; NumberAnimation { duration: banner.app.dur(480); easing.type: Easing.Linear } }
                        }
                    }
                    Rectangle {
                        width: pma.pressed ? 16 : 12; height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(pTrack.width - width, pTrack.width * prog.frac - width / 2))
                        color: Kirigami.Theme.highlightColor
                        border.width: 2
                        border.color: banner.hasArt ? "white" : Kirigami.Theme.backgroundColor
                        Behavior on width { NumberAnimation { duration: banner.app.dur(110); easing.type: Easing.OutBack } }
                        Behavior on x { enabled: !banner.seeking; NumberAnimation { duration: banner.app.dur(480); easing.type: Easing.Linear } }
                    }
                    MouseArea {
                        id: pma
                        anchors.fill: parent
                        enabled: banner.be.mediaLen > 0 || (banner.be.mediaCanSeek && banner.be.mediaPlayer !== "")
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        function frac(x) { return Math.max(0, Math.min(1, x / width)) }
                        onPressed: mouse => {
                            if (banner.be.mediaLen > 0) { banner.seeking = true; banner.seekFrac = frac(mouse.x) }
                        }
                        onPositionChanged: mouse => { if (pressed && banner.be.mediaLen > 0) banner.seekFrac = frac(mouse.x) }
                        onReleased: mouse => {
                            if (banner.be.mediaLen > 0) {
                                banner.localPos = banner.seekFrac * banner.be.mediaLen
                                banner.be.mediaSeek(banner.seekFrac)
                                banner.seeking = false
                            } else if (banner.be.mediaCanSeek) {
                                banner.be.mediaSeekRelative(mouse.x >= width / 2 ? 10 : -10)
                            }
                        }
                    }
                }
                QQC2.Label {
                    visible: banner.be.mediaLen > 0
                    text: P.fmtTimeUs(banner.be.mediaLen)
                    font.pixelSize: 10
                    opacity: 0.9
                    color: banner.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                }
            }
        }
        }
    }
}
