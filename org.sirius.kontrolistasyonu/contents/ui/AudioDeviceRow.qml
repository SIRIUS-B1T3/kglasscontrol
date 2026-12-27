import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import "parsers.js" as P

ColumnLayout {
    id: dr
    property var app
    property var dev
    property bool isSink: true
    property real maxVol: 1.0
    readonly property var be: app.be
    Layout.fillWidth: true
    spacing: 0

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.RadioButton {
            Layout.fillWidth: true
            text: dr.dev.label
            checked: dr.dev.isDefault
            onClicked: dr.isSink ? dr.be.setSink(dr.dev.name) : dr.be.setSource(dr.dev.name)
        }
        IconButton {
            id: more
            visible: dr.isSink || dr.dev.profiles.length > 0
            app: dr.app; flat: true; iconSize: 16
            implicitWidth: 28; implicitHeight: 28
            iconNames: ["overflow-menu", "view-more-symbolic", "application-menu"]
            onClicked: menu.popup(more, 0, more.height)
        }
    }
    HSlider {
        Layout.fillWidth: true
        app: dr.app; showChevron: false; slim: true; plainIcon: true
        textScale: dr.maxVol
        iconNames: dr.isSink ? P.volIcons(dr.dev.vol, dr.dev.mute)
                             : (dr.dev.mute ? ["microphone-sensitivity-muted", "audio-input-microphone-muted", "audio-input-microphone"] : ["audio-input-microphone", "microphone-sensitivity-high"])
        value: dr.dev.mute ? 0 : Math.min(1, dr.dev.vol / dr.maxVol)
        peakLevel: (dr.isSink && dr.dev.isDefault && !dr.dev.mute) ? dr.be.audioPeak : 0
        onPressedChanged: { dr.be.audioDragging = pressed; if (!pressed && dr.isSink) dr.app.volFeedback() }
        onMoved: v => dr.isSink ? dr.be.setSinkVolume(dr.dev.name, v * dr.maxVol) : dr.be.setSourceVolume(dr.dev.name, v * dr.maxVol)
        onIconClicked: dr.isSink ? dr.be.toggleSinkMute(dr.dev.name) : dr.be.toggleSourceMute(dr.dev.name)
    }
    DeviceMenu {
        id: menu
        profiles: dr.dev.profiles
        card: dr.dev.card
        playAllVisible: dr.isSink
        onPlayAll: dr.be.setSink(dr.dev.name)
        onProfilePicked: (card, profile) => dr.be.setCardProfile(card, profile)
    }
}
