import QtQuick
import org.kde.kirigami as Kirigami

// Aday ikon adlarından, kullanıcının ikon temasında GERÇEKTEN bulunan ilkini kullanır.
// Not: Kirigami.Icon yalnızca çizildiğinde "valid" hesaplar ve bulunamazsa varsayılan olarak "?" (unknown) çizer.
// Bu yüzden yoklama ikonları görünmez ama çizilir (opaklık ~0) ve fallback boş bırakılır.
Item {
    id: root
    property var names: []
    property string resolved: ""
    implicitWidth: 22
    implicitHeight: 22

    function recompute() {
        for (var i = 0; i < probes.count; ++i) {
            var p = probes.itemAt(i)
            if (p && p.valid) { resolved = root.names[i]; return }
        }
        // hiçbiri bulunamadıysa sonuncuyu dene (boş kalmasın)
        resolved = root.names.length > 0 ? root.names[root.names.length - 1] : ""
    }
    onNamesChanged: Qt.callLater(recompute)

    Repeater {
        id: probes
        model: root.names
        onItemAdded: Qt.callLater(root.recompute)
        delegate: Kirigami.Icon {
            width: 2
            height: 2
            opacity: 0.01
            fallback: ""
            roundToIconSize: false
            source: modelData
            onValidChanged: Qt.callLater(root.recompute)
            onStatusChanged: Qt.callLater(root.recompute)
        }
    }
    Kirigami.Icon {
        anchors.fill: parent
        source: root.resolved
        fallback: ""
        roundToIconSize: false
    }
}
