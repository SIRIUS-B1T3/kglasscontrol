import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "parsers.js" as P

// Plasma "Ses Seviyesi" penceresi gibi: Aygıtlar / Uygulamalar, "…" menüsü (tüm sesleri çal, profiller), mikrofon.
Item {
    id: page
    property var app
    readonly property var be: app.be
    readonly property real maxVol: app.cfg.raiseMaxVolume ? 1.5 : 1.0

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        PageHeader {
            Layout.fillWidth: true
            app: page.app
            title: "Ses Seviyesi"
            onBack: app.page = ""
            IconButton { app: page.app; flat: true; iconNames: P.volIcons(page.be.volume, true); highlighted: page.be.muted; onClicked: page.be.toggleMute() }
            IconButton { app: page.app; flat: true; iconNames: ["configure", "settings-configure"]; onClicked: { app.popupOpen = false; page.be.openKcm("kcm_pulseaudio") } }
        }
        Kirigami.Separator { Layout.fillWidth: true }

        PlasmaComponents3.TabBar {
            id: tabs
            Layout.fillWidth: true
            PlasmaComponents3.TabButton { text: "Aygıtlar" }
            PlasmaComponents3.TabButton { text: "Uygulamalar" }
        }

        QQC2.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            QQC2.ScrollBar.vertical: ThinScrollBar {}
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            ColumnLayout {
                width: parent.width - 8
                spacing: 6

                ColumnLayout {
                    visible: tabs.currentIndex === 0
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater { model: page.be.audio.sinks; delegate: AudioDeviceRow { required property var modelData; app: page.app; dev: modelData; isSink: true; maxVol: page.maxVol } }
                    PlasmaComponents3.Label {
                        visible: page.be.audio.sinks.length === 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "Çıkış aygıtı bulunamadı"; opacity: 0.6
                    }
                    Kirigami.Separator { Layout.fillWidth: true; visible: page.be.audio.sources.length > 0 }
                    Repeater { model: page.be.audio.sources; delegate: AudioDeviceRow { required property var modelData; app: page.app; dev: modelData; isSink: false; maxVol: page.maxVol } }
                }

                ColumnLayout {
                    visible: tabs.currentIndex === 1
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: page.be.audio.inputs
                        delegate: RowLayout {
                            id: aRow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 10
                            Item {
                                Layout.preferredWidth: 28; Layout.preferredHeight: 28
                                Layout.alignment: Qt.AlignTop
                                SysIcon { anchors.fill: parent; names: [aRow.modelData.icon, aRow.modelData.name.toLowerCase(), "applications-multimedia"] }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                PlasmaComponents3.Label { Layout.fillWidth: true; text: aRow.modelData.name; elide: Text.ElideRight }
                                HSlider {
                                    Layout.fillWidth: true
                                    app: page.app; showChevron: false; slim: true; plainIcon: true
                                    textScale: page.maxVol
                                    iconNames: P.volIcons(aRow.modelData.vol, aRow.modelData.mute)
                                    value: aRow.modelData.mute ? 0 : Math.min(1, aRow.modelData.vol / page.maxVol)
                                    onPressedChanged: page.be.audioDragging = pressed
                                    onMoved: v => page.be.setInputVolume(aRow.modelData.index, v * page.maxVol)
                                    onIconClicked: page.be.toggleInputMute(aRow.modelData.index)
                                }
                            }
                        }
                    }
                    PlasmaComponents3.Label {
                        visible: page.be.audio.inputs.length === 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "Ses çalan uygulama yok"; opacity: 0.6
                    }
                }
            }
        }

        PlasmaComponents3.Switch {
            text: "Azami ses seviyesini yükselt"
            checked: app.cfg.raiseMaxVolume
            onToggled: {
                app.cfg.raiseMaxVolume = checked
                if (!checked) page.be.clampVolumesTo100()
            }
        }
    }
}
