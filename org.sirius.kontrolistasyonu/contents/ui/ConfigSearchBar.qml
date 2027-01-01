import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root
    property string currentTab: ""
    property alias text: searchField.text
    spacing: 6

    function norm(s) {
        return String(s || "")
            .toLowerCase()
            .replace(/ı/g, "i").replace(/İ/g, "i").replace(/i̇/g, "i")
            .replace(/ğ/g, "g").replace(/ü/g, "u").replace(/ş/g, "s")
            .replace(/ö/g, "o").replace(/ç/g, "c")
    }

    function matches(keywords) {
        var q = norm(searchField.text).trim()
        if (q === "") return true
        var hay = norm(keywords)
        var terms = q.split(/\s+/)
        for (var i = 0; i < terms.length; i++) {
            if (terms[i] !== "" && hay.indexOf(terms[i]) < 0) return false
        }
        return true
    }

    readonly property var catalog: [
        { tab: "Görünüm", label: "Düzen (Modern, Özgün, Klasik, Kompakt)", keys: "duzen layout modern ozgun klasik kompakt medya kaydirici" },
        { tab: "Görünüm", label: "Karo şekli, sütun sayısı ve panel genişliği", keys: "karo sekli sutun genislik width hap daire kare squircle" },
        { tab: "Görünüm", label: "Kart köşe yuvarlaklığı, dolgu yoğunluğu, cam efekti", keys: "kart kose yuvarlak radius dolgu cam glass efekt" },
        { tab: "Görünüm", label: "Albüm kapağı bulanıklığı (medya / tüm panel)", keys: "album kapak bulaniklik blur medya arka plan" },
        { tab: "Görünüm", label: "Açılır pencere modu, konum, panelden boşluk, yatay ince ayar", keys: "acilir pencere popup konum hiza otomatik sabit ekran kose bosluk gap yatay offset" },
        { tab: "Görünüm", label: "Panel arka planı ve özel kart opaklığı", keys: "panel arka plan background kwin bulaniklik cercevesiz saydam opaklik opacity duvar kagidi" },
        { tab: "Görünüm", label: "Animasyonlar ve animasyon hızı", keys: "animasyon hiz speed" },

        { tab: "Karolar ve Davranış", label: "Panel butonu ikonu / özel simge seçici", keys: "panel buton ikon simge icon degistir sec ozel kontrol merkezi" },
        { tab: "Karolar ve Davranış", label: "Panelde görünen durum simgeleri (Wi-Fi, BT, Ses, Pil)", keys: "panel simge wifi bluetooth ses pil yuzde" },
        { tab: "Karolar ve Davranış", label: "Karoya tıklama davranışı, fazla karoları daraltma (One UI) ve gösterilecek karolar", keys: "karo tikla daralt one ui daha fazla genislet satir wifi bluetooth rahatsiz etme gece isigi koyu tema guc tasarrufu kde connect kafein ekran al ucak modu sira sifirla" },
        { tab: "Karolar ve Davranış", label: "Panel içeriği (medya, kaydırıcı, CPU/RAM, ipucu, ses önizleme)", keys: "panel icerik medya kaydirici cpu ram serit ipucu ses onizleme feedback" },

        { tab: "Özel Komutlar", label: "Özel komut karoları ekle / düzenle", keys: "ozel komut custom tile script calistir terminal" },

        { tab: "Tema ve Sistem", label: "Koyu ve açık renk şeması", keys: "koyu acik tema renk semasi breeze dark light" },
        { tab: "Tema ve Sistem", label: "Yenileme aralığı (ms)", keys: "yenileme araligi poll ms sure" },
        { tab: "Tema ve Sistem", label: "Küresel ayar dosyası (~/.config/kglasscontrol/config.json)", keys: "kuresel ayar dosyasi config json sifirla" },

        { tab: "Güncelleme ve Sürüm", label: "Otomatik güncelleme denetimi ve kurulum", keys: "otomatik guncelleme denetim kurulum repo github release" },
        { tab: "Güncelleme ve Sürüm", label: "Sürüm geçmişi, eski sürüme dön", keys: "surum gecmis eski geri don version" },
        { tab: "Güncelleme ve Sürüm", label: "Yerel yedekler, konum, boyut ve silme", keys: "yerel yedek backup sil klasor boyut cevrimdisi" }
    ]

    readonly property var otherTabMatches: {
        var q = norm(searchField.text).trim()
        if (q === "") return []
        var out = []
        for (var i = 0; i < catalog.length; i++) {
            var it = catalog[i]
            if (it.tab === currentTab) continue
            if (matches(it.tab + " " + it.label + " " + it.keys)) out.push(it)
        }
        return out
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Item {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            SysIcon { anchors.fill: parent; names: ["edit-find", "search", "system-search"] }
        }

        GlassTextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: "Ayarlarda ara… (ör. ikon, opaklık, gece ışığı, yedek)"
        }

        ActionButton {
            visible: searchField.text !== ""
            flat: true
            text: "Temizle"
            iconNames: ["edit-clear", "window-close"]
            implicitHeight: 30
            onClicked: searchField.text = ""
        }
    }

    Rectangle {
        visible: root.otherTabMatches.length > 0
        Layout.fillWidth: true
        implicitHeight: otherCol.implicitHeight + 14
        radius: 10
        color: Qt.alpha(Kirigami.Theme.highlightColor, 0.12)
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.3)

        ColumnLayout {
            id: otherCol
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
            spacing: 2

            QQC2.Label {
                text: "Diğer sekmelerde eşleşen ayarlar:"
                font.bold: true
                font.pixelSize: 11
            }

            Repeater {
                model: root.otherTabMatches.slice(0, 5)
                delegate: QQC2.Label {
                    required property var modelData
                    text: "• " + modelData.tab + " → " + modelData.label
                    font.pixelSize: 11
                    opacity: 0.85
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }
    }
}
