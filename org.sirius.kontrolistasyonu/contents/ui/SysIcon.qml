import QtQuick
import org.kde.kirigami as Kirigami

// Tek bir Kirigami.Icon ile aday ikon listesini sırayla dener.
// opacity: 0 gizli yoklama kullanmadığı için Qt Quick ikonu her zaman anında boyar ve doğrular;
// Breeze, Breeze Dark, Win11, Papirus, Adwaita gibi tüm ikon temalarında boş ikon bırakmaz.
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

    property int tryIdx: 0
    readonly property string namesKey: cleanNames.join("|")
    onNamesKeyChanged: tryIdx = 0

    function tryNext() {
        if (!ic.valid && ic.status !== Kirigami.Icon.Loading && tryIdx + 1 < cleanNames.length) {
            tryIdx = tryIdx + 1
        }
    }

    Kirigami.Icon {
        id: ic
        anchors.fill: parent
        source: (root.tryIdx >= 0 && root.tryIdx < root.cleanNames.length)
                ? root.cleanNames[root.tryIdx]
                : root.fallbackIcon
        fallback: (root.tryIdx >= root.cleanNames.length - 1) ? root.fallbackIcon : ""
        roundToIconSize: false
        onValidChanged: Qt.callLater(root.tryNext)
        onStatusChanged: Qt.callLater(root.tryNext)
        Component.onCompleted: Qt.callLater(root.tryNext)
    }
}
