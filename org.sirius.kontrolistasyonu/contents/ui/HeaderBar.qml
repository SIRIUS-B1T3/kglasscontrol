import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "parsers.js" as P

// footer=false: üstte selamlama + tarih;  footer=true: altta avatar + kullanıcı adı çubuğu
RowLayout {
    id: hb
    property var app
    property bool footer: false
    readonly property var be: app.be
    spacing: 10

    Item {
        Layout.preferredWidth: hb.footer ? 36 : 44
        Layout.preferredHeight: Layout.preferredWidth
        scale: avMa.pressed ? 0.92 : (avMa.containsMouse ? 1.06 : 1)
        Behavior on scale { NumberAnimation { duration: hb.app.dur(140); easing.type: Easing.OutBack } }
        RoundImage { anchors.fill: parent; source: hb.be.facePath ? "file://" + encodeURI(hb.be.facePath) : "" }
        MouseArea { id: avMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hb.app.closeAndOpenKcm("kcm_users") }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        QQC2.Label {
            Layout.fillWidth: true
            text: hb.footer ? (hb.be.fullName || hb.be.userName) : hb.app.greeting() + (hb.app.displayName() ? ", " + hb.app.displayName() : "")
            font.pixelSize: hb.footer ? 13 : 15
            font.weight: Font.Bold
            elide: Text.ElideRight
            color: Kirigami.Theme.textColor
        }
        QQC2.Label {
            visible: !hb.footer
            text: Qt.locale().toString(hb.be.now, "d MMMM dddd")
            font.pixelSize: 11; opacity: 0.65
            color: Kirigami.Theme.textColor
        }
    }

    // pil hapı → Pil ve Güç sayfası
    Rectangle {
        visible: hb.be.batPct >= 0
        radius: height / 2
        implicitHeight: 32
        implicitWidth: batRow.implicitWidth + 18
        scale: batMa.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: hb.app.dur(120); easing.type: Easing.OutBack } }
        color: hb.be.charging ? Qt.alpha(Kirigami.Theme.positiveTextColor, 0.22)
             : (hb.be.batPct <= 15 ? Qt.alpha(Kirigami.Theme.negativeTextColor, 0.25) : Qt.alpha(Kirigami.Theme.textColor, batMa.containsMouse ? 0.16 : 0.1))
        Behavior on color { ColorAnimation { duration: hb.app.dur(200) } }
        RowLayout {
            id: batRow
            anchors.centerIn: parent
            spacing: 4
            SysIcon { Layout.preferredWidth: 16; Layout.preferredHeight: 16; names: P.batIcons(hb.be.batPct, hb.be.charging) }
            QQC2.Label { text: "%" + hb.be.batPct; font.pixelSize: 12; font.weight: Font.DemiBold; color: Kirigami.Theme.textColor }
        }
        MouseArea { id: batMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hb.app.openPage("power") }
    }
    IconButton { app: hb.app; iconNames: ["configure", "systemsettings", "preferences-system", "settings-configure"]; onClicked: { hb.app.popupOpen = false; hb.be.run("systemsettings") } }
    IconButton {
        visible: hb.footer
        app: hb.app
        iconNames: ["preferences-desktop-theme", "configure-toolbars", "applications-graphics", "edit-entry"]
        onClicked: hb.app.openConfigure()
    }
    IconButton {
        app: hb.app
        iconNames: ["system-shutdown", "system-shutdown-symbolic"]
        highlighted: hb.app.powerOpen
        onClicked: { hb.app.powerOpen = !hb.app.powerOpen; hb.app.confirmIdx = -1 }
    }
}
