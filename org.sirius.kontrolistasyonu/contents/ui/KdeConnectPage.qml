import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "parsers.js" as P

Item {
    id: page
    property var app
    readonly property var be: app.be
    property string shareTarget: ""

    Dialogs.FileDialog {
        id: fileDialog
        title: "Gönderilecek dosyayı seç"
        onAccepted: {
            var p = String(selectedFile).replace(/^file:\/\//, "")
            try { p = decodeURIComponent(p) } catch (e) {}
            page.be.kdcShare(page.shareTarget, p)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        PageHeader {
            Layout.fillWidth: true
            app: page.app
            title: "KDE Connect"
            onBack: app.page = ""
            IconButton { app: page.app; flat: true; iconNames: ["configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKdeConnect() } }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: page.be.kdcDevices
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: app.dur(220) } }

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool ok: modelData.reachable && modelData.paired
                width: ListView.view.width - 4
                height: col.implicitHeight + 20
                radius: Kirigami.Units.smallSpacing * 2
                color: ok ? Qt.alpha(Kirigami.Theme.highlightColor, 0.14) : Qt.alpha(Kirigami.Theme.textColor, 0.06)
                Behavior on height { NumberAnimation { duration: app.dur(200); easing.type: Easing.OutCubic } }

                ColumnLayout {
                    id: col
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Item { Layout.preferredWidth: 34; Layout.preferredHeight: 34; SysIcon { anchors.fill: parent; names: P.kdcIcons(row.modelData.type) } }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents3.Label { Layout.fillWidth: true; text: row.modelData.name; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; font.weight: Font.DemiBold }
                            PlasmaComponents3.Label {
                                text: !row.modelData.paired ? (row.modelData.reachable ? "Eşleşmemiş" : "Eşleşmemiş · erişilemiyor")
                                      : (row.modelData.reachable ? (row.modelData.charging ? "Bağlı · Şarj oluyor" : "Bağlı") : "Erişilemiyor")
                                font.pixelSize: 11; opacity: 0.72
                            }
                        }
                        Rectangle {
                            visible: row.modelData.charge >= 0 && row.modelData.reachable
                            radius: height / 2
                            implicitHeight: 28
                            implicitWidth: kBatRow.implicitWidth + 14
                            color: row.modelData.charging
                                   ? Qt.alpha(Kirigami.Theme.positiveTextColor, 0.22)
                                   : (row.modelData.charge <= 15 ? Qt.alpha(Kirigami.Theme.negativeTextColor, 0.24) : Qt.alpha(Kirigami.Theme.textColor, 0.10))
                            RowLayout {
                                id: kBatRow
                                anchors.centerIn: parent
                                spacing: 4
                                Item { Layout.preferredWidth: 16; Layout.preferredHeight: 16; SysIcon { anchors.fill: parent; names: P.batIcons(row.modelData.charge, row.modelData.charging) } }
                                PlasmaComponents3.Label { text: "%" + row.modelData.charge; font.pixelSize: 12; font.weight: Font.Bold }
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: row.ok
                        function hasPlg(p) {
                            var pl = row.modelData.plugins
                            if (!pl || typeof pl.length !== "number") return false
                            for (var i = 0; i < pl.length; i++) if (pl[i] === p) return true
                            return false
                        }
                        ActionButton { visible: parent.hasPlg("kdeconnect_share"); implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Dosya gönder"; QQC2.ToolTip.text: "Aygıta dosya gönder"; QQC2.ToolTip.visible: hovered; iconNames: ["document-send", "mail-attachment", "document-open"]; onClicked: { page.shareTarget = row.modelData.id; fileDialog.open() } }
                        ActionButton { visible: parent.hasPlg("kdeconnect_findmyphone"); implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Telefonumu çaldır"; QQC2.ToolTip.text: "Aygıtı çaldırarak bul"; QQC2.ToolTip.visible: hovered; iconNames: ["notifications", "preferences-desktop-notification-bell", "audio-volume-high"]; onClicked: page.be.kdcRun(row.modelData.id, "--ring") }
                        ActionButton { visible: parent.hasPlg("kdeconnect_sftp"); implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Bu aygıta göz at"; QQC2.ToolTip.text: "Aygıtın dosyalarına göz at"; QQC2.ToolTip.visible: hovered; iconNames: ["folder-open", "document-open-folder", "folder-remote"]; onClicked: { app.popupOpen = false; page.be.kdcBrowse(row.modelData.id) } }
                        ActionButton { visible: parent.hasPlg("kdeconnect_sms"); implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "SMS iletileri"; QQC2.ToolTip.text: "SMS iletilerini aç"; QQC2.ToolTip.visible: hovered; iconNames: ["mail-message-new", "dialog-messages", "message-new"]; onClicked: { app.popupOpen = false; page.be.kdcSms(row.modelData.id) } }
                        ActionButton { visible: parent.hasPlg("kdeconnect_clipboard"); implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Pano"; QQC2.ToolTip.text: "Panoyu gönder"; QQC2.ToolTip.visible: hovered; iconNames: ["edit-paste", "klipper"]; onClicked: page.be.kdcRun(row.modelData.id, "--send-clipboard") }
                        ActionButton { visible: parent.hasPlg("kdeconnect_ping"); implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Ping"; QQC2.ToolTip.text: "Ping gönder"; QQC2.ToolTip.visible: hovered; iconNames: ["network-connect", "dialog-ok"]; onClicked: page.be.kdcRun(row.modelData.id, "--ping") }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: !row.modelData.paired && row.modelData.reachable
                        ActionButton { implicitHeight: 28; leftPadding: 12; rightPadding: 12; text: "Eşleştir"; highlighted: true; iconNames: ["link", "dialog-ok-apply"]; onClicked: page.be.kdcRun(row.modelData.id, "--pair") }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: row.modelData.paired
                        Item { Layout.fillWidth: true }
                        ActionButton { flat: true; implicitHeight: 26; leftPadding: 10; rightPadding: 10; text: "Eşleşmeyi kaldır"; iconNames: ["network-disconnect", "edit-delete"]; onClicked: page.be.kdcRun(row.modelData.id, "--unpair") }
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                visible: list.count === 0
                spacing: 8
                PlasmaComponents3.Label {
                    Layout.alignment: Qt.AlignHCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: page.be.kdcPresent ? "Cihaz bulunamadı\nTelefonda KDE Connect uygulamasını aç" : "KDE Connect kurulu değil"
                    opacity: 0.65
                }
                ActionButton { Layout.alignment: Qt.AlignHCenter; visible: page.be.kdcPresent; text: "KDE Connect'i aç"; iconNames: ["kdeconnect", "configure"]; onClicked: { app.popupOpen = false; page.be.openKdeConnect() } }
            }
        }
    }
}
