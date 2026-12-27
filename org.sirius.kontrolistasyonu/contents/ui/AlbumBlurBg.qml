import QtQuick
import QtQuick.Effects

// Çalan medyanın albüm kapağını kart/panel alanından taşırarak bulanıklaştırır ve yuvarlak maskeyle kırpar.
// Kapak görselinin gerçek parlaklığını (16x16 örneklemle) ölçüp açık/koyu arka plana göre otomatik
// buzlu örtü rengi ve yüksek kontrastlı yazı/ikon rengi (contrastFg) üretir.
Item {
    id: ab
    property string source: ""
    property real radius: 22
    property real tintAlpha: 0.24
    property real blurAmount: 1.0
    property bool active: true
    readonly property bool ready: active && art.status === Image.Ready && source !== ""

    // Albüm kapağının ölçülen parlaklığı (0.0 koyu .. 1.0 açık)
    property real coverLuma: 0.25
    readonly property bool isLightCover: ready && coverLuma >= 0.56
    readonly property color contrastFg: isLightCover ? "#16191f" : "#ffffff"

    function sampleLuminance() {
        if (!ab.ready || !ab.source) return
        lumaCanvas.loadImage(ab.source)
    }

    Canvas {
        id: lumaCanvas
        width: 16; height: 16
        visible: false
        onImageLoaded: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            try {
                ctx.drawImage(ab.source, 0, 0, width, height)
                var data = ctx.getImageData(0, 0, width, height).data
                var sum = 0, count = 0
                for (var i = 0; i < data.length; i += 4) {
                    var a = data[i + 3] / 255
                    if (a < 0.1) continue
                    sum += (0.299 * data[i] + 0.587 * data[i + 1] + 0.114 * data[i + 2]) / 255
                    count++
                }
                if (count > 0) ab.coverLuma = sum / count
            } catch (e) {}
        }
    }

    onReadyChanged: if (ready) Qt.callLater(sampleLuminance)
    onSourceChanged: if (ready) Qt.callLater(sampleLuminance)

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
                saturation: 0.26
                brightness: ab.isLightCover ? 0.02 : 0.08
                autoPaddingEnabled: false
            }

            // Kapak parlaklığına uyarlanan buzlu cam örtüsü (koyu kapakta karartmaz, açık kapakta aydınlık kalır)
            Rectangle {
                anchors.fill: parent
                color: ab.isLightCover
                       ? Qt.rgba(1, 1, 1, Math.min(0.45, ab.tintAlpha + 0.10))
                       : Qt.rgba(0.06, 0.08, 0.11, Math.min(0.32, ab.tintAlpha))
            }
        }
    }
}
