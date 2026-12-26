import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

// Özel komut karoları: ilk basışta komutu çalıştır, ikinci basışta seçilen davranış.
KCM.SimpleKCM {
    id: page
    property string cfg_customTiles
    property string cfg_customTilesDefault
    property string lastSaved: ""

    ListModel { id: lm }

    function load() {
        lm.clear()
        try {
            JSON.parse(cfg_customTiles).forEach(function (t) {
                lm.append({ name: t.name || "", icon: t.icon || "", cmd: t.cmd || "", second: parseInt(t.second) || 0, cmd2: t.cmd2 || "", check: t.check || "" })
            })
        } catch (e) {}
        lastSaved = cfg_customTiles
    }
    function save() {
        var a = []
        for (var i = 0; i < lm.count; i++) {
            var t = lm.get(i)
            a.push({ name: t.name, icon: t.icon, cmd: t.cmd, second: t.second, cmd2: t.cmd2, check: t.check })
        }
        lastSaved = JSON.stringify(a)
        cfg_customTiles = lastSaved
    }
    onCfg_customTilesChanged: if (cfg_customTiles !== lastSaved) load()
    Component.onCompleted: load()

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 30
            wrapMode: Text.WordWrap
            text: "Burada eklediğin her komut, kontrol merkezinde bir karo olur. Karoya ilk basışta komut çalışır; ikinci basışta aşağıdan seçtiğin davranış uygulanır. Örnekler:\n• VS Code — komut: code  ·  ikinci basış: Süreci kapat  ·  desen: code\n• Profil — komut: powerprofilesctl set performance  ·  ikinci basış: İkinci komut  ·  powerprofilesctl set balanced"
            opacity: 0.8
        }

        Repeater {
            model: lm
            delegate: Kirigami.AbstractCard {
                id: customCard
                required property int index
                required property var model
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 30
                contentItem: Kirigami.FormLayout {
                    GlassTextField { Kirigami.FormData.label: "Ad:"; text: customCard.model.name; onTextEdited: { lm.setProperty(customCard.index, "name", text); page.save() } }
                    GlassTextField { Kirigami.FormData.label: "İkon adı:"; text: customCard.model.icon; placeholderText: "ör. com.visualstudio.code, utilities-terminal"; onTextEdited: { lm.setProperty(customCard.index, "icon", text); page.save() } }
                    GlassTextField { Kirigami.FormData.label: "Komut:"; text: customCard.model.cmd; placeholderText: "ör. code"; onTextEdited: { lm.setProperty(customCard.index, "cmd", text); page.save() } }
                    QQC2.ComboBox {
                        Kirigami.FormData.label: "Tekrar basılınca:"
                        model: ["Aynı komutu tekrar çalıştır", "İkinci komutu çalıştır", "Süreci kapat (desen)", "Hiçbir şey yapma (sadece durumu sıfırla)"]
                        currentIndex: customCard.model.second
                        onActivated: { lm.setProperty(customCard.index, "second", currentIndex); page.save() }
                    }
                    GlassTextField {
                        Kirigami.FormData.label: customCard.model.second === 2 ? "Kapatılacak süreç deseni:" : "İkinci komut:"
                        enabled: customCard.model.second === 1 || customCard.model.second === 2
                        text: customCard.model.cmd2
                        placeholderText: customCard.model.second === 2 ? "ör. code (boşsa komut adı kullanılır)" : "ör. powerprofilesctl set balanced"
                        onTextEdited: { lm.setProperty(customCard.index, "cmd2", text); page.save() }
                    }
                    GlassTextField {
                        Kirigami.FormData.label: "Durum denetimi (isteğe bağlı):"
                        text: customCard.model.check
                        placeholderText: "0 dönerse karo aktif görünür, ör. pgrep -x code"
                        onTextEdited: { lm.setProperty(customCard.index, "check", text); page.save() }
                    }
                    ActionButton {
                        text: "Bu karoyu sil"
                        iconNames: ["edit-delete"]
                        onClicked: { lm.remove(customCard.index); page.save() }
                    }
                }
            }
        }

        ActionButton {
            text: "Karo ekle"
            highlighted: true
            iconNames: ["list-add"]
            onClicked: { lm.append({ name: "Yeni karo", icon: "system-run", cmd: "", second: 0, cmd2: "", check: "" }); page.save() }
        }
    }
}
