import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: b
    property var app
    property string iconName: ""
    property var iconNames: iconName ? [iconName] : []
    property bool highlighted: false
    property bool danger: false
    property int iconSize: 18
    property bool flat: false
    signal clicked()

    implicitWidth: 36
    implicitHeight: 36

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        scale: ma.pressed ? 0.88 : (ma.containsMouse ? 1.06 : 1)
        color: b.danger ? Kirigami.Theme.negativeTextColor
             : b.highlighted ? Kirigami.Theme.highlightColor
             : Qt.alpha(Kirigami.Theme.textColor, b.flat ? (ma.containsMouse ? 0.12 : 0) : (ma.containsMouse ? 0.2 : 0.1))
        Behavior on color { ColorAnimation { duration: b.app ? b.app.dur(130) : 0 } }
        Behavior on scale { NumberAnimation { duration: b.app ? b.app.dur(110) : 0; easing.type: Easing.OutBack } }
    }
    // normal durum: ikon rengi üst öğeden (ör. koyu medya bandında açık renk) devralınır
    Item {
        anchors.centerIn: parent
        width: b.iconSize
        height: b.iconSize
        visible: !(b.highlighted || b.danger)
        SysIcon { anchors.fill: parent; names: b.iconNames }
    }
    // vurgulu/tehlike durumu: seçim renk seti
    Item {
        anchors.centerIn: parent
        width: b.iconSize
        height: b.iconSize
        visible: b.highlighted || b.danger
        Kirigami.Theme.colorSet: Kirigami.Theme.Selection
        Kirigami.Theme.inherit: false
        SysIcon { anchors.fill: parent; names: b.iconNames }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
