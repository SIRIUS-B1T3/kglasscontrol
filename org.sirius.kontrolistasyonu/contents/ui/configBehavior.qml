import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page
    property alias cfg_clickMode: clickBox.currentIndex
    property alias cfg_showMedia: mediaCheck.checked
    property alias cfg_showSliders: slidersCheck.checked
    property alias cfg_showHint: hintCheck.checked
    property alias cfg_showStats: statsCheck.checked
    property alias cfg_volumeFeedback: volFbCheck.checked
    property bool cfg_volumeFeedbackDefault
    property string cfg_hiddenTiles
    property string cfg_extraTiles
    property alias cfg_collapseTiles: collapseTilesCheck.checked
    property alias cfg_collapsedTileRows: collapsedRowsSpin.value
    property bool cfg_collapseTilesDefault
    property int cfg_collapsedTileRowsDefault
    property string cfg_tileOrder
    property string cfg_tileOrderDefault
    property alias cfg_panelCustomIcon: panelIconField.text
    property alias cfg_panelWifi: pWifi.checked
    property alias cfg_panelBt: pBt.checked
    property alias cfg_panelVolume: pVol.checked
    property alias cfg_panelBattery: pBat.checked
    property alias cfg_panelBatteryText: pBatTxt.checked
    property int cfg_clickModeDefault; property bool cfg_showMediaDefault; property bool cfg_showSlidersDefault
    property bool cfg_showHintDefault; property bool cfg_showStatsDefault
    property string cfg_hiddenTilesDefault; property string cfg_extraTilesDefault; property string cfg_panelCustomIconDefault
    property bool cfg_panelWifiDefault; property bool cfg_panelBtDefault; property bool cfg_panelVolumeDefault
    property bool cfg_panelBatteryDefault; property bool cfg_panelBatteryTextDefault

    property var _iconDialog: null

    function openSystemIconPicker() {
        try {
            if (!_iconDialog) {
                _iconDialog = Qt.createQmlObject(
                    "import QtQuick\nimport org.kde.iconthemes as KIconThemes\nKIconThemes.IconDialog { title: 'Panel Butonu İkonu Seç' }",
                    page, "kisIconDialog")
                _iconDialog.iconNameChanged.connect(function () {
                    if (_iconDialog.iconName && _iconDialog.iconName !== "")
                        panelIconField.text = _iconDialog.iconName
                })
            }
            _iconDialog.open()
        } catch (e) {
            iconFileDialog.open()
        }
    }

    FileDialog {
        id: iconFileDialog
        title: "Özel İkon Dosyası Seç"
        nameFilters: ["Simge dosyaları (*.svg *.png *.jpg *.jpeg *.webp *.ico)", "Tüm dosyalar (*)"]
        onAccepted: {
            var p = String(selectedFile || "")
            if (p.indexOf("file://") === 0) p = decodeURIComponent(p.substring(7))
            if (p !== "") panelIconField.text = p
        }
    }

    readonly property var presetIcons: [
        "configure", "preferences-system", "view-grid", "dashboard-show",
        "preferences-desktop", "quickopen", "show-menu", "application-menu",
        "plasma", "system-run", "preferences-other", "kmenuedit"
    ]

    readonly property var tiles: [
        { id: "wifi", label: "Wi-Fi" }, { id: "bt", label: "Bluetooth" }, { id: "dnd", label: "Rahatsız Etme" },
        { id: "night", label: "Gece Işığı" }, { id: "dark", label: "Koyu Tema" }, { id: "eco", label: "Güç Tasarrufu" },
        { id: "kdeconnect", label: "KDE Connect" }, { id: "caffeine", label: "Kafein" },
        { id: "profile", label: "Güç Modu (döngü)" }, { id: "shot", label: "Ekran Al" }
    ]
    function csv(str) { return str ? str.split(",").filter(function (x) { return x !== "" }) : [] }
    function setHidden(id, hidden) {
        var arr = csv(cfg_hiddenTiles), i = arr.indexOf(id)
        if (hidden && i < 0) arr.push(id)
        if (!hidden && i >= 0) arr.splice(i, 1)
        cfg_hiddenTiles = arr.join(",")
    }
    function setExtra(id, on) {
        var arr = csv(cfg_extraTiles), i = arr.indexOf(id)
        if (on && i < 0) arr.push(id)
        if (!on && i >= 0) arr.splice(i, 1)
        cfg_extraTiles = arr.join(",")
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        ConfigSearchBar {
            id: searchBar
            currentTab: "Karolar ve Davranış"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            // ── Panel butonu ikonu ──
            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Panel butonu ikonu"
                visible: searchBar.matches("panel buton ikon simge icon degistir sec ozel kontrol merkezi dosya hazir")
            }

            RowLayout {
                Kirigami.FormData.label: "Buton ikonu:"
                visible: searchBar.matches("panel buton ikon simge icon degistir sec ozel kontrol merkezi dosya")
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    radius: 10
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
                    SysIcon {
                        anchors.centerIn: parent
                        width: 22; height: 22
                        names: panelIconField.text !== "" ? [panelIconField.text, "configure"] : ["network-wireless-connected-100", "audio-volume-high"]
                    }
                }

                ActionButton {
                    text: "İkon Seç…"
                    highlighted: true
                    iconNames: ["preferences-desktop-icons", "edit-find"]
                    onClicked: page.openSystemIconPicker()
                }

                ActionButton {
                    text: "Dosya…"
                    flat: true
                    iconNames: ["document-open", "folder-open"]
                    onClicked: iconFileDialog.open()
                }

                ActionButton {
                    text: "Durum Simgeleri"
                    flat: true
                    enabled: panelIconField.text !== ""
                    onClicked: panelIconField.text = ""
                }
            }

            GlassTextField {
                id: panelIconField
                Kirigami.FormData.label: "İkon adı / yolu:"
                visible: searchBar.matches("panel buton ikon simge icon degistir sec ozel kontrol merkezi ad yol")
                placeholderText: "boş = durum simgeleri (ör. configure, plasma veya /yol/ikon.svg)"
                Layout.fillWidth: true
            }

            Flow {
                Kirigami.FormData.label: "Hazır ikonlar:"
                visible: searchBar.matches("panel buton ikon simge icon degistir sec ozel hazir")
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                spacing: 6

                Repeater {
                    model: page.presetIcons
                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool sel: panelIconField.text === modelData
                        width: 34; height: 34
                        radius: 9
                        color: sel ? Qt.alpha(Kirigami.Theme.highlightColor, 0.24)
                                   : (presetMa.containsMouse ? Qt.alpha(Kirigami.Theme.textColor, 0.12) : Qt.alpha(Kirigami.Theme.textColor, 0.06))
                        border.width: sel ? 1.5 : 1
                        border.color: sel ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.12)

                        SysIcon {
                            anchors.centerIn: parent
                            width: 18; height: 18
                            names: [modelData]
                        }
                        QQC2.ToolTip.text: modelData
                        QQC2.ToolTip.visible: presetMa.containsMouse
                        QQC2.ToolTip.delay: 350
                        MouseArea {
                            id: presetMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panelIconField.text = modelData
                        }
                    }
                }
            }

            // ── Panelde görünen durum simgeleri ──
            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Panelde görünen durum simgeleri"
                visible: searchBar.matches("panel durum simge wifi bluetooth ses pil yuzde")
            }
            QQC2.CheckBox { id: pWifi; Kirigami.FormData.label: "Simgeler:"; text: "Wi-Fi / ağ"; enabled: panelIconField.text === ""; visible: searchBar.matches("panel durum simge wifi ag") }
            QQC2.CheckBox { id: pBt; text: "Bluetooth"; enabled: panelIconField.text === ""; visible: searchBar.matches("panel durum simge bluetooth") }
            QQC2.CheckBox { id: pVol; text: "Ses (tekerlek: ses, orta tık: sessiz)"; enabled: panelIconField.text === ""; visible: searchBar.matches("panel durum simge ses sessiz") }
            QQC2.CheckBox { id: pBat; text: "Pil"; enabled: panelIconField.text === ""; visible: searchBar.matches("panel durum simge pil batarya") }
            QQC2.CheckBox { id: pBatTxt; text: "Pil yüzdesini yaz"; enabled: panelIconField.text === "" && pBat.checked; visible: searchBar.matches("panel durum simge pil yuzde") }

            // ── Karo davranışı ve gösterilecek karolar ──
            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Karolar ve tıklama"
                visible: searchBar.matches("karo tikla gosterilecek wifi bluetooth rahatsiz etme gece isigi koyu tema guc tasarrufu kde connect kafein ekran al ucak modu sira sifirla")
            }
            QQC2.ComboBox {
                id: clickBox
                Kirigami.FormData.label: "Karoya tıklayınca:"
                visible: searchBar.matches("karo tikla menu ac kapat davranis")
                model: ["Aç / kapat (menü: ok işareti veya sağ tık)", "Menüyü aç (aç/kapat: ok işareti veya sağ tık)"]
            }
            Repeater {
                model: page.tiles
                delegate: QQC2.CheckBox {
                    required property var modelData
                    required property int index
                    Kirigami.FormData.label: index === 0 ? "Karolar:" : ""
                    text: modelData.label
                    visible: searchBar.matches("karo gosterilecek " + modelData.label + " " + modelData.id)
                    checked: page.csv(page.cfg_hiddenTiles).indexOf(modelData.id) < 0
                    onToggled: page.setHidden(modelData.id, !checked)
                }
            }
            QQC2.CheckBox {
                text: "Uçak Modu"
                visible: searchBar.matches("karo gosterilecek ucak modu airplane")
                checked: page.csv(page.cfg_extraTiles).indexOf("airplane") >= 0
                onToggled: page.setExtra("airplane", checked)
            }
            QQC2.CheckBox {
                id: collapseTilesCheck
                Kirigami.FormData.label: "Fazla karolar:"
                visible: searchBar.matches("karo fazla daralt one ui daha fazla genislet satir")
                text: "One UI tarzı daralt (tıklayınca aşağı doğru genişler)"
            }
            QQC2.SpinBox {
                id: collapsedRowsSpin
                Kirigami.FormData.label: "Daraltılmış satır sayısı:"
                visible: collapseTilesCheck.checked && searchBar.matches("karo fazla daralt one ui satir sayi")
                from: 1; to: 4
            }
            QQC2.Label {
                opacity: 0.65
                visible: searchBar.matches("karo sira surukle duzenle")
                text: "Karoların yerini değiştirmek için açılır pencerede herhangi bir karoya basılı tutup sürükleyebilirsin."
            }
            ActionButton {
                text: "Karo sırasını varsayılana sıfırla"
                iconNames: ["edit-undo", "view-refresh"]
                visible: searchBar.matches("karo sira varsayilan sifirla")
                enabled: page.cfg_tileOrder !== ""
                onClicked: page.cfg_tileOrder = ""
            }

            // ── Panel içeriği ──
            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Panel içeriği"
                visible: searchBar.matches("panel icerik medya kaydirici parlaklik ses cpu ram serit ipucu onizleme feedback")
            }
            QQC2.CheckBox { id: mediaCheck; Kirigami.FormData.label: "Bölümler:"; text: "Medya kartı"; visible: searchBar.matches("panel icerik bolum medya kart muzik") }
            QQC2.CheckBox { id: slidersCheck; text: "Parlaklık ve ses kaydırıcıları"; visible: searchBar.matches("panel icerik parlaklik ses kaydirici slider") }
            QQC2.CheckBox { id: statsCheck; text: "CPU / RAM şeridi (Modern düzen)"; visible: searchBar.matches("panel icerik cpu ram serit istatistik") }
            QQC2.CheckBox { id: hintCheck; text: "Alt ipucu satırı"; visible: searchBar.matches("panel icerik alt ipucu satir") }
            QQC2.CheckBox { id: volFbCheck; text: "Ses değiştirirken önizleme sesi çal"; visible: searchBar.matches("panel icerik ses onizleme feedback efekt") }
        }
    }
}
