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
        antialiasing: true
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
        cache: false
        smooth: true
        mipmap: true
        antialiasing: true
        visible: false
        sourceSize.width: Math.max(128, ri.width * 3)
        sourceSize.height: Math.max(128, ri.height * 3)
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: ri.radius
        antialiasing: true
        smooth: true
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
    }
    MultiEffect {
        anchors.fill: parent
        source: img
        smooth: true
        antialiasing: true
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.42
        maskSpreadAtMin: 0.18
        visible: ri.ready
    }
}
