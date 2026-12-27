import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "parsers.js" as P

Item {
    id: card
    property var app
    property bool compact: false
    readonly property var be: app.be
    readonly property bool playing: be.mediaStatus === "Playing"
    readonly property bool hasArt: albumBg.ready
    property real localPos: be.mediaPos
    property bool seeking: false
    property real seekFrac: 0
    property int swipeDir: 1
    property real dragOffset: 0

    Connections {
        target: card.be
        function onMediaPosChanged() { if (!card.seeking) card.localPos = card.be.mediaPos }
        function onMediaPlayerChanged() {
            if (card.app && card.app.speed > 0 && card.app.popupOpen) switchAnim.restart()
        }
    }
    ParallelAnimation {
        id: switchAnim
        NumberAnimation { target: cardContentWrap; property: "x"; from: card.swipeDir * 26; to: 0; duration: card.app ? card.app.dur(230) : 0; easing.type: Easing.OutCubic }
        NumberAnimation { target: cardContentWrap; property: "opacity"; from: 0.2; to: 1.0; duration: card.app ? card.app.dur(210) : 0; easing.type: Easing.OutQuad }
    }
    Timer {
        interval: 500; repeat: true; running: card.playing && card.app.popupOpen && !card.seeking
        onTriggered: card.localPos = Math.min(card.be.mediaLen || 1e12, card.localPos + 500000)
    }

    Rectangle {
        anchors.fill: parent
        radius: app.cardRadius
        color: app.cardColor
        visible: !card.hasArt
        border.width: app.glass ? 1 : 0
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }

    AlbumBlurBg {
        id: albumBg
        anchors.fill: parent
        source: card.be.mediaArt
        radius: app.cardRadius
        active: app.cfg.mediaBlurBg
        tintAlpha: 0.30
    }

    // Sola/sağa kaydırarak medya kaynağı değiştir; kısa tıklamayla Medya sayfasını aç
    MouseArea {
        id: cardSwipeMa
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property real pressX: 0
        property bool swiped: false
        onPressed: mouse => { pressX = mouse.x; swiped = false; card.dragOffset = 0 }
        onPositionChanged: mouse => {
            if (!pressed || swiped || card.be.players.length < 2) return
            var dx = mouse.x - pressX
            card.dragOffset = Math.max(-24, Math.min(24, dx * 0.45))
            if (Math.abs(dx) >= 34) {
                swiped = true
                card.swipeDir = dx < 0 ? 1 : -1
                card.dragOffset = 0
                card.be.cyclePlayer(card.swipeDir)
            }
        }
        onReleased: card.dragOffset = 0
        onCanceled: card.dragOffset = 0
        onClicked: { if (!swiped) card.app.openPage("media") }
    }

    Item {
        anchors.fill: parent
        clip: true
        Kirigami.Theme.colorSet: card.hasArt ? (albumBg.isLightCover ? Kirigami.Theme.Window : Kirigami.Theme.Complementary) : Kirigami.Theme.Window
        Kirigami.Theme.inherit: !card.hasArt
        Kirigami.Theme.textColor: card.hasArt ? albumBg.contrastFg : card.Kirigami.Theme.textColor

        Item {
            id: cardContentWrap
            width: parent.width
            height: parent.height
            transform: Translate {
                x: card.dragOffset
                Behavior on x { enabled: !cardSwipeMa.pressed; NumberAnimation { duration: card.app ? card.app.dur(180) : 0; easing.type: Easing.OutCubic } }
            }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                RoundImage {
                    Layout.preferredWidth: card.compact ? 44 : 56
                    Layout.preferredHeight: Layout.preferredWidth
                    radius: Math.min(16, card.app.cardRadius)
                    fallbackNames: ["folder-music", "audio-x-generic", "multimedia-player"]
                    source: card.be.mediaArt
                    SequentialAnimation on scale {
                        running: card.playing && card.app.speed > 0 && card.app.popupOpen
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.05; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Row {
                            visible: card.playing
                            spacing: 2
                            Layout.alignment: Qt.AlignVCenter
                            Repeater {
                                model: 3
                                delegate: Rectangle {
                                    required property int index
                                    width: 3; radius: 1.5
                                    anchors.bottom: parent.bottom
                                    color: card.hasArt ? "white" : Kirigami.Theme.highlightColor
                                    height: 5
                                    SequentialAnimation on height {
                                        running: card.playing && card.app.speed > 0 && card.app.popupOpen
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 14; duration: 380 + index * 130; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 4; duration: 420 + index * 90; easing.type: Easing.InOutSine }
                                    }
                                }
                            }
                        }
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: card.be.mediaTitle || "Çalan bir şey yok"
                            elide: Text.ElideRight
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: card.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                        }
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        text: card.be.mediaArtist || (card.be.mediaTitle ? "" : "Bir oynatıcı başlat")
                        elide: Text.ElideRight
                        font.pixelSize: 11
                        opacity: card.hasArt ? 0.85 : 0.78
                        color: card.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                    }
                    Row {
                        visible: card.be.players.length > 1
                        spacing: 4
                        topPadding: 2
                        Repeater {
                            model: card.be.players
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool activeDot: card.be.mediaPlayer === modelData.name
                                width: activeDot ? 14 : 5; height: 5; radius: 2.5
                                color: card.hasArt ? "white" : Kirigami.Theme.highlightColor
                                opacity: activeDot ? 0.95 : 0.35
                                Behavior on width { NumberAnimation { duration: card.app.dur(140) } }
                                MouseArea {
                                    anchors.fill: parent; anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: card.be.selectPlayer(modelData.name)
                                }
                            }
                        }
                    }
                }
                MediaControls { app: card.app; visible: card.compact }
            }

            Item { Layout.fillHeight: true; visible: !card.compact }

            // ilerleme çubuğu + süre etiketleri + sürükleyerek sarma
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16
                visible: !card.compact
                spacing: 6
                opacity: card.be.mediaLen > 0 ? 1 : 0.4
                QQC2.Label {
                    visible: card.be.mediaLen > 0
                    text: P.fmtTimeUs(card.seeking ? card.seekFrac * card.be.mediaLen : card.localPos)
                    font.pixelSize: 10
                    opacity: 0.9
                    color: card.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                }
                Item {
                    id: pbBox
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    readonly property real frac: card.seeking ? card.seekFrac : Math.max(0, Math.min(1, card.localPos / Math.max(1, card.be.mediaLen)))
                    Rectangle {
                        id: pb
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 4; radius: 2
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.25)
                        Rectangle {
                            height: parent.height; radius: 2
                            width: pb.width * pbBox.frac
                            color: card.hasArt ? "white" : Kirigami.Theme.highlightColor
                            Behavior on width { enabled: !card.seeking; NumberAnimation { duration: card.app.dur(480); easing.type: Easing.Linear } }
                        }
                    }
                    Rectangle {
                        width: cma.pressed ? 14 : 10; height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(pb.width - width, pb.width * pbBox.frac - width / 2))
                        color: Kirigami.Theme.highlightColor
                        border.width: 2
                        border.color: card.hasArt ? "white" : Kirigami.Theme.backgroundColor
                    }
                    MouseArea {
                        id: cma
                        anchors.fill: parent
                        enabled: card.be.mediaLen > 0 || (card.be.mediaCanSeek && card.be.mediaPlayer !== "")
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        function f(x) { return Math.max(0, Math.min(1, x / width)) }
                        onPressed: mouse => { if (card.be.mediaLen > 0) { card.seeking = true; card.seekFrac = f(mouse.x) } }
                        onPositionChanged: mouse => { if (pressed && card.be.mediaLen > 0) card.seekFrac = f(mouse.x) }
                        onReleased: mouse => {
                            if (card.be.mediaLen > 0) {
                                card.localPos = card.seekFrac * card.be.mediaLen
                                card.be.mediaSeek(card.seekFrac)
                                card.seeking = false
                            } else if (card.be.mediaCanSeek) {
                                card.be.mediaSeekRelative(mouse.x >= width / 2 ? 10 : -10)
                            }
                        }
                    }
                }
                QQC2.Label {
                    visible: card.be.mediaLen > 0
                    text: P.fmtTimeUs(card.be.mediaLen)
                    font.pixelSize: 10
                    opacity: 0.9
                    color: card.hasArt ? albumBg.contrastFg : Kirigami.Theme.textColor
                }
            }
            MediaControls { app: card.app; visible: !card.compact; Layout.alignment: Qt.AlignHCenter }
        }
        }
    }
}
