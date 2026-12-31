import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "parsers.js" as P

// Plasma'nın kendi "Güç ve Pil" açılır penceresinin düzenini izler:
// sol sütunda ikon, sağda başlık/değer/açıklama; düz (kartsız) bölümler.
Item {
    id: page
    property var app
    readonly property var be: app.be

    component Section: RowLayout {
        id: sec
        property var iconNames: []
        default property alias content: body.data
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing
        Item {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 32; Layout.preferredHeight: 32
            SysIcon { anchors.fill: parent; names: sec.iconNames }
        }
        ColumnLayout { id: body; Layout.fillWidth: true; spacing: Kirigami.Units.smallSpacing }
    }
    component Hint: RowLayout {
        property string text
        property var iconNames: []
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing
        Item { Layout.preferredWidth: 16; Layout.preferredHeight: 16; Layout.alignment: Qt.AlignTop; SysIcon { anchors.fill: parent; names: parent.parent.iconNames } }
        PlasmaComponents3.Label { Layout.fillWidth: true; text: parent.text; wrapMode: Text.WordWrap; font.pixelSize: 12; opacity: 0.85 }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.largeSpacing

        PageHeader {
            Layout.fillWidth: true
            app: page.app
            title: "Güç ve Pil"
            onBack: app.page = ""
            IconButton { app: page.app; flat: true; iconNames: ["configure", "preferences-system-power-management", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_powerdevilprofilesconfig") } }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: scrollCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { }

            ColumnLayout {
                id: scrollCol
                width: parent.width
                spacing: Kirigami.Units.largeSpacing

        // ── Güç Profili ──
        Section {
            visible: page.be.profile !== "" || page.be.tlpActive
            iconNames: ["speedometer", "preferences-system-performance", "battery-profile-balanced"]
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents3.Label { Layout.fillWidth: true; text: "Güç Profili"; font.pixelSize: 14 }
                PlasmaComponents3.Label { visible: page.be.profile === ""; text: "Kendiliğinden"; opacity: 0.6 }
            }
            PlasmaComponents3.Label {
                visible: page.be.profile === ""
                Layout.fillWidth: true
                text: "TLP hizmeti, kendiliğinden güç profillerini denetler"
                wrapMode: Text.WordWrap; font.pixelSize: 12; opacity: 0.8
            }
            RowLayout {
                visible: page.be.profile !== ""
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [ { id: "power-saver", label: "Tasarruf" }, { id: "balanced", label: "Dengeli" }, { id: "performance", label: "Performans" } ]
                    delegate: ActionButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        highlighted: page.be.profile === modelData.id
                        onClicked: page.be.setProfile(modelData.id)
                    }
                }
            }
        }

        // ── Pil ──
        Section {
            visible: page.be.batPct >= 0
            iconNames: P.batIcons(page.be.batPct, page.be.charging)
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents3.Label { Layout.fillWidth: true; text: "Pil"; font.pixelSize: 14 }
                PlasmaComponents3.Label {
                    text: (page.be.batState === "Full" ? "Dolu" : page.be.charging ? "Şarj oluyor" : page.be.batState === "Discharging" ? "Pil kullanılıyor" : "Şarj olmuyor") + "  %" + page.be.batPct
                    font.pixelSize: 13
                }
            }
            PlasmaComponents3.ProgressBar { Layout.fillWidth: true; from: 0; to: 100; value: page.be.batPct }
            RowLayout {
                visible: page.be.batHealth > 0
                Layout.fillWidth: true
                PlasmaComponents3.Label { Layout.fillWidth: true; text: "Pil sağlığı:"; font.pixelSize: 12; opacity: 0.8 }
                PlasmaComponents3.Label { text: "%" + page.be.batHealth; font.pixelSize: 12; opacity: 0.8 }
            }
            Hint {
                visible: page.be.batLimit > 0
                iconNames: ["speedometer", "battery-profile-powersave", "dialog-information"]
                text: "Piliniz yalnızca %" + page.be.batLimit + " kadar şarj olacak şekilde yapılandırıldı."
            }
            Hint {
                visible: P.fmtMinutes(page.be.batMinutes) !== ""
                iconNames: ["chronometer", "appointment-soon", "dialog-information"]
                text: (page.be.charging ? "Tam şarja kalan: " : "Kalan süre: ") + P.fmtMinutes(page.be.batMinutes)
                      + (page.be.batWatts > 0 ? "  ·  " + page.be.batWatts.toFixed(1) + " W" : "")
            }
        }
        Section {
            visible: page.be.batPct < 0 && page.be.extraBatteries.length === 0
            iconNames: ["battery-missing", "battery", "preferences-system-power-management"]
            PlasmaComponents3.Label { text: "Pil bulunamadı"; font.pixelSize: 14 }
            PlasmaComponents3.Label { text: "Bu bir masaüstü bilgisayar olabilir."; font.pixelSize: 12; opacity: 0.8 }
        }

        // ── Bağlı Aygıt Pilleri (Fare, Klavye, Kulaklık, Oyun Kumandası vb. — UPower) ──
        Repeater {
            model: page.be.extraBatteries
            delegate: Section {
                required property var modelData
                iconNames: P.upowerIcons(modelData.kind, modelData.pct, modelData.charging)
                RowLayout {
                    Layout.fillWidth: true
                    PlasmaComponents3.Label { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; font.pixelSize: 13; font.weight: Font.DemiBold }
                    PlasmaComponents3.Label {
                        text: modelData.stateLabel + "  %" + modelData.pct
                        font.pixelSize: 12
                        opacity: 0.85
                    }
                }
                PlasmaComponents3.ProgressBar { Layout.fillWidth: true; from: 0; to: 100; value: modelData.pct }
            }
        }

        // ── Uykuyu / ekran kilidini elle engelle ──
        Section {
            iconNames: ["system-suspend-inhibited", "system-lock-screen", "preferences-desktop-screensaver"]
            PlasmaComponents3.Switch {
                Layout.fillWidth: true
                text: "Uykuyu ve Ekran Kilidini Elle Engelle"
                checked: page.be.caffeineOn
                onToggled: page.be.toggleCaffeine()
            }
        }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ActionButton { Layout.fillWidth: true; text: "Güç yönetimi"; iconNames: ["preferences-system-power-management", "configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_powerdevilprofilesconfig") } }
            ActionButton { Layout.fillWidth: true; text: "Pil bilgisi"; iconNames: ["battery", "preferences-system-power-management", "dialog-information"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_energyinfo") } }
        }
    }
}
