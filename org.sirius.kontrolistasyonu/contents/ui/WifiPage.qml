import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "parsers.js" as P

// Plasma "Ağlar" penceresi gibi: Wi-Fi + Uçak modu anahtarı, arama, her ağ için genişleyen satır
// (Bluetooth ağı, VPN, Ethernet de listelenir), bağlantı hızı ve ayrıntılar.
Item {
    id: page
    property var app
    readonly property var be: app.be

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        PageHeader {
            Layout.fillWidth: true
            app: page.app
            title: "Ağlar"
            onBack: app.page = ""
            IconButton { app: page.app; flat: true; iconNames: ["configure", "preferences-system-network", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_networkmanagement") } }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            PlasmaComponents3.Switch { checked: page.be.wifiOn; onToggled: page.be.toggleWifi() }
            Item { Layout.preferredWidth: 18; Layout.preferredHeight: 18; SysIcon { anchors.fill: parent; names: ["network-wireless", "network-wireless-connected-100"] } }
            PlasmaComponents3.Switch { checked: page.be.airplaneOn; onToggled: page.be.toggleAirplane() }
            Item { Layout.preferredWidth: 18; Layout.preferredHeight: 18; SysIcon { anchors.fill: parent; names: ["flightmode-on", "network-flightmode-on", "airplane-mode"] } }
            GlassTextField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Ara…"
            }
            IconButton {
                app: page.app; flat: true
                iconNames: ["view-refresh", "view-refresh-symbolic"]
                enabled: page.be.wifiOn
                RotationAnimator on rotation { running: page.be.wifiScanning; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                onClicked: page.be.refreshWifi(true)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: page.be.wifiError !== ""
            implicitHeight: errLbl.implicitHeight + 16
            radius: 8
            color: Qt.alpha(Kirigami.Theme.negativeTextColor, 0.18)
            PlasmaComponents3.Label {
                id: errLbl
                anchors.fill: parent; anchors.margins: 8
                text: "Bağlanılamadı: " + page.be.wifiError
                wrapMode: Text.WordWrap
                font.pixelSize: 11
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: page.be.wifiList.filter(function (n) {
                if (n.kind === "wifi" && !page.be.wifiOn) return false
                return n.ssid.toLowerCase().indexOf(search.text.toLowerCase()) >= 0
            })
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool hasScroll: contentHeight > height + 2
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: list.hasScroll ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: app.dur(220) } }
            displaced: Transition { NumberAnimation { properties: "y"; duration: app.dur(220); easing.type: Easing.OutCubic } }

            delegate: Item {
                id: row
                required property var modelData
                property bool expanded: false
                property bool pwOpen: false
                readonly property bool busy: page.be.wifiBusy === modelData.ssid
                readonly property bool isWifi: modelData.kind === "wifi"
                width: ListView.view.width - (list.hasScroll ? 12 : 0)
                height: body.implicitHeight + 16
                clip: true
                Behavior on height { NumberAnimation { duration: app.dur(220); easing.type: Easing.OutCubic } }
                onExpandedChanged: if (expanded && modelData.inUse && isWifi) page.be.fetchNetDetails()

                function doConnect() {
                    var n = modelData
                    if (n.kind !== "wifi" || !n.secured || n.saved) { page.be.wifiConnect(n, ""); return }
                    if (n.enterprise) { app.popupOpen = false; page.be.openKcm("kcm_networkmanagement"); return }
                    pwOpen = !pwOpen
                    if (pwOpen) { expanded = true; pw.forceActiveFocus() }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(16, Math.max(10, app.cardRadius * 0.72))
                    color: row.modelData.inUse ? Qt.alpha(Kirigami.Theme.highlightColor, 0.16) : (hov.containsMouse ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent")
                    border.width: row.modelData.inUse ? 1 : 0
                    border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.45)
                    Behavior on color { ColorAnimation { duration: app.dur(140) } }
                }
                MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; onClicked: row.expanded = !row.expanded }

                ColumnLayout {
                    id: body
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Item {
                            Layout.preferredWidth: 28; Layout.preferredHeight: 28
                            SysIcon {
                                anchors.fill: parent
                                names: row.modelData.kind === "bluetooth" ? ["network-bluetooth", "bluetooth", "preferences-system-bluetooth"]
                                     : row.modelData.kind === "vpn" ? ["network-vpn", "network-vpn-symbolic", "network-wired"]
                                     : row.modelData.kind === "ethernet" ? ["network-wired", "network-wired-activated"]
                                     : ["network-wireless-" + P.wifiLevel(row.modelData.signal), "network-wireless-connected-" + P.wifiLevel(row.modelData.signal), "network-wireless"]
                            }
                            SysIcon { visible: row.modelData.secured; width: 12; height: 12; anchors.right: parent.right; anchors.bottom: parent.bottom; names: ["object-locked", "emblem-locked", "lock"] }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents3.Label { Layout.fillWidth: true; text: row.modelData.ssid; elide: Text.ElideRight; font.weight: row.modelData.inUse ? Font.DemiBold : Font.Normal }
                            PlasmaComponents3.Label {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                font.pixelSize: 11; opacity: 0.7
                                text: {
                                    var kind = row.modelData.kind === "bluetooth" ? "Bluetooth ağı · " : row.modelData.kind === "vpn" ? "VPN · " : row.modelData.kind === "ethernet" ? "Ethernet · " : ""
                                    if (row.busy) return "Bağlanıyor…"
                                    if (row.modelData.inUse) return "Bağlı" + (row.isWifi ? "  ·  ↓ " + P.fmtRate(page.be.netDown) + "  ↑ " + P.fmtRate(page.be.netUp) : "")
                                    if (row.modelData.saved) return kind + row.modelData.lastUsed
                                    return (row.modelData.secured ? "Güvenli" : "Açık") + "  ·  %" + row.modelData.signal
                                }
                            }
                        }
                        PlasmaComponents3.BusyIndicator { visible: row.busy; running: row.busy; Layout.preferredWidth: 24; Layout.preferredHeight: 24 }
                        ActionButton {
                            visible: !row.busy
                            flat: true
                            text: row.modelData.inUse ? "Bağlantıyı kes" : "Bağlan"
                            iconNames: row.modelData.inUse ? ["network-disconnect", "dialog-cancel"] : ["network-connect", "dialog-ok"]
                            onClicked: row.modelData.inUse ? (row.isWifi ? page.be.wifiDisconnect() : page.be.connDown(row.modelData.ssid)) : row.doConnect()
                        }
                        Item {
                            Layout.preferredWidth: 20; Layout.preferredHeight: 20
                            rotation: row.expanded ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: app.dur(200); easing.type: Easing.OutCubic } }
                            SysIcon { anchors.fill: parent; names: ["arrow-down", "go-down", "go-down-symbolic"] }
                        }
                    }

                    // parola
                    RowLayout {
                        Layout.fillWidth: true
                        visible: row.pwOpen
                        spacing: 8
                        GlassTextField {
                            id: pw
                            Layout.fillWidth: true
                            placeholderText: "Parola"
                            echoMode: TextInput.Password
                            onAccepted: go.clicked()
                        }
                        ActionButton {
                            id: go
                            text: "Bağlan"
                            highlighted: true
                            enabled: pw.text.length >= 8
                            onClicked: { page.be.wifiConnect(row.modelData, pw.text); row.pwOpen = false; pw.text = "" }
                        }
                    }

                    // genişleyen bölüm (tamamen dinamik — yalnızca sistemden gelen dolu alanlar gösterilir)
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 36
                        visible: row.expanded
                        spacing: 6
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: row.modelData.inUse && row.isWifi && page.be.netDetails.rows && page.be.netDetails.rows.length > 0
                            spacing: 2
                            Repeater {
                                model: (row.modelData.inUse && row.isWifi && page.be.netDetails.rows) ? page.be.netDetails.rows : []
                                delegate: RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 10
                                    PlasmaComponents3.Label {
                                        text: modelData.k
                                        opacity: 0.68
                                        font.pixelSize: 11
                                        horizontalAlignment: Text.AlignRight
                                        Layout.preferredWidth: 74
                                    }
                                    PlasmaComponents3.Label {
                                        Layout.fillWidth: true
                                        text: modelData.v
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideMiddle
                                    }
                                }
                            }
                        }
                        RowLayout {
                            spacing: 8
                            ActionButton { flat: true; implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Yapılandır…"; iconNames: ["configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_networkmanagement") } }
                            ActionButton { visible: row.modelData.saved && !row.modelData.inUse; flat: true; implicitHeight: 28; leftPadding: 10; rightPadding: 10; text: "Kaydı sil"; iconNames: ["edit-delete", "list-remove"]; onClicked: page.be.wifiForget(row.modelData.ssid) }
                        }
                    }
                }
            }
            PlasmaComponents3.Label {
                anchors.centerIn: parent
                visible: list.count === 0
                horizontalAlignment: Text.AlignHCenter
                text: !page.be.wifiOn ? "Wi-Fi kapalı" : (page.be.wifiScanning ? "Ağlar taranıyor…" : "Ağ bulunamadı")
                opacity: 0.6
            }
        }
    }
}
