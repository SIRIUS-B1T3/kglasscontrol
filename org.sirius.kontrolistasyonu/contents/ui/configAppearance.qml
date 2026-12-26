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
    property alias cfg_backgroundStyle: bgBox.currentIndex
    property alias cfg_popupMode: popupBox.currentIndex
    property int cfg_popupModeDefault
    property alias cfg_popupAlign: alignBox.currentIndex
    property int cfg_popupAlignDefault
    property alias cfg_popupOffsetX: offsetXSpin.value
    property int cfg_popupOffsetXDefault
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

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Arka plan" }
        QQC2.ComboBox {
            id: popupBox
            Kirigami.FormData.label: "Açılır pencere:"
            model: ["Plasma'nın standart popup'ı (tema çerçevesi görünür)", "Kendi penceresi (çerçevesiz, köşeler tamamen yuvarlak)"]
        }
        QQC2.ComboBox {
            id: alignBox
            Kirigami.FormData.label: "Açılış hizalaması:"
            enabled: popupBox.currentIndex === 1
            model: ["Ortala (buton merkezinde)", "Sola hizala (butonun sol kenarı = 0)", "Sağa hizala (butonun sağ kenarı)"]
        }
        QQC2.SpinBox {
            id: offsetXSpin
            Kirigami.FormData.label: "Yatay kaydırma (px):"
            enabled: popupBox.currentIndex === 1
            from: -400; to: 400; stepSize: 5
        }
        QQC2.ComboBox {
            id: bgBox
            Kirigami.FormData.label: "Panel arka planı:"
            model: ["Plasma teması (KWin blur'ü, temaya bağlı)", "Saydam cam kart (çerçevesiz, alttaki pencere görünür) — önerilen", "Duvar kâğıdı camı (sadece masaüstü duvar kâğıdını bulanıklaştırır)"]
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
