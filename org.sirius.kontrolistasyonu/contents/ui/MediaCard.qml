import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "parsers.js" as P

Rectangle {
    id: card
    property var app
    property bool compact: false
    readonly property var be: app.be
    readonly property bool playing: be.mediaStatus === "Playing"
    property real localPos: be.mediaPos

    radius: app.cardRadius
    color: app.cardColor
    border.width: app.glass ? 1 : 0
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)

    Connections { target: card.be; function onMediaPosChanged() { card.localPos = card.be.mediaPos } }
    Timer {
        interval: 500; repeat: true; running: card.playing && card.app.popupOpen
        onTriggered: card.localPos = Math.min(card.be.mediaLen || 1e12, card.localPos + 500000)
    }

    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.app.openPage("media") }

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
                // oynarken hafif "nefes"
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
                    // ekolayzır çubukları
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
                                color: Kirigami.Theme.highlightColor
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
                        color: Kirigami.Theme.textColor
                    }
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    text: card.be.mediaArtist || (card.be.mediaTitle ? "" : "Bir oynatıcı başlat")
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    opacity: 0.65
                    color: Kirigami.Theme.textColor
                }
            }
            MediaControls { app: card.app; visible: card.compact }
        }

        Item { Layout.fillHeight: true; visible: !card.compact }

        // ilerleme çubuğu
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 14
            visible: !card.compact && card.be.mediaLen > 0
            Rectangle {
                id: pb
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 4; radius: 2
                color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                Rectangle {
                    height: parent.height; radius: 2
                    width: pb.width * Math.max(0, Math.min(1, card.localPos / Math.max(1, card.be.mediaLen)))
                    color: Kirigami.Theme.highlightColor
                    Behavior on width { NumberAnimation { duration: card.app.dur(480); easing.type: Easing.Linear } }
                }
            }
        }
        MediaControls { app: card.app; visible: !card.compact; Layout.alignment: Qt.AlignHCenter }
    }
}
