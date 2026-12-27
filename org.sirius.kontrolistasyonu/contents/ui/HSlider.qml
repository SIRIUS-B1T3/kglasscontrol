import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Yatay kaydırıcı: [ikon]  ━━━●━━━  [%]  [>]
Item {
    id: h
    property var app
    property real value: 0
    property real peakLevel: 0
    property var iconNames: []
    property bool enabledSlider: true
    property bool showChevron: true
    property bool showText: true
    property bool slim: false
    property real textScale: 1
    property bool plainIcon: false
    property bool showIcon: true
    readonly property bool pressed: ma.pressed
    signal moved(real value)
    signal iconClicked()
    signal chevronClicked()

    implicitHeight: 40
    opacity: enabledSlider ? 1 : 0.4

    RowLayout {
        anchors.fill: parent
        spacing: 10
        IconButton {
            visible: h.showIcon
            app: h.app
            flat: h.plainIcon
            iconNames: h.iconNames
            onClicked: h.iconClicked()
        }
        Item {
            id: trackBox
            Layout.fillWidth: true
            Layout.fillHeight: true
            Rectangle {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: h.slim ? 5 : 10
                radius: height / 2
                color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
                Rectangle {
                    width: Math.max(height, (track.width) * h.value)
                    height: parent.height
                    radius: height / 2
                    color: Kirigami.Theme.highlightColor
                    Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: h.app ? h.app.dur(220) : 0; easing.type: Easing.OutCubic } }
                }
                // Anlık ses çalarken zıplayan canlı ses seviyesi (peak) göstergesi
                Rectangle {
                    visible: h.peakLevel > 0.008 && h.value > 0.01
                    height: parent.height
                    radius: height / 2
                    width: Math.min(track.width * h.value, Math.max(height, track.width * h.value * Math.min(1, h.peakLevel)))
                    color: Qt.lighter(Kirigami.Theme.highlightColor, 1.42)
                    opacity: 0.78
                    Behavior on width { NumberAnimation { duration: 55; easing.type: Easing.OutQuad } }
                }
            }
            Rectangle {
                id: knob
                width: ma.pressed ? 24 : 20
                height: width
                radius: width / 2
                x: Math.max(0, Math.min(track.width - width, track.width * h.value - width / 2))
                anchors.verticalCenter: parent.verticalCenter
                color: Kirigami.Theme.highlightColor
                border.width: 3
                border.color: Kirigami.Theme.backgroundColor
                Behavior on width { NumberAnimation { duration: h.app ? h.app.dur(120) : 0; easing.type: Easing.OutBack } }
                Behavior on x { enabled: !ma.pressed; NumberAnimation { duration: h.app ? h.app.dur(220) : 0; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                function setX(x) {
                    if (!h.enabledSlider) return
                    var v = Math.max(0, Math.min(1, x / width))
                    h.value = v
                    h.moved(v)
                }
                onPressed: mouse => setX(mouse.x)
                onPositionChanged: mouse => { if (pressed) setX(mouse.x) }
                onWheel: wheel => {
                    var v = Math.max(0, Math.min(1, h.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))
                    h.value = v
                    h.moved(v)
                }
            }
        }
        QQC2.Label {
            visible: h.showText
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: Math.round(h.value * 100 * h.textScale) + "%"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: Kirigami.Theme.textColor
            opacity: 0.75
        }
        IconButton {
            visible: h.showChevron
            app: h.app
            flat: true
            iconSize: 14
            iconNames: ["go-next", "arrow-right", "go-next-symbolic"]
            implicitWidth: 28
            implicitHeight: 28
            onClicked: h.chevronClicked()
        }
    }
}
