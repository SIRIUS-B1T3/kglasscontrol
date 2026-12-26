import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Rectangle {
    id: sp
    property var app
    readonly property var be: app.be
    implicitHeight: 40
    radius: height / 2
    color: ma.containsMouse ? Qt.alpha(Kirigami.Theme.textColor, 0.14) : app.cardColor
    border.width: app.glass ? 1 : 0
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    Behavior on color { ColorAnimation { duration: app.dur(140) } }

    component Stat: QQC2.Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        font.pixelSize: 12
        font.weight: Font.DemiBold
        color: Kirigami.Theme.textColor
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8; anchors.rightMargin: 8
        Stat { text: "CPU " + Math.round(sp.be.cpuPct) + "%" }
        Stat { text: "RAM " + Math.round(sp.be.ramPct) + "%" }
        Stat { visible: sp.be.wifiOn; text: "Wi-Fi: " + (sp.be.wifiSsid || "—") }
        Stat { visible: !sp.be.wifiOn && sp.be.batWatts > 0; text: sp.be.batWatts.toFixed(1) + " W" }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { app.popupOpen = false; sp.be.openSystemMonitor() }
    }
}
