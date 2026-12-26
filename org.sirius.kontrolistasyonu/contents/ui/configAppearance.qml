import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_layout: layoutBox.currentIndex
    property alias cfg_tileShape: shapeBox.currentIndex
    property alias cfg_columns: colSpin.value
    property alias cfg_cardRadius: radiusSlider.value
    property alias cfg_cardOpacity: opacitySlider.value
    property alias cfg_glass: glassCheck.checked
    property alias cfg_mediaBlurBg: mediaBlurCheck.checked
    property alias cfg_panelMediaBlur: panelMediaBlurCheck.checked
    property bool cfg_mediaBlurBgDefault
    property bool cfg_panelMediaBlurDefault
    property alias cfg_backgroundStyle: bgBox.currentIndex
    property alias cfg_popupMode: popupBox.currentIndex
    property int cfg_popupModeDefault
    property alias cfg_popupAlign: alignBox.currentIndex
    property int cfg_popupAlignDefault
    property int cfg_popupCorner
    property int cfg_popupCornerDefault
    property alias cfg_popupOffsetX: offsetXSlider.value
    property int cfg_popupOffsetXDefault
    property alias cfg_popupGap: gapSlider.value
    property int cfg_popupGapDefault
    property alias cfg_panelOpacity: panelOpSlider.value
    property alias cfg_glassTint: glassTintSlider.value
    property alias cfg_glassBlur: glassBlurSlider.value
    property int cfg_glassTintDefault; property int cfg_glassBlurDefault
    property alias cfg_popupWidth: widthSpin.value
    property alias cfg_animations: animCheck.checked
    property alias cfg_animSpeed: speedSlider.value
    property int cfg_layoutDefault; property int cfg_tileShapeDefault; property int cfg_columnsDefault
    property int cfg_cardRadiusDefault; property int cfg_cardOpacityDefault; property bool cfg_glassDefault
    property int cfg_backgroundStyleDefault; property int cfg_panelOpacityDefault; property int cfg_popupWidthDefault
    property bool cfg_animationsDefault; property int cfg_animSpeedDefault

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: layoutBox
            Kirigami.FormData.label: "Düzen:"
            model: ["Modern (medya bandı üstte, alt kullanıcı çubuğu)", "Özgün (dikey hap kaydırıcılar)", "Klasik (yatay kaydırıcılar)", "Kompakt (tek satır medya)"]
        }
        QQC2.ComboBox {
            id: shapeBox
            Kirigami.FormData.label: "Karo şekli:"
            model: ["Yumuşak kare (squircle)", "Daire", "Kare", "Geniş kart", "Hap (ikon üstte, oklu bölmeli)"]
        }
        QQC2.SpinBox { id: colSpin; Kirigami.FormData.label: "Karo sütunu:"; from: 3; to: 5; enabled: shapeBox.currentIndex !== 3 }
        QQC2.SpinBox { id: widthSpin; Kirigami.FormData.label: "Panel genişliği (px):"; from: 340; to: 560; stepSize: 10 }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Kartlar" }
        RowLayout {
            Kirigami.FormData.label: "Köşe yuvarlaklığı:"
            QQC2.Slider { id: radiusSlider; from: 0; to: 36; stepSize: 1 }
            QQC2.Label { text: radiusSlider.value + " px" }
        }
        RowLayout {
            Kirigami.FormData.label: "Kart dolgu yoğunluğu:"
            QQC2.Slider { id: opacitySlider; from: 0; to: 30; stepSize: 1 }
            QQC2.Label { text: "%" + opacitySlider.value }
        }
        QQC2.CheckBox { id: glassCheck; Kirigami.FormData.label: "Cam efekti:"; text: "İnce kenarlık ve ışık degradesi" }
        QQC2.CheckBox { id: mediaBlurCheck; Kirigami.FormData.label: "Albüm kapağı bulanıklığı:"; text: "Medya kartlarında albüm kapağını bulanık arka plan yap (tüm düzenler)" }
        QQC2.CheckBox { id: panelMediaBlurCheck; text: "Çalan albüm kapağını tüm kontrol paneli arka planına uygula" }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Açılır pencere ve konum" }
        QQC2.ComboBox {
            id: popupBox
            Kirigami.FormData.label: "Açılır pencere:"
            model: ["Plasma'nın standart popup'ı (tema çerçevesi görünür)", "Kendi penceresi (çerçevesiz, köşeler tamamen yuvarlak)"]
        }
        QQC2.ComboBox {
            id: alignBox
            Kirigami.FormData.label: "Konum modu:"
            enabled: popupBox.currentIndex === 1
            model: [
                "Akıllı Otomatik (ekran kenarına göre kendini hizalar)",
                "Butonun Solu (tıklanan yerin sol kenarı = 0)",
                "Butonu Ortala",
                "Butonun Sağı (tıklanan yerin sağ kenarı)",
                "Sabit Ekran Konumu (aşağıdan seç)"
            ]
        }
        // 3x2 Görsel ekran konumu seçicisi
        GridLayout {
            Kirigami.FormData.label: "Ekran konumu:"
            visible: popupBox.currentIndex === 1 && alignBox.currentIndex === 4
            columns: 3
            columnSpacing: 6
            rowSpacing: 6
            Repeater {
                model: ["Sol Üst", "Orta Üst", "Sağ Üst", "Sol Alt", "Orta Alt", "Sağ Alt"]
                delegate: ActionButton {
                    required property int index
                    required property string modelData
                    text: modelData
                    highlighted: cfg_popupCorner === index
                    implicitHeight: 30
                    leftPadding: 10; rightPadding: 10
                    onClicked: cfg_popupCorner = index
                }
            }
        }
        RowLayout {
            Kirigami.FormData.label: "Panelden boşluk:"
            enabled: popupBox.currentIndex === 1
            QQC2.Slider { id: gapSlider; from: 0; to: 48; stepSize: 2 }
            QQC2.Label { text: Math.round(gapSlider.value) + " px"; Layout.minimumWidth: 42 }
        }
        RowLayout {
            Kirigami.FormData.label: "Yatay ince ayar:"
            enabled: popupBox.currentIndex === 1
            QQC2.Slider { id: offsetXSlider; from: -300; to: 300; stepSize: 5 }
            QQC2.Label { text: (Math.round(offsetXSlider.value) > 0 ? "+" : "") + Math.round(offsetXSlider.value) + " px"; Layout.minimumWidth: 50 }
            ActionButton {
                text: "0"
                flat: true
                implicitHeight: 26
                leftPadding: 8; rightPadding: 8
                enabled: offsetXSlider.value !== 0
                onClicked: offsetXSlider.value = 0
            }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.65
            font.pixelSize: 11
            text: "Akıllı Otomatik mod, panelin hangi kenarda (alt/üst/sol/sağ) ve butonun ekranın neresinde olduğuna bakıp pencereyi taşmadan konumlandırır."
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Arka plan" }
        QQC2.ComboBox {
            id: bgBox
            Kirigami.FormData.label: "Panel arka planı:"
            model: ["Gerçek KWin bulanıklığı (canlı arka plan blur + gölge) — önerilen", "Çerçevesiz saydam kart (ekstra yuvarlak köşe, gölgeli)", "Duvar kâğıdı camı (sadece masaüstü duvar kâğıdını bulanıklaştırır)"]
        }
        RowLayout {
            Kirigami.FormData.label: "Özel kart opaklığı:"
            enabled: bgBox.currentIndex === 1
            QQC2.Slider { id: panelOpSlider; from: 40; to: 100; stepSize: 1 }
            QQC2.Label { text: "%" + panelOpSlider.value }
        }
        RowLayout {
            Kirigami.FormData.label: "Cam: arka plan rengi yoğunluğu:"
            enabled: bgBox.currentIndex === 2
            QQC2.Slider { id: glassTintSlider; from: 10; to: 95; stepSize: 1 }
            QQC2.Label { text: "%" + glassTintSlider.value }
        }
        RowLayout {
            Kirigami.FormData.label: "Cam: bulanıklık:"
            enabled: bgBox.currentIndex === 2
            QQC2.Slider { id: glassBlurSlider; from: 0; to: 100; stepSize: 1 }
            QQC2.Label { text: "%" + glassBlurSlider.value }
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.65
            text: "Cam modu, duvar kâğıdının popup altındaki bölümünü bulanıklaştırıp çizer (sabit duvar kâğıdı; pencerelerin arkasını bulanıklaştırmaz). Gerçek pencere blur'ü için Plasma teması modunu kullan: Masaüstü Efektleri → Bulanıklık açık ve Plasma temanın saydam olması gerekir. Kenarları yuvarlak, her pencere için gerçek blur isteyenler ayrıca kwin-effects-forceblur / better-blur-dx KWin efektini kurabilir."
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Animasyonlar" }
        QQC2.CheckBox { id: animCheck; Kirigami.FormData.label: "Animasyonlar:"; text: "Etkin" }
        RowLayout {
            Kirigami.FormData.label: "Hız:"
            enabled: animCheck.checked
            QQC2.Slider { id: speedSlider; from: 40; to: 200; stepSize: 10 }
            QQC2.Label { text: "%" + speedSlider.value }
        }
    }
}
