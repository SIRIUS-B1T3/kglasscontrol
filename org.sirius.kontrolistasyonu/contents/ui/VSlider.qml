import QtQuick
import org.kde.kirigami as Kirigami

// Dikey hap kaydırıcı. Alt kısımda ikon baloncuğu, üstte menü oku.
Item {
    id: s
    property var app
    property real value: 0
    property var iconNames: []
    property bool enabledSlider: true
    property bool showChevron: true
    readonly property bool pressed: ma.pressed
    signal moved(real value)
    signal iconClicked()
    signal chevronClicked()

    implicitWidth: 50
    opacity: enabledSlider ? 1 : 0.4

    function setFromY(y) {
        if (!enabledSlider) return
        var span = Math.max(1, s.height - s.width)
        var v = Math.max(0, Math.min(1, 1 - (y - s.width / 2) / span))
        s.value = v
        s.moved(v)
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width / 2, app ? app.cardRadius : 25)
        color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
        border.width: app && app.glass ? 1 : 0
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }
    Rectangle {
        id: fill
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        radius: Math.min(width / 2, app ? app.cardRadius : 25)
        height: s.width + (s.height - s.width) * s.value
        color: Kirigami.Theme.highlightColor
        Behavior on height { enabled: !ma.pressed; NumberAnimation { duration: app ? app.dur(260) : 0; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Kirigami.Theme.highlightColor, 1.18) }
            GradientStop { position: 1; color: Kirigami.Theme.highlightColor }
        }
    }
    Item {
        width: 22; height: 22
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: (s.width - height) / 2
        Kirigami.Theme.colorSet: Kirigami.Theme.Selection
        Kirigami.Theme.inherit: false
        SysIcon { anchors.fill: parent; names: s.iconNames }
    }
    // üstteki menü oku
    Item {
        visible: s.showChevron
        width: s.width; height: 26
        anchors.top: parent.top
        opacity: chMa.containsMouse ? 1 : 0.65
        Item {
            width: 14; height: 14
            anchors.centerIn: parent
            rotation: -90
            Kirigami.Theme.colorSet: s.value > 0.93 ? Kirigami.Theme.Selection : Kirigami.Theme.Window
            Kirigami.Theme.inherit: false
            SysIcon { anchors.fill: parent; names: ["go-next", "arrow-right", "go-next-symbolic"] }
        }
        MouseArea { id: chMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.chevronClicked() }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.topMargin: s.showChevron ? 26 : 0
        onPressed: mouse => s.setFromY(mouse.y + (s.showChevron ? 26 : 0))
        onPositionChanged: mouse => { if (pressed) s.setFromY(mouse.y + (s.showChevron ? 26 : 0)) }
        onWheel: wheel => {
            var v = Math.max(0, Math.min(1, s.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))
            s.value = v
            s.moved(v)
        }
    }
    MouseArea {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: s.width
        cursorShape: Qt.PointingHandCursor
        onClicked: s.iconClicked()
    }
}
