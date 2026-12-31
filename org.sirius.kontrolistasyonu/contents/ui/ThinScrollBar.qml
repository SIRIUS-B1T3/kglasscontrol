import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Cam kontrol merkezine uyumlu, izsiz, ince ve yalnızca kaydırırken / üzerine gelince beliren kaydırma çubuğu
QQC2.ScrollBar {
    id: sb
    orientation: Qt.Vertical
    hoverEnabled: true
    topPadding: 6
    bottomPadding: 6
    leftPadding: 2
    rightPadding: 2
    implicitWidth: 8
    policy: (size < 0.995) ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff

    readonly property bool engaged: sb.active || sb.hovered || sb.pressed

    background: Item {}

    contentItem: Rectangle {
        implicitWidth: sb.engaged ? 5 : 3
        implicitHeight: 28
        radius: width / 2
        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
        color: Qt.alpha(Kirigami.Theme.textColor, sb.pressed ? 0.45 : (sb.hovered ? 0.34 : 0.22))
        opacity: (sb.size < 0.995) ? (sb.engaged ? 1.0 : 0.35) : 0.0
        Behavior on implicitWidth { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Behavior on color { ColorAnimation { duration: 120 } }
    }
}
