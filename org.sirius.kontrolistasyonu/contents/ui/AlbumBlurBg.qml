import QtQuick
import QtQuick.Effects

// Çalan medyanın albüm kapağını kart/panel alanından taşırarak bulanıklaştırır ve yuvarlak maskeyle kırpar.
// Kenarlarda saydam piksel karışmadığı için gölge/hale oluşmaz.
Item {
    id: ab
    property string source: ""
    property real radius: 22
    property real tintAlpha: 0.28
    property real blurAmount: 1.0
    property bool active: true
    readonly property bool ready: active && art.status === Image.Ready && source !== ""

    Rectangle {
        id: bgMask
        anchors.fill: parent
        radius: ab.radius
        visible: false
        layer.enabled: true
    }

    Item {
        anchors.fill: parent
        visible: ab.ready
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: bgMask }

        Item {
            anchors.fill: parent
            clip: true

            Image {
                id: art
                anchors.fill: parent
                anchors.margins: -40
                source: ab.active ? ab.source : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: false
                sourceSize.width: 360
                sourceSize.height: 360
            }

            MultiEffect {
                anchors.fill: art
                source: art
                blurEnabled: true
                blur: ab.blurAmount
                blurMax: 48
                saturation: 0.12
                autoPaddingEnabled: false
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, ab.tintAlpha)
            }
        }
    }
}
