import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Üstte duran medya bandı: albüm kapağından bulanık arka plan, ilerleme çubuğu (tıkla/sürükle = ileri sar)
Item {
    id: banner
    property var app
    readonly property var be: app.be
    readonly property bool playing: be.mediaStatus === "Playing"
    readonly property bool hasArt: art.status === Image.Ready
    property real localPos: be.mediaPos
    property bool seeking: false
    property real seekFrac: 0

    implicitHeight: 92

    Connections { target: banner.be; function onMediaPosChanged() { if (!banner.seeking) banner.localPos = banner.be.mediaPos } }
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
    // Kapak, kart alanından büyük çizilip bulanıklaştırılır, sonra yuvarlak maskeyle kırpılır:
    // kenarlarda saydam piksel karışmaz, "gölge" halesi oluşmaz.
    Rectangle { id: bgMask; anchors.fill: parent; radius: app.cardRadius; visible: false; layer.enabled: true }
    Item {
        id: bgClip
        anchors.fill: parent
        visible: banner.hasArt
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: bgMask }
        Item {
            anchors.fill: parent
            clip: true
            Image {
                id: art
                anchors.fill: parent
                anchors.margins: -40
                source: banner.be.mediaArt
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                sourceSize.width: 360
                sourceSize.height: 360
            }
            MultiEffect {
                anchors.fill: art
                source: art
                blurEnabled: true
                blur: 1.0
                blurMax: 48
                saturation: 0.1
                autoPaddingEnabled: false
            }
            // okunabilirlik için hafif düz örtü (koyu degrade kaldırıldı)
            Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }
        }
    }

    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: banner.app.openPage("media") }

    // ── içerik (kapak varken açık renk metin/ikon) ──
    Item {
        anchors.fill: parent
        Kirigami.Theme.colorSet: banner.hasArt ? Kirigami.Theme.Complementary : Kirigami.Theme.Window
        Kirigami.Theme.inherit: false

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
                        color: Kirigami.Theme.textColor
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        text: banner.be.mediaArtist || (banner.be.mediaTitle ? "" : "Bir oynatıcı başlat")
                        elide: Text.ElideRight
                        font.pixelSize: 11
                        opacity: 0.8
                        color: Kirigami.Theme.textColor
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

            // ilerleme
            Item {
                id: prog
                Layout.fillWidth: true
                Layout.preferredHeight: 16
                readonly property real frac: banner.seeking ? banner.seekFrac
                                           : Math.max(0, Math.min(1, banner.localPos / Math.max(1, banner.be.mediaLen)))
                opacity: banner.be.mediaLen > 0 ? 1 : 0.35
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
                    enabled: banner.be.mediaLen > 0
                    function frac(x) { return Math.max(0, Math.min(1, x / width)) }
                    onPressed: mouse => { banner.seeking = true; banner.seekFrac = frac(mouse.x) }
                    onPositionChanged: mouse => { if (pressed) banner.seekFrac = frac(mouse.x) }
                    onReleased: { banner.localPos = banner.seekFrac * banner.be.mediaLen; banner.be.mediaSeek(banner.seekFrac); banner.seeking = false }
                }
            }
        }
    }
}
