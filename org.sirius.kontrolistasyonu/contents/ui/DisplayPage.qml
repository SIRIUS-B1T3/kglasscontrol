import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

Item {
    id: page
    property var app
    readonly property var be: app.be
    // birden çok ekran varsa hepsi; yoksa tek yerleşik ekran
    readonly property var rows: be.displays.length > 0 ? be.displays
        : (be.hasBri ? [{ id: "", label: "Yerleşik Ekran", value: Math.round(be.brightness * 1000), max: 1000 }] : [])

    component SwitchRow: RowLayout {
        id: sr
        property string label
        property string sub
        property var iconNames: []
        property alias checked: sw.checked
        signal toggled()
        Layout.fillWidth: true
        spacing: 12
        Item { Layout.preferredWidth: 28; Layout.preferredHeight: 28; SysIcon { anchors.fill: parent; names: sr.iconNames } }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            PlasmaComponents3.Label { text: sr.label }
            PlasmaComponents3.Label { text: sr.sub; font.pixelSize: 11; opacity: 0.7 }
        }
        PlasmaComponents3.Switch { id: sw; onToggled: sr.toggled() }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        PageHeader {
            Layout.fillWidth: true
            app: page.app
            title: "Parlaklık Kontrolü"
            onBack: app.page = ""
            IconButton { app: page.app; flat: true; iconNames: ["configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_kscreen") } }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        Repeater {
            model: page.rows
            delegate: RowLayout {
                id: dRow
                required property var modelData
                property real pending: 0
                Layout.fillWidth: true
                spacing: 12
                Item { Layout.preferredWidth: 32; Layout.preferredHeight: 32; Layout.alignment: Qt.AlignTop; SysIcon { anchors.fill: parent; names: ["video-display", "computer-laptop", "preferences-desktop-display"] } }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        PlasmaComponents3.Label { Layout.fillWidth: true; text: dRow.modelData.label; elide: Text.ElideRight }
                        PlasmaComponents3.Label { text: "Parlaklık " + Math.round(100 * dRow.modelData.value / dRow.modelData.max) + "%"; opacity: 0.65; font.pixelSize: 12 }
                    }
                    HSlider {
                        Layout.fillWidth: true
                        app: page.app; showChevron: false; showText: false; slim: true; showIcon: false
                        value: dRow.modelData.value / dRow.modelData.max
                        onPressedChanged: page.be.draggingBri = pressed
                        onMoved: v => { dRow.pending = v; if (!dTimer.running) dTimer.start() }
                    }
                }
                Timer {
                    id: dTimer; interval: 80
                    onTriggered: {
                        if (dRow.modelData.id === "") page.app.briTimerSet(dRow.pending)
                        else page.be.setDisplayBrightness(dRow.modelData.id, dRow.pending, dRow.modelData.max)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: page.be.kbBacklight !== null
            spacing: 12
            Item { Layout.preferredWidth: 32; Layout.preferredHeight: 32; Layout.alignment: Qt.AlignTop; SysIcon { anchors.fill: parent; names: ["input-keyboard-brightness", "input-keyboard", "keyboard-brightness"] } }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PlasmaComponents3.Label { text: "Klavye Aydınlatması" }
                HSlider {
                    Layout.fillWidth: true
                    app: page.app; showChevron: false; showText: false; slim: true; showIcon: false
                    value: page.be.kbBacklight ? page.be.kbBacklight.value / page.be.kbBacklight.max : 0
                    onMoved: v => page.be.setKeyboardBrightness(v * (page.be.kbBacklight ? page.be.kbBacklight.max : 1))
                }
            }
        }

        Kirigami.Separator { Layout.fillWidth: true }
        SwitchRow {
            visible: page.be.hasNight
            label: "Gece Işığı"; sub: "Ekranı sıcak tonlara çevirir"
            iconNames: ["redshift-status-on", "night-light", "weather-clear-night"]
            checked: page.be.nightOn
            onToggled: page.be.toggleNight()
        }
        SwitchRow {
            visible: page.be.hasThemeSwitch
            label: "Koyu Tema"; sub: "Renk şemasını değiştirir"
            iconNames: ["weather-clear-night", "preferences-desktop-theme-global", "preferences-desktop-color"]
            checked: app.darkTheme
            onToggled: page.be.toggleTheme()
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ActionButton { Layout.fillWidth: true; text: "Ekran ayarları"; iconNames: ["preferences-desktop-display", "video-display", "configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_kscreen") } }
            ActionButton { Layout.fillWidth: true; text: "Gece ışığı ayarları"; iconNames: ["redshift-status-on", "night-light", "configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_nightlight") } }
        }
    }
}
