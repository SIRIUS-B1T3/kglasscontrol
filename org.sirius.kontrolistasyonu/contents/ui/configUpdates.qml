import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: page

    property alias cfg_updateRepo: repoField.text
    property alias cfg_autoCheckUpdates: autoCheckBox.checked
    property alias cfg_autoInstallUpdates: autoInstallBox.checked
    property alias cfg_createBackup: backupBox.checked
    property string cfg_updateRepoDefault
    property bool cfg_autoCheckUpdatesDefault
    property bool cfg_autoInstallUpdatesDefault
    property bool cfg_createBackupDefault

    Updater {
        id: updater
        repo: repoField.text || "SIRIUS-B1T3/kglasscontrol"
        currentVersion: (Plasmoid && Plasmoid.metaData && Plasmoid.metaData.version) ? Plasmoid.metaData.version : "3.24"
        createBackup: backupBox.checked
    }

    Component.onCompleted: {
        updater.refreshBackups()
        updater.checkUpdates(false)
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        ConfigSearchBar {
            id: searchBar
            currentTab: "Güncelleme ve Sürüm"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32
        }

        // ── Mevcut Sürüm ve Denetim Kartı ──
        Kirigami.AbstractCard {
            visible: searchBar.matches("yuklu surum guncelleme denetle plasma yenile config")
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32
            contentItem: ColumnLayout {
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: "Yüklü Sürüm: v" + updater.currentVersion
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        }
                        QQC2.Label {
                            visible: updater.statusText !== ""
                            text: updater.statusText
                            opacity: 0.78
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                        QQC2.Label {
                            visible: updater.errorText !== ""
                            text: updater.errorText
                            color: Kirigami.Theme.negativeTextColor
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }

                    ActionButton {
                        visible: updater.needsRestart
                        text: "Plasma'yı Yenile"
                        iconNames: ["system-reboot", "view-refresh"]
                        onClicked: updater.restartPlasma()
                    }

                    ActionButton {
                        text: updater.checking ? "Denetleniyor…" : "Güncellemeleri Denetle"
                        iconNames: ["view-refresh", "system-software-update"]
                        highlighted: true
                        enabled: !updater.checking && !updater.installing
                        onClicked: updater.checkUpdates(false)
                    }
                }

                QQC2.Label {
                    text: "Ayarlar küresel olarak ~/.config/kglasscontrol/config.json dosyasında saklanır (güncellemelerde sıfırlanmaz)."
                    opacity: 0.65
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // ── Otomatik Güncelleme Ayarları ──
        Kirigami.FormLayout {
            visible: searchBar.matches("otomatik guncelleme denetim kurulum yerel yedek backup github depo repo")
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32

            QQC2.CheckBox {
                id: autoCheckBox
                Kirigami.FormData.label: "Otomatik denetim:"
                text: "Başlangıçta ve belirli aralıklarla yeni sürüm kontrol et"
            }
            QQC2.CheckBox {
                id: autoInstallBox
                Kirigami.FormData.label: "Otomatik kurulum:"
                text: "Yeni sürüm bulunduğunda sormadan otomatik güncelle"
                enabled: autoCheckBox.checked
            }
            QQC2.CheckBox {
                id: backupBox
                Kirigami.FormData.label: "Yerel yedek:"
                text: "Güncellemeden önce çevrimdışı yerel yedek oluştur (en fazla 3 sürüm)"
            }
            GlassTextField {
                id: repoField
                Kirigami.FormData.label: "GitHub deposu:"
                placeholderText: "SIRIUS-B1T3/kglasscontrol"
                Layout.fillWidth: true
            }
        }

        // ── GitHub Sürümleri (Yükselt / Eski Sürüme Dön) ──
        QQC2.Label {
            visible: searchBar.matches("github surum gecmis geri don release yuksel")
            text: "GitHub Sürümleri (Sürüm Geçmişi ve Geri Dönüş)"
            font.bold: true
        }

        QQC2.Label {
            visible: !updater.checking && updater.releases.length === 0 && searchBar.matches("github surum gecmis geri don release")
            text: "Listelenecek sürüm bulunamadı. GitHub deposunda yeni bir release yayınlandığında burada görünecek."
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32
        }

        Repeater {
            model: updater.releases
            delegate: Kirigami.AbstractCard {
                id: relCard
                required property var modelData
                readonly property int cmp: updater.compareVersions(modelData.version, updater.currentVersion)
                readonly property bool isCurrent: cmp === 0
                visible: searchBar.matches("github surum gecmis geri don release " + modelData.name + " " + modelData.tag + " " + modelData.body)

                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 32

                contentItem: RowLayout {
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            spacing: 8
                            QQC2.Label {
                                text: relCard.modelData.name + (relCard.modelData.name !== relCard.modelData.tag ? " (" + relCard.modelData.tag + ")" : "")
                                font.bold: true
                            }
                            Rectangle {
                                visible: relCard.isCurrent
                                radius: height / 2
                                color: Qt.alpha(Kirigami.Theme.positiveTextColor, 0.2)
                                implicitWidth: curLbl.implicitWidth + 14
                                implicitHeight: curLbl.implicitHeight + 4
                                QQC2.Label {
                                    id: curLbl
                                    anchors.centerIn: parent
                                    text: "Yüklü"
                                    font.pixelSize: 11
                                    color: Kirigami.Theme.positiveTextColor
                                }
                            }
                            QQC2.Label {
                                visible: relCard.modelData.publishedAt !== ""
                                text: relCard.modelData.publishedAt
                                opacity: 0.55
                                font.pixelSize: 11
                            }
                        }

                        QQC2.Label {
                            visible: relCard.modelData.body !== ""
                            text: relCard.modelData.body.split("\n").slice(0, 3).join("\n")
                            opacity: 0.75
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }

                    ActionButton {
                        text: relCard.isCurrent ? "Yeniden Kur" : (relCard.cmp > 0 ? "Güncelle" : "Bu sürüme dön")
                        highlighted: relCard.cmp > 0
                        iconNames: relCard.cmp > 0 ? ["download", "system-software-update"] : ["edit-undo", "view-refresh"]
                        enabled: !updater.installing
                        onClicked: updater.installRelease(relCard.modelData)
                    }
                }
            }
        }

        // ── Yerel Yedekler (Çevrimdışı Geri Alma) ──
        RowLayout {
            visible: updater.localBackups.length > 0 && searchBar.matches("yerel yedek backup konum klasor boyut sil geri yukle cevrimdisi")
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                QQC2.Label {
                    text: "Yerel Yedekler" + (updater.backupsTotalSize !== "" ? " (" + updater.backupsTotalSize + ")" : "")
                    font.bold: true
                }
                QQC2.Label {
                    text: "Konum: " + updater.backupDir
                    opacity: 0.65
                    font.pixelSize: 11
                    elide: Text.ElideMiddle
                    Layout.fillWidth: true
                }
            }

            ActionButton {
                text: "Klasörü Aç"
                flat: true
                iconNames: ["folder-open", "document-open-folder"]
                onClicked: updater.openBackupDir()
            }

            ActionButton {
                text: "Tümünü Sil"
                flat: true
                iconNames: ["edit-delete", "trash-empty"]
                enabled: !updater.installing
                onClicked: updater.deleteAllBackups()
            }
        }

        Repeater {
            model: updater.localBackups
            delegate: Kirigami.AbstractCard {
                id: bakCard
                required property var modelData
                visible: searchBar.matches("yerel yedek backup sil geri yukle " + modelData.version)
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 32

                contentItem: RowLayout {
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        QQC2.Label {
                            text: "Yedek Sürüm: v" + bakCard.modelData.version
                            font.bold: true
                        }
                        QQC2.Label {
                            visible: (bakCard.modelData.size || "") !== ""
                            text: "Boyut: " + bakCard.modelData.size
                            opacity: 0.65
                            font.pixelSize: 11
                        }
                    }
                    ActionButton {
                        text: "Geri Yükle"
                        iconNames: ["edit-undo"]
                        enabled: !updater.installing
                        onClicked: updater.restoreBackup(bakCard.modelData.version)
                    }
                    ActionButton {
                        text: "Sil"
                        flat: true
                        iconNames: ["edit-delete", "list-remove"]
                        enabled: !updater.installing
                        onClicked: updater.deleteBackup(bakCard.modelData.version)
                    }
                }
            }
        }
    }
}
