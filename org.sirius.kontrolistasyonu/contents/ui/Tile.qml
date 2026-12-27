import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Item {
    id: tile
    property var app
    property var iconNames: []
    property string label
    property string subLabel
    property string badge: ""
    property bool active: false
    property bool hasPage: false
    property int order: 0
    property bool popupOpen: false
    property int shape: 0          // 0 squircle, 1 daire, 2 yumuşak kare, 3 geniş kart
    property int cardRadius: 24
    readonly property bool wide: shape === 3
    readonly property bool pill: shape === 4
    readonly property bool editing: app ? app.editMode : false
    readonly property bool isDragSource: editing && app && app.dragFromIdx === order
    readonly property bool isDropTarget: editing && dropArea.containsDrag && !isDragSource
    readonly property bool draggingNow: isDragSource && mouse.drag.active
    z: draggingNow ? 200 : (isDragSource ? 50 : 1)
    signal clicked()
    signal altClicked()            // sağ tık / ok işareti

    implicitHeight: pill ? 56 : (wide ? 58 : 96)
    clip: wide && !draggingNow

    transform: Translate {
        x: tile.draggingNow ? dragGhost.x : 0
        y: tile.draggingNow ? dragGhost.y : 0
        Behavior on x { enabled: !tile.draggingNow; NumberAnimation { duration: app ? app.dur(180) : 0; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !tile.draggingNow; NumberAnimation { duration: app ? app.dur(180) : 0; easing.type: Easing.OutCubic } }
    }

    // ── giriş animasyonu (düzenleme modunda sürükleyip bırakırken asla yeniden tetiklenmez) ──
    property bool entered: true
    opacity: entered ? (tile.draggingNow ? 0.92 : 1) : 0
    scale: entered ? (tile.draggingNow ? 1.07 : (tile.isDropTarget ? 1.04 : 1)) : 0.82
    Behavior on opacity { NumberAnimation { duration: app ? app.dur(200) : 0 } }
    Behavior on scale { NumberAnimation { duration: app ? app.dur(180) : 0; easing.type: Easing.OutCubic } }
    onPopupOpenChanged: {
        if (popupOpen && app && app.speed > 0 && !app.editMode) {
            entered = false
            enterTimer.interval = 30 + order * Math.round(38 * app.speed)
            enterTimer.restart()
        }
    }
    Timer { id: enterTimer; onTriggered: tile.entered = true }

    readonly property color baseColor: Qt.alpha(Kirigami.Theme.textColor, mouse.containsMouse ? 0.16 : 0.09)
    readonly property real shapeRadius: shape === 1 ? 999 : shape === 2 ? Math.max(6, cardRadius * 0.55) : 22

    // geniş kartta tüm kare, diğerlerinde ikon baloncuğu boyanır
    Rectangle {
        id: bg
        visible: !tile.pill
        x: 0; y: 0
        width: tile.wide ? tile.width : 58
        height: tile.wide ? tile.height : 58
        anchors.horizontalCenter: tile.wide ? undefined : parent.horizontalCenter
        radius: tile.wide ? Math.min(height / 2, Math.max(12, tile.cardRadius * 0.75)) : Math.min(tile.shapeRadius, width / 2)
        color: tile.active ? Kirigami.Theme.highlightColor : tile.baseColor
        border.width: tile.wide ? (tile.isDropTarget ? 2 : (tile.editing ? 1.5 : (app && app.glass ? 1 : 0))) : 0
        border.color: tile.isDropTarget ? Kirigami.Theme.highlightColor
                    : tile.editing ? Qt.alpha(Kirigami.Theme.highlightColor, 0.55)
                    : (tile.active ? Qt.lighter(Kirigami.Theme.highlightColor, 1.25) : Qt.alpha(Kirigami.Theme.textColor, 0.1))
        scale: mouse.pressed ? 0.95 : (mouse.containsMouse ? 1.02 : 1)
        Behavior on color { ColorAnimation { duration: app ? app.dur(200) : 0 } }
        Behavior on scale { NumberAnimation { duration: app ? app.dur(120) : 0; easing.type: Easing.OutBack } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: tile.active ? Qt.lighter(Kirigami.Theme.highlightColor, 1.16) : "transparent" }
            GradientStop { position: 1.0; color: "transparent" }
        }
        // aktif halka (nefes alır)
        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: parent.radius + 4
            color: "transparent"
            border.width: 2
            border.color: Kirigami.Theme.highlightColor
            opacity: tile.active ? 0.4 : 0
            scale: tile.active ? 1 : 0.9
            visible: !tile.wide
            Behavior on opacity { NumberAnimation { duration: app ? app.dur(240) : 0 } }
            Behavior on scale { NumberAnimation { duration: app ? app.dur(300) : 0; easing.type: Easing.OutBack } }
            SequentialAnimation on opacity {
                running: tile.active && app && app.speed > 0 && tile.popupOpen
                loops: Animation.Infinite
                NumberAnimation { to: 0.15; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.45; duration: 1400; easing.type: Easing.InOutSine }
            }
        }
    }

    // ── ikon ──
    Item {
        id: iconBox
        visible: !tile.pill
        width: tile.wide ? 22 : 26; height: width
        x: tile.wide ? 12 : (tile.width - width) / 2
        y: tile.wide ? (tile.height - height) / 2 : 16
        Kirigami.Theme.colorSet: tile.active ? Kirigami.Theme.Selection : Kirigami.Theme.Window
        Kirigami.Theme.inherit: false
        SysIcon { anchors.fill: parent; names: tile.iconNames }
        // etkinleşince küçük "pop"
        Behavior on scale { NumberAnimation { duration: app ? app.dur(220) : 0; easing.type: Easing.OutBack } }
        scale: tile.active ? 1.0 : 0.94
    }

    // ── metinler ──
    ColumnLayout {
        id: texts
        visible: !tile.pill
        spacing: tile.wide ? 1 : 0
        x: tile.wide ? 42 : 0
        y: tile.wide ? Math.max(4, (tile.height - implicitHeight) / 2) : 62
        width: tile.wide ? Math.max(0, tile.width - 42 - (tile.hasPage ? 36 : 10)) : tile.width
        clip: true
        QQC2.Label {
            Layout.fillWidth: true
            Layout.alignment: tile.wide ? Qt.AlignVCenter : Qt.AlignTop
            horizontalAlignment: tile.wide ? Text.AlignLeft : Text.AlignHCenter
            text: tile.label
            elide: Text.ElideRight
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: tile.wide && tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
        QQC2.Label {
            Layout.fillWidth: true
            horizontalAlignment: tile.wide ? Text.AlignLeft : Text.AlignHCenter
            text: tile.badge !== "" ? (tile.badge + (tile.subLabel ? " · " + tile.subLabel : "")) : tile.subLabel
            visible: text.length > 0
            elide: Text.ElideRight
            font.pixelSize: 10
            opacity: 0.72
            color: tile.wide && tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }
    }


    // ───────── HAP biçimi: ikon üstte, durum yazısı altta; oklu karolarda bölünmüş ─────────
    Rectangle {
        id: pillBg
        visible: tile.pill
        anchors.fill: parent
        radius: height / 2
        color: tile.active ? Kirigami.Theme.highlightColor : tile.baseColor
        border.width: tile.isDropTarget ? 2 : (tile.editing ? 1.5 : (app && app.glass ? 1 : 0))
        border.color: tile.isDropTarget ? Kirigami.Theme.highlightColor
                    : tile.editing ? Qt.alpha(Kirigami.Theme.highlightColor, 0.55)
                    : (tile.active ? Qt.lighter(Kirigami.Theme.highlightColor, 1.25) : Qt.alpha(Kirigami.Theme.textColor, 0.1))
        opacity: tile.isDragSource && !tile.draggingNow ? 0.7 : 1.0
        scale: tile.isDropTarget ? 1.03 : (mouse.pressed && !tile.editing ? 0.95 : (mouse.containsMouse && !tile.editing ? 1.025 : 1))
        Behavior on color { ColorAnimation { duration: app ? app.dur(200) : 0 } }
        Behavior on scale { NumberAnimation { duration: app ? app.dur(120) : 0; easing.type: Easing.OutBack } }
        Rectangle {
            visible: tile.hasPage
            width: 1
            height: parent.height * 0.5
            x: parent.width - 38
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.alpha(tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor, 0.3)
        }
    }
    Item {
        visible: tile.pill
        x: 0
        width: tile.width - (tile.hasPage ? 38 : 0)
        height: tile.height
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 1
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4
                Item {
                    Layout.preferredWidth: 19; Layout.preferredHeight: 19
                    Kirigami.Theme.colorSet: tile.active ? Kirigami.Theme.Selection : Kirigami.Theme.Window
                    Kirigami.Theme.inherit: false
                    SysIcon { anchors.fill: parent; names: tile.iconNames }
                }
                QQC2.Label {
                    visible: tile.badge !== ""
                    text: tile.badge
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                }
            }
            QQC2.Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: tile.width - (tile.hasPage ? 46 : 14)
                text: tile.subLabel !== "" ? tile.subLabel : tile.label
                elide: Text.ElideRight
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }
        }
    }
    Item {
        visible: tile.pill && tile.hasPage
        x: tile.width - 38
        width: 38
        height: tile.height
        Item {
            anchors.centerIn: parent
            width: 14; height: 14
            scale: mouse.containsMouse && mouse.mouseX > tile.width - 38 ? 1.25 : 1
            Behavior on scale { NumberAnimation { duration: app ? app.dur(120) : 0; easing.type: Easing.OutBack } }
            Kirigami.Theme.colorSet: tile.active ? Kirigami.Theme.Selection : Kirigami.Theme.Window
            Kirigami.Theme.inherit: false
            SysIcon { anchors.fill: parent; names: ["go-next", "arrow-right", "go-next-symbolic"] }
        }
    }
    QQC2.ToolTip.text: tile.label + (tile.subLabel !== "" ? " — " + tile.subLabel : "") + (tile.badge !== "" ? " (" + tile.badge + ")" : "")
    QQC2.ToolTip.visible: mouse.containsMouse && !tile.editing
    QQC2.ToolTip.delay: 500

    DropArea {
        id: dropArea
        anchors.fill: parent
        enabled: tile.editing
        keys: ["kglass-tile"]
        onDropped: drop => {
            if (drop.source && drop.source !== tile && tile.app) {
                tile.app.moveTile(drop.source.order, tile.order)
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: tile.editing ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        drag.target: tile.editing ? dragGhost : undefined
        onPressed: {
            if (tile.editing && tile.app) {
                tile.app.dragFromIdx = tile.order
                dragGhost.x = 0
                dragGhost.y = 0
            }
        }
        onReleased: {
            if (tile.editing && tile.app) {
                dragGhost.Drag.drop()
                tile.app.dragFromIdx = -1
                dragGhost.x = 0
                dragGhost.y = 0
            }
        }
        onClicked: m => {
            if (tile.editing) return
            (m.button === Qt.RightButton || (tile.pill && tile.hasPage && m.x > tile.width - 38)) ? tile.altClicked() : tile.clicked()
        }
        onPressAndHold: {
            if (tile.app && !tile.editing) {
                tile.app.editMode = true
                tile.app.dragFromIdx = tile.order
            }
        }
    }

    Item {
        id: dragGhost
        x: 0; y: 0
        width: tile.width
        height: tile.height
        visible: false
        Drag.active: tile.editing && mouse.drag.active
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2
        Drag.keys: ["kglass-tile"]
        Drag.source: tile
    }

    // ── menü oku ──
    Item {
        id: chev
        visible: tile.hasPage && !tile.pill
        width: 24; height: 24
        x: tile.wide ? tile.width - width - 8 : bg.x + bg.width - width * 0.72
        y: tile.wide ? (tile.height - height) / 2 : bg.y + bg.height - height * 0.72
        z: 5
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: tile.wide ? Qt.alpha(tile.active ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor, chevMa.containsMouse ? 0.25 : 0.12)
                             : (chevMa.containsMouse ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor)
            border.width: tile.wide ? 0 : 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
            Behavior on color { ColorAnimation { duration: app ? app.dur(120) : 0 } }
        }
        Item {
            anchors.centerIn: parent
            width: 14; height: 14
            Kirigami.Theme.colorSet: (tile.wide && tile.active) || chevMa.containsMouse ? Kirigami.Theme.Selection : Kirigami.Theme.Window
            Kirigami.Theme.inherit: false
            SysIcon { anchors.fill: parent; names: ["go-next", "arrow-right", "go-next-symbolic"] }
        }
        MouseArea { id: chevMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.altClicked() }
    }
}
