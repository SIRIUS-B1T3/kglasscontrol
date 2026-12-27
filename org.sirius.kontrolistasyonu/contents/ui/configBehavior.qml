import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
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

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: clickBox
            Kirigami.FormData.label: "Karoya tıklayınca:"
            model: ["Aç / kapat (menü: ok işareti veya sağ tık)", "Menüyü aç (aç/kapat: ok işareti veya sağ tık)"]
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Gösterilecek karolar" }
        Repeater {
            model: page.tiles
            delegate: QQC2.CheckBox {
                required property var modelData
                required property int index
                Kirigami.FormData.label: index === 0 ? "Karolar:" : ""
                text: modelData.label
                checked: page.csv(page.cfg_hiddenTiles).indexOf(modelData.id) < 0
                onToggled: page.setHidden(modelData.id, !checked)
            }
        }
        QQC2.CheckBox {
            text: "Uçak Modu"
            checked: page.csv(page.cfg_extraTiles).indexOf("airplane") >= 0
            onToggled: page.setExtra("airplane", checked)
        }
        QQC2.Label { opacity: 0.65; text: "Karoların yerini değiştirmek için açılır pencerede herhangi bir karoya basılı tutup sürükleyebilirsin." }
        ActionButton {
            text: "Karo sırasını varsayılana sıfırla"
            iconNames: ["edit-undo", "view-refresh"]
            enabled: page.cfg_tileOrder !== ""
            onClicked: page.cfg_tileOrder = ""
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Panel içeriği" }
        QQC2.CheckBox { id: mediaCheck; Kirigami.FormData.label: "Bölümler:"; text: "Medya kartı" }
        QQC2.CheckBox { id: slidersCheck; text: "Parlaklık ve ses kaydırıcıları" }
        QQC2.CheckBox { id: statsCheck; text: "CPU / RAM şeridi (Modern düzen)" }
        QQC2.CheckBox { id: hintCheck; text: "Alt ipucu satırı" }
        QQC2.CheckBox { id: volFbCheck; text: "Ses değiştirirken önizleme sesi çal" }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Panelde görünen simgeler" }
        QQC2.CheckBox { id: pWifi; Kirigami.FormData.label: "Simgeler:"; text: "Wi-Fi / ağ" }
        QQC2.CheckBox { id: pBt; text: "Bluetooth" }
        QQC2.CheckBox { id: pVol; text: "Ses (tekerlek: ses, orta tık: sessiz)" }
        QQC2.CheckBox { id: pBat; text: "Pil" }
        QQC2.CheckBox { id: pBatTxt; text: "Pil yüzdesini yaz"; enabled: pBat.checked }
        GlassTextField { id: panelIconField; Kirigami.FormData.label: "Özel panel simgesi:"; placeholderText: "boş = durum simgeleri (ör. preferences-system)" }
    }
}
