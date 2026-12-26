import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Item {
    id: ps
    property var app
    Layout.fillWidth: true
    Layout.preferredHeight: app.powerOpen ? 62 : 0
    opacity: app.powerOpen ? 1 : 0
    clip: true
    Behavior on Layout.preferredHeight { NumberAnimation { duration: app.dur(240); easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: app.dur(180) } }

    Rectangle {
        anchors.fill: parent
        radius: app.cardRadius
        color: app.cardColor
        border.width: app.glass ? 1 : 0
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
    }
    RowLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 6
        Repeater {
            model: [
                { icons: ["system-lock-screen", "system-lock-screen-symbolic"], label: "Kilitle", cmd: "loginctl lock-session", confirm: false },
                { icons: ["system-suspend", "system-suspend-symbolic", "system-suspend-hibernate"], label: "Uyku", cmd: "systemctl suspend", confirm: false },
                { icons: ["system-log-out", "system-log-out-symbolic", "application-exit"], label: "Çıkış", cmd: "gdbus call --session --dest org.kde.Shutdown --object-path /Shutdown --method org.kde.Shutdown.logout", confirm: true },
                { icons: ["system-reboot", "system-reboot-symbolic", "view-refresh"], label: "Yeniden", cmd: "systemctl reboot", confirm: true },
                { icons: ["system-shutdown", "system-shutdown-symbolic", "application-exit"], label: "Kapat", cmd: "systemctl poweroff", confirm: true }
            ]
            delegate: Rectangle {
                id: pbtn
                required property var modelData
                required property int index
                readonly property bool asking: ps.app.confirmIdx === index
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: ps.app.cardRadius * 0.7
                color: asking ? Kirigami.Theme.negativeTextColor : Qt.alpha(Kirigami.Theme.textColor, pma.containsMouse ? 0.16 : 0)
                scale: pma.pressed ? 0.93 : 1
                Behavior on color { ColorAnimation { duration: ps.app.dur(160) } }
                Behavior on scale { NumberAnimation { duration: ps.app.dur(110); easing.type: Easing.OutBack } }
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 3
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 22; Layout.preferredHeight: 22
                        Kirigami.Theme.colorSet: pbtn.asking ? Kirigami.Theme.Selection : Kirigami.Theme.Window
                        Kirigami.Theme.inherit: false
                        SysIcon { anchors.fill: parent; names: pbtn.modelData.icons }
                    }
                    QQC2.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: pbtn.asking ? "Onayla" : pbtn.modelData.label
                        font.pixelSize: 10; font.weight: Font.DemiBold
                        color: pbtn.asking ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                    }
                }
                MouseArea {
                    id: pma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (pbtn.modelData.confirm && !pbtn.asking) { ps.app.confirmIdx = pbtn.index; ps.app.restartConfirmTimer() }
                        else { ps.app.popupOpen = false; ps.app.be.powerAction(pbtn.modelData.cmd) }
                    }
                }
            }
        }
    }
}
