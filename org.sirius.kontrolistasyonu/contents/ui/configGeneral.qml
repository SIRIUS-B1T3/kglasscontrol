import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_darkScheme: darkField.text
    property alias cfg_lightScheme: lightField.text
    property alias cfg_pollMs: pollSpin.value
    property string cfg_darkSchemeDefault
    property string cfg_lightSchemeDefault
    property int cfg_pollMsDefault

    Kirigami.FormLayout {
        GlassTextField { id: darkField; Kirigami.FormData.label: "Koyu renk şeması:"; placeholderText: "BreezeDark" }
        GlassTextField { id: lightField; Kirigami.FormData.label: "Açık renk şeması:"; placeholderText: "BreezeLight" }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.65
            text: "Koyu Tema karosu bu iki şema arasında geçiş yapar. Adları görmek için terminalde: plasma-apply-colorscheme --list-schemes"
        }
        QQC2.SpinBox { id: pollSpin; Kirigami.FormData.label: "Yenileme aralığı (ms):"; from: 500; to: 10000; stepSize: 250 }
    }
}
