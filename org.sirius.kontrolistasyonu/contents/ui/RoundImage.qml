import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

Item {
    id: ri
    property alias source: img.source
    property real radius: width / 2
    property var fallbackNames: ["user-identity", "user", "avatar-default"]
    readonly property bool ready: img.status === Image.Ready

    Rectangle {
        anchors.fill: parent
        radius: ri.radius
        color: Qt.alpha(Kirigami.Theme.highlightColor, 0.22)
        visible: !ri.ready
    }
    SysIcon {
        anchors.centerIn: parent
        width: parent.width * 0.55
        height: width
        names: ri.fallbackNames
        visible: !ri.ready
    }
    Image {
        id: img
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        sourceSize.width: ri.width * 2
        sourceSize.height: ri.height * 2
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: ri.radius
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: img
        maskEnabled: true
        maskSource: mask
        visible: ri.ready
    }
}
