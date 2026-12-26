import QtQuick
import QtQml
import QtQuick.Controls as QQC2

// Ses aygıtı "…" menüsü: tüm sesleri bu aygıttan çal + kart profilleri
QQC2.Menu {
    id: menu
    property var profiles: []
    property string card: ""
    property bool playAllVisible: false
    signal playAll()
    signal profilePicked(string card, string profile)

    QQC2.MenuItem {
        text: "Bu aygıt aracılığıyla tüm sesleri çal"
        visible: menu.playAllVisible
        height: visible ? implicitHeight : 0
        onTriggered: menu.playAll()
    }
    QQC2.MenuSeparator {
        visible: menu.playAllVisible && menu.profiles.length > 0
        height: visible ? implicitHeight : 0
    }
    QQC2.MenuItem {
        text: "Profiller"
        enabled: false
        visible: menu.profiles.length > 0
        height: visible ? implicitHeight : 0
    }
    Instantiator {
        model: menu.profiles
        delegate: QQC2.MenuItem {
            required property var modelData
            text: modelData.desc
            checkable: true
            checked: modelData.active
            onTriggered: menu.profilePicked(menu.card, modelData.name)
        }
        onObjectAdded: (index, object) => menu.insertItem(3 + index, object)
        onObjectRemoved: (index, object) => menu.removeItem(object)
    }
}
