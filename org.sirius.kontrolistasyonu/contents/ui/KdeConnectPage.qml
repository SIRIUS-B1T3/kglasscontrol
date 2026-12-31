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
    property string expandedId: ""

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
            spacing: 8
            model: page.be.kdcDevices
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool hasScroll: contentHeight > height + 2
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: list.hasScroll ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: app.dur(220) } }

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool ok: modelData.reachable && modelData.paired
                readonly property bool expanded: page.expandedId === modelData.id
                readonly property var actions: {
                    var pl = modelData.plugins
                    if (!ok || !pl || typeof pl.length !== "number") return []
                    function has(name) {
                        for (var i = 0; i < pl.length; i++) if (pl[i] === name) return true
                        return false
                    }
                    var out = []
                    if (has("kdeconnect_share"))       out.push({ id: "share", label: "Dosya",  tip: "Dosya gönder",      icons: ["document-send", "mail-attachment", "document-open"] })
                    if (has("kdeconnect_findmyphone")) out.push({ id: "ring",  label: "Çaldır", tip: "Telefonumu çaldır", icons: ["notifications", "preferences-desktop-notification-bell", "audio-volume-high"] })
                    if (has("kdeconnect_sftp"))        out.push({ id: "sftp",  label: "Göz at", tip: "Bu aygıta göz at",  icons: ["folder-open", "document-open-folder", "folder-remote"] })
                    if (has("kdeconnect_sms"))         out.push({ id: "sms",   label: "SMS",    tip: "SMS iletileri",     icons: ["mail-message-new", "dialog-messages", "message-new"] })
                    if (has("kdeconnect_clipboard"))   out.push({ id: "clip",  label: "Pano",   tip: "Panoyu gönder",     icons: ["edit-paste", "klipper"] })
                    if (has("kdeconnect_ping"))        out.push({ id: "ping",  label: "Ping",   tip: "Ping gönder",       icons: ["network-connect", "dialog-ok"] })
                    return out
                }
                function triggerAction(aid) {
                    var devId = modelData.id
                    if (aid === "share") { page.shareTarget = devId; fileDialog.open() }
                    else if (aid === "ring") page.be.kdcRun(devId, "--ring")
                    else if (aid === "sftp") { app.popupOpen = false; page.be.kdcBrowse(devId) }
                    else if (aid === "sms")  { app.popupOpen = false; page.be.kdcSms(devId) }
                    else if (aid === "clip") page.be.kdcRun(devId, "--send-clipboard")
                    else if (aid === "ping") page.be.kdcRun(devId, "--ping")
                }

                width: ListView.view.width - (list.hasScroll ? 12 : 0)
                height: headRow.implicitHeight + 20 + (expanded ? drawer.implicitHeight + 10 : 0)
                clip: true
                radius: Math.min(16, Math.max(10, app.cardRadius * 0.72))
                color: expanded
                       ? Qt.alpha(Kirigami.Theme.highlightColor, 0.17)
                       : (headMa.containsMouse
                          ? Qt.alpha(ok ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor, ok ? 0.16 : 0.10)
                          : (ok ? Qt.alpha(Kirigami.Theme.highlightColor, 0.11) : Qt.alpha(Kirigami.Theme.textColor, 0.06)))
                border.width: 1
                border.color: expanded
                              ? Qt.alpha(Kirigami.Theme.highlightColor, 0.42)
                              : (ok ? Qt.alpha(Kirigami.Theme.highlightColor, 0.20) : Qt.alpha(Kirigami.Theme.textColor, 0.08))
                Behavior on height { NumberAnimation { duration: app.dur(220); easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: app.dur(150) } }
                Behavior on border.color { ColorAnimation { duration: app.dur(150) } }

                // ── Tıklanabilir üst başlık (akordiyon tetikleyici) ──
                Item {
                    id: headWrap
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: headRow.implicitHeight + 20

                    MouseArea {
                        id: headMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.expandedId = row.expanded ? "" : row.modelData.id
                    }

                    RowLayout {
                        id: headRow
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                        spacing: 8

                        Item { Layout.preferredWidth: 30; Layout.preferredHeight: 30; SysIcon { anchors.fill: parent; names: P.kdcIcons(row.modelData.type) } }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents3.Label { Layout.fillWidth: true; text: row.modelData.name; elide: Text.ElideRight; font.pixelSize: 13; font.weight: Font.DemiBold }
                            PlasmaComponents3.Label {
                                Layout.fillWidth: true
                                text: !row.modelData.paired ? (row.modelData.reachable ? "Eşleşmemiş" : "Eşleşmemiş · erişilemiyor")
                                      : (row.modelData.reachable ? (row.modelData.charging ? "Bağlı · Şarj oluyor" : "Bağlı") : "Erişilemiyor")
                                elide: Text.ElideRight
                                font.pixelSize: 11; opacity: 0.7
                            }
                        }

                        Rectangle {
                            visible: row.modelData.charge >= 0 && row.modelData.reachable
                            radius: height / 2
                            implicitHeight: 26
                            implicitWidth: kBatRow.implicitWidth + 12
                            color: row.modelData.charging
                                   ? Qt.alpha(Kirigami.Theme.positiveTextColor, 0.22)
                                   : (row.modelData.charge <= 15 ? Qt.alpha(Kirigami.Theme.negativeTextColor, 0.24) : Qt.alpha(Kirigami.Theme.textColor, 0.11))
                            RowLayout {
                                id: kBatRow
                                anchors.centerIn: parent
                                spacing: 4
                                Item { Layout.preferredWidth: 15; Layout.preferredHeight: 15; SysIcon { anchors.fill: parent; names: P.batIcons(row.modelData.charge, row.modelData.charging) } }
                                PlasmaComponents3.Label { text: "%" + row.modelData.charge; font.pixelSize: 11; font.weight: Font.Bold }
                            }
                        }

                        Item {
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            opacity: 0.7
                            rotation: row.expanded ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: app.dur(200); easing.type: Easing.OutCubic } }
                            SysIcon { anchors.fill: parent; names: ["arrow-down", "go-down", "go-down-symbolic"] }
                        }
                    }
                }

                // ── Akordiyon içeriği (sadece tıklanan cihazda açılır) ──
                ColumnLayout {
                    id: drawer
                    anchors { left: parent.left; right: parent.right; top: headWrap.bottom; leftMargin: 10; rightMargin: 10 }
                    spacing: 8
                    opacity: row.expanded ? 1 : 0
                    visible: row.expanded || opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: app.dur(180) } }

                    GridLayout {
                        Layout.fillWidth: true
                        visible: row.actions.length >= 3
                        columns: 3
                        columnSpacing: 6
                        rowSpacing: 6
                        Repeater {
                            model: row.actions.length >= 3 ? row.actions : []
                            delegate: ActionButton {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 30
                                leftPadding: 8; rightPadding: 8
                                text: modelData.label
                                iconNames: modelData.icons
                                QQC2.ToolTip.text: modelData.tip
                                QQC2.ToolTip.visible: hovered
                                QQC2.ToolTip.delay: 350
                                onClicked: row.triggerAction(modelData.id)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: row.actions.length > 0 && row.actions.length < 3
                        spacing: 6
                        Repeater {
                            model: (row.actions.length > 0 && row.actions.length < 3) ? row.actions : []
                            delegate: ActionButton {
                                required property var modelData
                                implicitHeight: 28
                                leftPadding: 12; rightPadding: 12
                                text: modelData.label
                                iconNames: modelData.icons
                                QQC2.ToolTip.text: modelData.tip
                                QQC2.ToolTip.visible: hovered
                                QQC2.ToolTip.delay: 350
                                onClicked: row.triggerAction(modelData.id)
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: !row.modelData.paired && row.modelData.reachable
                        ActionButton { implicitHeight: 28; leftPadding: 12; rightPadding: 12; text: "Eşleştir"; highlighted: true; iconNames: ["link", "dialog-ok-apply"]; onClicked: page.be.kdcRun(row.modelData.id, "--pair") }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: row.modelData.paired
                        Item { Layout.fillWidth: true }
                        ActionButton {
                            flat: true
                            implicitHeight: 26
                            leftPadding: 10; rightPadding: 10
                            text: "Eşleşmeyi kaldır"
                            iconNames: ["network-disconnect", "edit-delete"]
                            onClicked: page.be.kdcRun(row.modelData.id, "--unpair")
                        }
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
