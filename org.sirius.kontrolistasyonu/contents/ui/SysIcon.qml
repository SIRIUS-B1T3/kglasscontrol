import QtQuick
import org.kde.kirigami as Kirigami

// Tek bir Kirigami.Icon ile aday ikon listesini sırayla dener.
// Hem JS Array hem Qt QVariantList/QStringList (Repeater modelData) destekler.
// Yalnızca Kirigami.Icon.Error (status === 3) döndüğünde bir sonraki adaya geçer.
Item {
    id: root
    property var names: []
    property string fallbackIcon: ""
    property int rev: 0
    implicitWidth: 22
    implicitHeight: 22

    readonly property var cleanNames: {
        var out = []
        if (!names) return out
        if (typeof names === "string") {
            var single = names.trim()
            return single !== "" ? [single] : out
        }
        var len = names.length
        if (typeof len !== "number" || len <= 0) return out
        for (var i = 0; i < len; ++i) {
            var s = String(names[i] || "").trim()
            if (s !== "" && out.indexOf(s) < 0) out.push(s)
        }
        return out
    }

    property int tryIdx: 0
    property bool _resetting: false
    readonly property string namesKey: cleanNames.join("|") + "#" + rev
    onNamesKeyChanged: {
        tryIdx = 0
        _resetting = true
        Qt.callLater(function () { root._resetting = false })
    }

    Kirigami.Icon {
        id: ic
        anchors.fill: parent
        source: root._resetting ? ""
                : ((root.tryIdx >= 0 && root.tryIdx < root.cleanNames.length)
                   ? root.cleanNames[root.tryIdx]
                   : root.fallbackIcon)
        fallback: (root.tryIdx >= root.cleanNames.length - 1) ? root.fallbackIcon : ""
        roundToIconSize: false
        onStatusChanged: {
            if (!root._resetting && status === Kirigami.Icon.Error && root.tryIdx + 1 < root.cleanNames.length) {
                root.tryIdx = root.tryIdx + 1
            }
        }
    }
}
