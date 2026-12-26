import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// "Cam" arka plan: duvar kâğıdının, popup'ın bulunduğu bölgesini bulanıklaştırıp kartın arkasına çizer.
// (Gerçek KWin blur'ü değildir; pencere arkasındaki uygulamaları değil, duvar kâğıdını bulanıklaştırır.)
Item {
    id: g
    property string wallpaper: ""
    property real radius: 28
    property real tint: 0.55
    property real blurAmount: 1.0
    property bool active: false
    property point origin: Qt.point(0, 0)
    readonly property bool ready: wp.status === Image.Ready && wallpaper !== ""

    function update() {
        var p = g.mapToGlobal(0, 0)
        origin = Qt.point(p.x - Screen.virtualX, p.y - Screen.virtualY)
    }
    onActiveChanged: if (active) { update(); settle.restart(); refresh.restart() }
    onWallpaperChanged: refresh.restart()
    onWidthChanged: update()
    onHeightChanged: update()
    Timer { id: settle; interval: 400; onTriggered: g.update() }

    Image {
        id: wp
        x: 0; y: 0
        width: Screen.width
        height: Screen.height
        source: g.wallpaper ? "file://" + encodeURI(g.wallpaper) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.height: Screen.height
    }
    ShaderEffectSource {
        id: ses
        sourceItem: wp
        hideSource: true
        visible: false
        live: false
        recursive: false
        sourceRect: Qt.rect(g.origin.x, g.origin.y, g.width, g.height)
        textureSize: Qt.size(Math.max(1, g.width / 2), Math.max(1, g.height / 2))
        onSourceRectChanged: scheduleUpdate()
    }
    Timer { id: refresh; interval: 30; onTriggered: ses.scheduleUpdate() }
    Connections { target: g; function onOriginChanged() { refresh.restart() } function onReadyChanged() { refresh.restart() } }

    Rectangle { id: mask; anchors.fill: parent; radius: g.radius; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        source: ses
        visible: g.ready
        blurEnabled: true
        blur: g.blurAmount
        blurMax: 48
        saturation: 0.25
        brightness: 0.04
        maskEnabled: true
        maskSource: mask
        autoPaddingEnabled: false
    }
    Rectangle {
        anchors.fill: parent
        radius: g.radius
        color: Qt.alpha(Kirigami.Theme.backgroundColor, g.ready ? g.tint : Math.max(0.85, g.tint))
        border.width: 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
    }
}
