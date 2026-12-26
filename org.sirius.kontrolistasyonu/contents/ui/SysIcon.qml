import QtQuick
import org.kde.kirigami as Kirigami

// Aday ikon adlarından, kullanıcının ikon temasında (Breeze, Win11, Papirus vb.)
// GERÇEKTEN bulunan ilkini tam boyutunda gösterir. 2x2 yoklama hatası ve boş/görünmez ikon sorununu önler.
Item {
    id: root
    property var names: []
    property string fallbackIcon: ""
    implicitWidth: 22
    implicitHeight: 22

    readonly property var cleanNames: {
        var out = []
        if (!Array.isArray(names)) return out
        for (var i = 0; i < names.length; ++i) {
            var s = String(names[i] || "").trim()
            if (s !== "" && out.indexOf(s) < 0) out.push(s)
        }
        return out
    }

    property int activeIdx: 0

    function recompute() {
        for (var i = 0; i < rep.count; ++i) {
            var item = rep.itemAt(i)
            if (item && item.valid) {
                activeIdx = i
                return
            }
        }
        activeIdx = rep.count > 0 ? rep.count - 1 : -1
    }

    onCleanNamesChanged: Qt.callLater(recompute)

    Repeater {
        id: rep
        model: root.cleanNames
        onItemAdded: Qt.callLater(root.recompute)
        onItemRemoved: Qt.callLater(root.recompute)

        delegate: Kirigami.Icon {
            required property int index
            required property string modelData
            anchors.fill: parent
            source: modelData
            fallback: (index === root.cleanNames.length - 1) ? root.fallbackIcon : ""
            roundToIconSize: false
            opacity: (index === root.activeIdx) ? 1 : 0
            onValidChanged: root.recompute()
            onStatusChanged: root.recompute()
        }
    }
}
