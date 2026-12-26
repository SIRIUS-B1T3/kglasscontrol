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
            IconButton { app: page.app; flat: true; iconNames: ["configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_kdeconnect") } }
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
                            PlasmaComponents3.Label { Layout.fillWidth: true; text: row.modelData.name; elide: Text.ElideRight; font.weight: Font.DemiBold }
                            PlasmaComponents3.Label {
                                text: !row.modelData.paired ? (row.modelData.reachable ? "Eşleşmemiş" : "Eşleşmemiş · erişilemiyor")
                                      : (row.modelData.reachable ? "Bağlı" : "Erişilemiyor")
                                font.pixelSize: 11; opacity: 0.7
                            }
                        }
                        RowLayout {
                            visible: row.modelData.charge >= 0 && row.modelData.reachable
                            spacing: 4
                            Item { Layout.preferredWidth: 18; Layout.preferredHeight: 18; SysIcon { anchors.fill: parent; names: P.batIcons(row.modelData.charge, row.modelData.charging) } }
                            PlasmaComponents3.Label { text: "%" + row.modelData.charge; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: row.ok
                        ActionButton { text: "Ping"; iconNames: ["network-connect", "dialog-ok"]; onClicked: page.be.kdcRun(row.modelData.id, "--ping") }
                        ActionButton { text: "Telefonumu bul"; iconNames: ["notifications", "audio-volume-high"]; onClicked: page.be.kdcRun(row.modelData.id, "--ring") }
                        ActionButton { text: "Dosya gönder"; iconNames: ["document-send", "mail-attachment", "document-open"]; onClicked: { page.shareTarget = row.modelData.id; fileDialog.open() } }
                        ActionButton { text: "Panoyu gönder"; iconNames: ["edit-paste", "klipper"]; onClicked: page.be.kdcRun(row.modelData.id, "--send-clipboard") }
                    }
                    RowLayout {
                        spacing: 6
                        visible: !row.modelData.paired && row.modelData.reachable
                        ActionButton { text: "Eşleştir"; highlighted: true; iconNames: ["link", "dialog-ok-apply"]; onClicked: page.be.kdcRun(row.modelData.id, "--pair") }
                    }
                    RowLayout {
                        spacing: 6
                        visible: row.modelData.paired
                        ActionButton { flat: true; text: "Eşleşmeyi kaldır"; iconNames: ["network-disconnect", "edit-delete"]; onClicked: page.be.kdcRun(row.modelData.id, "--unpair") }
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
                ActionButton { Layout.alignment: Qt.AlignHCenter; visible: page.be.kdcPresent; text: "KDE Connect ayarları"; iconNames: ["kdeconnect", "configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_kdeconnect") } }
            }
        }
    }
}
