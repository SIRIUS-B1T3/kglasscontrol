import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: appPage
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
    property alias cfg_blurContrast: blurContrastSlider.value
    property alias cfg_blurIntensity: blurIntensitySlider.value
    property alias cfg_blurSaturation: blurSaturationSlider.value
    property double cfg_blurContrastDefault
    property double cfg_blurIntensityDefault
    property double cfg_blurSaturationDefault
    property alias cfg_glassTint: glassTintSlider.value
    property alias cfg_glassBlur: glassBlurSlider.value
    property int cfg_glassTintDefault; property int cfg_glassBlurDefault

    property int kwinBlurStrength: 10
    property int kwinNoiseStrength: 2
    property bool _kwinLoaded: false

    P5Support.DataSource {
        id: kwinExec
        engine: "executable"
        connectedSources: []
        onNewData: (src, data) => {
            kwinExec.disconnectSource(src)
            if (src.indexOf("##READ_KWIN_BLUR##") >= 0) {
                var lines = (data["stdout"] || "").trim().split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var l = lines[i].trim()
                    if (l.indexOf("STRENGTH=") === 0) {
                        var v = parseInt(l.substring(9), 10)
                        if (!isNaN(v) && v >= 1 && v <= 15) appPage.kwinBlurStrength = v
                    } else if (l.indexOf("NOISE=") === 0) {
                        var n = parseInt(l.substring(6), 10)
                        if (!isNaN(n) && n >= 0 && n <= 14) appPage.kwinNoiseStrength = n
                    }
                }
                appPage._kwinLoaded = true
            }
        }
    }
    Timer {
        id: kwinApplyTimer
        interval: 140
        repeat: false
        onTriggered: {
            var s = Math.max(1, Math.min(15, Math.round(appPage.kwinBlurStrength)))
            var n = Math.max(0, Math.min(14, Math.round(appPage.kwinNoiseStrength)))
            var cmd = "kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength " + s
                    + " && kwriteconfig6 --file kwinrc --group Effect-blur --key NoiseStrength " + n
                    + " && qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur >/dev/null 2>&1 || true"
            kwinExec.connectSource(cmd)
        }
    }
    Component.onCompleted: {
        kwinExec.connectSource("echo '##READ_KWIN_BLUR##'; echo \"STRENGTH=$(kreadconfig6 --file kwinrc --group Effect-blur --key BlurStrength 2>/dev/null)\"; echo \"NOISE=$(kreadconfig6 --file kwinrc --group Effect-blur --key NoiseStrength 2>/dev/null)\"")
    }
    property alias cfg_popupWidth: widthSpin.value
    property alias cfg_animations: animCheck.checked
    property alias cfg_animSpeed: speedSlider.value
    property int cfg_layoutDefault; property int cfg_tileShapeDefault; property int cfg_columnsDefault
    property int cfg_cardRadiusDefault; property int cfg_cardOpacityDefault; property bool cfg_glassDefault
    property int cfg_backgroundStyleDefault; property int cfg_panelOpacityDefault; property int cfg_popupWidthDefault
    property bool cfg_animationsDefault; property int cfg_animSpeedDefault

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        ConfigSearchBar {
            id: searchBar
            currentTab: "Görünüm"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 32
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            QQC2.ComboBox {
                id: layoutBox
                Kirigami.FormData.label: "Düzen:"
                visible: searchBar.matches("duzen layout modern ozgun klasik kompakt medya kaydirici")
                model: ["Modern (medya bandı üstte, alt kullanıcı çubuğu)", "Özgün (dikey hap kaydırıcılar)", "Klasik (yatay kaydırıcılar)", "Kompakt (tek satır medya)"]
            }
            QQC2.ComboBox {
                id: shapeBox
                Kirigami.FormData.label: "Karo şekli:"
                visible: searchBar.matches("karo sekli yumusak kare squircle daire genis kart hap")
                model: ["Yumuşak kare (squircle)", "Daire", "Kare", "Geniş kart", "Hap (ikon üstte, oklu bölmeli)"]
            }
            QQC2.SpinBox {
                id: colSpin
                Kirigami.FormData.label: "Karo sütunu:"
                visible: searchBar.matches("karo sutun kolon sayi")
                from: 3; to: 5; enabled: shapeBox.currentIndex !== 3
            }
            QQC2.SpinBox {
                id: widthSpin
                Kirigami.FormData.label: "Panel genişliği (px):"
                visible: searchBar.matches("panel genislik width px boyut")
                from: 340; to: 560; stepSize: 10
            }

            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Kartlar"
                visible: searchBar.matches("kart kose yuvarlak radius dolgu yogunluk cam efekt album kapak bulaniklik blur medya")
            }
            RowLayout {
                Kirigami.FormData.label: "Köşe yuvarlaklığı:"
                visible: searchBar.matches("kart kose yuvarlak radius px")
                QQC2.Slider { id: radiusSlider; from: 0; to: 36; stepSize: 1 }
                QQC2.Label { text: radiusSlider.value + " px" }
            }
            RowLayout {
                Kirigami.FormData.label: "Kart dolgu yoğunluğu:"
                visible: searchBar.matches("kart dolgu yogunluk opaklik")
                QQC2.Slider { id: opacitySlider; from: 0; to: 30; stepSize: 1 }
                QQC2.Label { text: "%" + opacitySlider.value }
            }
            QQC2.CheckBox {
                id: glassCheck
                Kirigami.FormData.label: "Cam efekti:"
                visible: searchBar.matches("kart cam efekti kenarlik isik degrade glass")
                text: "İnce kenarlık ve ışık degradesi"
            }
            QQC2.CheckBox {
                id: mediaBlurCheck
                Kirigami.FormData.label: "Albüm kapağı bulanıklığı:"
                visible: searchBar.matches("album kapak bulaniklik blur medya kart arka plan")
                text: "Medya kartlarında albüm kapağını bulanık arka plan yap (tüm düzenler)"
            }
            QQC2.CheckBox {
                id: panelMediaBlurCheck
                visible: searchBar.matches("album kapak bulaniklik blur tum kontrol panel arka plan")
                text: "Çalan albüm kapağını tüm kontrol paneli arka planına uygula"
            }

            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Açılır pencere ve konum"
                visible: searchBar.matches("acilir pencere popup konum mod akilli otomatik buton sol orta sag sabit ekran bosluk gap yatay ince ayar")
            }
            QQC2.ComboBox {
                id: popupBox
                Kirigami.FormData.label: "Açılır pencere:"
                visible: searchBar.matches("acilir pencere popup plasma standart cercevesiz")
                model: ["Plasma'nın standart popup'ı (tema çerçevesi görünür)", "Kendi penceresi (çerçevesiz, köşeler tamamen yuvarlak)"]
            }
            QQC2.ComboBox {
                id: alignBox
                Kirigami.FormData.label: "Konum modu:"
                visible: searchBar.matches("acilir pencere konum mod hiza akilli otomatik buton sol orta sag sabit ekran")
                enabled: popupBox.currentIndex === 1
                model: [
                    "Akıllı Otomatik (ekran kenarına göre kendini hizalar)",
                    "Butonun Solu (tıklanan yerin sol kenarı = 0)",
                    "Butonu Ortala",
                    "Butonun Sağı (tıklanan yerin sağ kenarı)",
                    "Sabit Ekran Konumu (aşağıdan seç)"
                ]
            }
            GridLayout {
                Kirigami.FormData.label: "Ekran konumu:"
                visible: popupBox.currentIndex === 1 && alignBox.currentIndex === 4 && searchBar.matches("ekran konum sabit sol orta sag ust alt")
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
                visible: searchBar.matches("panelden bosluk gap mesafe px")
                enabled: popupBox.currentIndex === 1
                QQC2.Slider { id: gapSlider; from: 0; to: 48; stepSize: 2 }
                QQC2.Label { text: Math.round(gapSlider.value) + " px"; Layout.minimumWidth: 42 }
            }
            RowLayout {
                Kirigami.FormData.label: "Yatay ince ayar:"
                visible: searchBar.matches("yatay ince ayar offset kaydir px")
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
                visible: searchBar.matches("akilli otomatik konum ekran kenar")
                wrapMode: Text.WordWrap
                opacity: 0.65
                font.pixelSize: 11
                text: "Akıllı Otomatik mod, panelin hangi kenarda (alt/üst/sol/sağ) ve butonun ekranın neresinde olduğuna bakıp pencereyi taşmadan konumlandırır."
            }

            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Arka plan"
                visible: searchBar.matches("arka plan background kwin bulaniklik blur cercevesiz saydam kart golge ozel opaklik opacity cam duvar kagidi")
            }
            QQC2.ComboBox {
                id: bgBox
                Kirigami.FormData.label: "Panel arka planı:"
                visible: searchBar.matches("panel arka plan background kwin bulaniklik blur cercevesiz saydam kart golge duvar kagidi")
                model: ["Gerçek KWin bulanıklığı (canlı arka plan blur + gölge)", "Çerçevesiz saydam kart (ekstra yuvarlak köşe, gölgeli)", "Duvar kâğıdı camı (sadece masaüstü duvar kâğıdını bulanıklaştırır)"]
            }
            RowLayout {
                Kirigami.FormData.label: "Özel kart opaklığı:"
                visible: searchBar.matches("ozel kart opaklik opacity saydam blur")
                enabled: bgBox.currentIndex === 1
                QQC2.Slider { id: panelOpSlider; from: 40; to: 100; stepSize: 1 }
                QQC2.Label { text: "%" + panelOpSlider.value }
            }
            RowLayout {
                Kirigami.FormData.label: "Canlı blur kontrastı:"
                visible: bgBox.currentIndex === 1 && searchBar.matches("canli blur bulaniklik kontrast cam")
                QQC2.Slider { id: blurContrastSlider; from: 0.5; to: 2.0; stepSize: 0.05 }
                QQC2.Label { text: blurContrastSlider.value.toFixed(2) }
            }
            RowLayout {
                Kirigami.FormData.label: "Canlı blur yoğunluğu:"
                visible: bgBox.currentIndex === 1 && searchBar.matches("canli blur bulaniklik yogunluk cam")
                QQC2.Slider { id: blurIntensitySlider; from: 0.5; to: 2.0; stepSize: 0.05 }
                QQC2.Label { text: blurIntensitySlider.value.toFixed(2) }
            }
            RowLayout {
                Kirigami.FormData.label: "Canlı blur doygunluğu:"
                visible: bgBox.currentIndex === 1 && searchBar.matches("canli blur bulaniklik doygunluk renk cam")
                QQC2.Slider { id: blurSaturationSlider; from: 0.5; to: 2.5; stepSize: 0.05 }
                QQC2.Label { text: blurSaturationSlider.value.toFixed(2) }
            }
            RowLayout {
                Kirigami.FormData.label: "KWin blur gücü:"
                visible: bgBox.currentIndex === 1 && searchBar.matches("kwin blur bulaniklik guc seviye")
                QQC2.Slider {
                    from: 1; to: 15; stepSize: 1
                    value: appPage.kwinBlurStrength
                    onMoved: { appPage.kwinBlurStrength = Math.round(value); if (appPage._kwinLoaded) kwinApplyTimer.restart() }
                }
                QQC2.Label { text: appPage.kwinBlurStrength + " / 15" }
            }
            RowLayout {
                Kirigami.FormData.label: "KWin kumlanma (noise):"
                visible: bgBox.currentIndex === 1 && searchBar.matches("kwin blur kumlanma noise doku")
                QQC2.Slider {
                    from: 0; to: 14; stepSize: 1
                    value: appPage.kwinNoiseStrength
                    onMoved: { appPage.kwinNoiseStrength = Math.round(value); if (appPage._kwinLoaded) kwinApplyTimer.restart() }
                }
                QQC2.Label { text: appPage.kwinNoiseStrength + " / 14" }
            }
            RowLayout {
                Kirigami.FormData.label: "Cam: arka plan rengi yoğunluğu:"
                visible: searchBar.matches("cam arka plan renk yogunluk tint")
                enabled: bgBox.currentIndex === 2
                QQC2.Slider { id: glassTintSlider; from: 10; to: 95; stepSize: 1 }
                QQC2.Label { text: "%" + glassTintSlider.value }
            }
            RowLayout {
                Kirigami.FormData.label: "Cam: bulanıklık:"
                visible: searchBar.matches("cam bulaniklik blur")
                enabled: bgBox.currentIndex === 2
                QQC2.Slider { id: glassBlurSlider; from: 0; to: 100; stepSize: 1 }
                QQC2.Label { text: "%" + glassBlurSlider.value }
            }
            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 22
                visible: searchBar.matches("cam duvar kagidi bulaniklik blur")
                wrapMode: Text.WordWrap
                opacity: 0.65
                text: "Cam modu, duvar kâğıdının popup altındaki bölümünü bulanıklaştırıp çizer (sabit duvar kâğıdı; pencerelerin arkasını bulanıklaştırmaz). Gerçek pencere blur'ü için KWin bulanıklığı modunu kullanabilirsin."
            }

            Item {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "Animasyonlar"
                visible: searchBar.matches("animasyon hiz speed etkin")
            }
            QQC2.CheckBox {
                id: animCheck
                Kirigami.FormData.label: "Animasyonlar:"
                visible: searchBar.matches("animasyon etkin")
                text: "Etkin"
            }
            RowLayout {
                Kirigami.FormData.label: "Hız:"
                visible: searchBar.matches("animasyon hiz speed")
                enabled: animCheck.checked
                QQC2.Slider { id: speedSlider; from: 40; to: 200; stepSize: 10 }
                QQC2.Label { text: "%" + speedSlider.value }
            }
        }
    }
}
