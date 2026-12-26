import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: genPage
    property alias cfg_darkScheme: darkField.text
    property alias cfg_lightScheme: lightField.text
    property alias cfg_pollMs: pollSpin.value
    property string cfg_darkSchemeDefault
    property string cfg_lightSchemeDefault
    property int cfg_pollMsDefault
    property string resetNotice: ""

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (src) => {
            exec.disconnectSource(src)
            genPage.resetNotice = "Küresel ayar dosyası silindi. Varsayılan ayarlar bir sonraki yeniden yüklemede geçerli olacak."
        }
    }

    Kirigami.FormLayout {
        GlassTextField { id: darkField; Kirigami.FormData.label: "Koyu renk şeması:"; placeholderText: "BreezeDark" }
        GlassTextField { id: lightField; Kirigami.FormData.label: "Açık renk şeması:"; placeholderText: "BreezeLight" }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.65
            text: "Koyu Tema karosu bu iki şema arasında geçiş yapar. Adları görmek için terminalde: plasma-apply-colorscheme --list-schemes"
        }
        QQC2.SpinBox { id: pollSpin; Kirigami.FormData.label: "Yenileme aralığı (ms):"; from: 500; to: 10000; stepSize: 250 }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Küresel Ayar Dosyası" }
        QQC2.Label {
            Kirigami.FormData.label: "Konum:"
            text: "~/.config/kglasscontrol/config.json"
            opacity: 0.8
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.65
            text: "Tüm ayarların bu dosyada saklanır; güncellemelerde, eski sürüme dönüşlerde veya widget'ı başka panele taşıdığında ayarların korunur."
        }
        ActionButton {
            text: "Küresel ayar dosyasını sıfırla"
            iconNames: ["edit-delete", "edit-undo"]
            onClicked: exec.connectSource("rm -f \"$HOME/.config/kglasscontrol/config.json\"")
        }
        QQC2.Label {
            visible: genPage.resetNotice !== ""
            text: genPage.resetNotice
            color: Kirigami.Theme.positiveTextColor
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }
    }
}
