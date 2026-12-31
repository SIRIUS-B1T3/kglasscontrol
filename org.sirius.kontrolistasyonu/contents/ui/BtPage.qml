import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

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
            title: "Bluetooth"
            onBack: app.page = ""
            PlasmaComponents3.Switch { checked: page.be.btOn; onToggled: page.be.toggleBt() }
            IconButton { app: page.app; flat: true; iconNames: ["list-add", "list-add-symbolic"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_bluetooth") } }
            IconButton { app: page.app; flat: true; iconNames: ["configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_bluetooth") } }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: page.be.btOn ? page.be.btDevices : []
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool hasScroll: contentHeight > height + 2
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: list.hasScroll ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: app.dur(220) } }

            delegate: Item {
                id: row
                required property var modelData
                property bool expanded: false
                readonly property bool busy: page.be.btBusy === modelData.mac
                width: ListView.view.width - (list.hasScroll ? 12 : 0)
                height: head.height + (expanded ? details.implicitHeight + 10 : 0) + 6
                clip: true
                Behavior on height { NumberAnimation { duration: app.dur(220); easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(16, Math.max(10, app.cardRadius * 0.72))
                    color: row.modelData.connected ? Qt.alpha(Kirigami.Theme.highlightColor, 0.16) : (hov.containsMouse ? Qt.alpha(Kirigami.Theme.textColor, 0.08) : "transparent")
                    border.width: row.modelData.connected ? 1 : 0
                    border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.4)
                    Behavior on color { ColorAnimation { duration: app.dur(140) } }
                }
                MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; onClicked: row.expanded = !row.expanded }

                RowLayout {
                    id: head
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 8
                    height: 48
                    spacing: 10
                    Item {
                        Layout.preferredWidth: 30; Layout.preferredHeight: 30
                        SysIcon { anchors.fill: parent; names: [row.modelData.icon, "network-bluetooth", "preferences-system-bluetooth", "bluetooth"] }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PlasmaComponents3.Label { Layout.fillWidth: true; text: row.modelData.name; elide: Text.ElideRight }
                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: row.busy ? "Bekleniyor…" : (row.modelData.connected ? "Bağlı" : row.modelData.type) + (row.modelData.battery >= 0 ? "  ·  Pil %" + row.modelData.battery : "")
                            elide: Text.ElideRight; font.pixelSize: 11; opacity: 0.7
                        }
                    }
                    PlasmaComponents3.BusyIndicator { visible: row.busy; running: row.busy; Layout.preferredWidth: 24; Layout.preferredHeight: 24 }
                    ActionButton {
                        visible: !row.busy
                        flat: true
                        text: row.modelData.connected ? "Bağlantıyı kes" : "Bağlan"
                        iconNames: row.modelData.connected ? ["network-disconnect", "dialog-cancel"] : ["network-connect", "dialog-ok"]
                        onClicked: row.modelData.connected ? page.be.btDisconnect(row.modelData) : page.be.btConnect(row.modelData)
                    }
                    Item {
                        Layout.preferredWidth: 22; Layout.preferredHeight: 22
                        rotation: row.expanded ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: app.dur(200); easing.type: Easing.OutCubic } }
                        SysIcon { anchors.fill: parent; names: ["arrow-down", "go-down", "go-down-symbolic"] }
                    }
                }
                GridLayout {
                    id: details
                    visible: row.expanded
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: head.bottom
                    anchors.leftMargin: 48; anchors.rightMargin: 8; anchors.topMargin: 4
                    columns: 2
                    columnSpacing: 12; rowSpacing: 2
                    PlasmaComponents3.Label { text: "Adres:"; opacity: 0.7; font.pixelSize: 11; Layout.alignment: Qt.AlignRight }
                    PlasmaComponents3.Label { text: row.modelData.mac; font.pixelSize: 11; font.weight: Font.DemiBold }
                    PlasmaComponents3.Label { text: "Eşleşmiş:"; opacity: 0.7; font.pixelSize: 11; Layout.alignment: Qt.AlignRight }
                    PlasmaComponents3.Label { text: row.modelData.paired ? "Evet" : "Hayır"; font.pixelSize: 11; font.weight: Font.DemiBold }
                    PlasmaComponents3.Label { text: "Güvenilir:"; opacity: 0.7; font.pixelSize: 11; Layout.alignment: Qt.AlignRight }
                    PlasmaComponents3.Label { text: row.modelData.trusted ? "Evet" : "Hayır"; font.pixelSize: 11; font.weight: Font.DemiBold }
                }
            }
            PlasmaComponents3.Label {
                anchors.centerIn: parent
                visible: list.count === 0
                horizontalAlignment: Text.AlignHCenter
                text: page.be.btOn ? "Eşleşmiş cihaz yok\nYeni cihaz için + düğmesi" : "Bluetooth kapalı"
                opacity: 0.6
            }
        }
    }
}
