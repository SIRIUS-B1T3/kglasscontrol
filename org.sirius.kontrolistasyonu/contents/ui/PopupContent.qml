import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "parsers.js" as P

Item {
    id: panel
    property var app
    function reapplyBlur() { if (cardFrame.nativeBlurItem) cardFrame.nativeBlurItem.reapply() }
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false
    readonly property int pad: app.cfg.backgroundStyle === 0 ? 10 : 16
    readonly property int shadowPad: (app.useStd || app.cfg.backgroundStyle === 0) ? 0 : 12
    readonly property real outerRadius: app.cardRadius + 8
    Layout.minimumWidth: app.cfg.popupWidth + shadowPad * 2
    Layout.maximumWidth: app.cfg.popupWidth + shadowPad * 2
    Layout.minimumHeight: mainCol.implicitHeight + pad * 2 + shadowPad * 2
    Layout.maximumHeight: mainCol.implicitHeight + pad * 2 + shadowPad * 2
    implicitWidth: app.cfg.popupWidth + shadowPad * 2
    implicitHeight: mainCol.implicitHeight + pad * 2 + shadowPad * 2

    // Çerçevesiz modlarda beyaz/açık pencereler üzerinde kaybolmayı önleyen yumuşak dış gölge
    // (iç kısım tamamen saydam kaldığı için buzlu camın rengini karartmaz)
    Repeater {
        model: panel.shadowPad > 0 ? 5 : 0
        delegate: Rectangle {
            required property int index
            readonly property real spread: (index + 1) * 2
            x: cardFrame.x - spread
            y: cardFrame.y - spread + Math.min(3, index * 0.7)
            width: cardFrame.width + spread * 2
            height: cardFrame.height + spread * 2
            radius: panel.outerRadius + spread
            color: "transparent"
            border.width: 2.5
            border.color: Qt.rgba(0, 0, 0, (app.darkTheme ? 0.22 : 0.095) * (1 - index / 5.2))
        }
    }

    Item {
        id: cardFrame
        anchors.fill: parent
        anchors.margins: panel.shadowPad

        // Yüksek performanslı, QQuickItem::updatePolish() senkronlu yuvarlak KWin blur katmanı
        // (Kapanış animasyonunda maskeyi asla sıfırlamaz; 1px inset anti-aliasing uygular)
        property var nativeBlurItem: null
        Component.onCompleted: {
            try {
                nativeBlurItem = Qt.createQmlObject(
                    'import QtQuick\nimport "blur" as KGlassBlur\n' +
                    'KGlassBlur.BlurHelper {\n' +
                    '  anchors.fill: parent\n' +
                    '  blurEnabled: !app.useStd && app.cfg.backgroundStyle !== 0\n' +
                    '  radius: Math.round(panel.outerRadius)\n' +
                    '  contrast: app.cfg.blurContrast || 1.05\n' +
                    '  intensity: app.cfg.blurIntensity || 1.0\n' +
                    '  saturation: app.cfg.blurSaturation || 1.15\n' +
                    '}',
                    cardFrame, "kglassBlurItem")
            } catch (e) { console.warn("kglassblur load error:", e); nativeBlurItem = null }
        }
        Connections {
            target: panel.app
            function onDarkThemeChanged() {
                if (cardFrame.nativeBlurItem) cardFrame.nativeBlurItem.reapply()
            }
            function on_ThemeBgChanged() {
                if (cardFrame.nativeBlurItem) cardFrame.nativeBlurItem.reapply()
            }
        }

        // Özelleştirilebilir Kart (1): yuvarlak köşeli + canlı KWin blur + 1px anti-aliased cam kenarlık
        Rectangle {
            anchors.fill: parent
            visible: app.cfg.backgroundStyle !== 0
            antialiasing: true
            radius: panel.outerRadius
            readonly property color baseSurface: app.darkTheme
                ? Kirigami.Theme.backgroundColor
                : Qt.tint(Kirigami.Theme.backgroundColor, Qt.rgba(0.87, 0.91, 0.96, 0.42))
            color: Qt.alpha(baseSurface, app.cfg.panelOpacity / 100)
            border.width: 1
            border.color: app.darkTheme ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.16)

            // İnce iç cam parıltısı (tutarlı yükseltilmiş kart görünümü)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                antialiasing: true
                radius: Math.max(0, parent.radius - 1)
                color: "transparent"
                border.width: 1
                border.color: app.darkTheme ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.72)
            }
        }
        // İsteğe bağlı tüm panel albüm bulanıklığı + Medya tam ekran sayfasında kenarsız (beyaz çerçevesiz) albüm arka planı
        AlbumBlurBg {
            id: panelAlbumBg
            anchors.fill: parent
            anchors.margins: app.cfg.backgroundStyle === 0 ? -12 : 0
            source: app.be.mediaArt
            radius: app.cfg.backgroundStyle === 0 ? 10 : panel.outerRadius
            active: app.popupOpen && (app.cfg.panelMediaBlur || (app.page === "media" && app.cfg.mediaBlurBg))
            tintAlpha: app.page === "media" ? 0.24 : (app.darkTheme ? 0.30 : 0.22)
            blurAmount: 1.0
        }

        Item {
            id: viewport
            anchors.fill: parent
            anchors.margins: panel.pad
            clip: true
            Kirigami.Theme.colorSet: panelAlbumBg.ready
                ? (panelAlbumBg.isLightCover ? Kirigami.Theme.Window : Kirigami.Theme.Complementary)
                : Kirigami.Theme.Window
            Kirigami.Theme.inherit: !panelAlbumBg.ready
            Kirigami.Theme.textColor: panelAlbumBg.ready ? panelAlbumBg.contrastFg : panel.Kirigami.Theme.textColor

        // ── ana görünüm ──
        Item {
            id: mainView
            width: viewport.width
            height: viewport.height
            x: app.page === "" ? 0 : -viewport.width * 0.3
            opacity: app.page === "" ? 1 : 0
            visible: opacity > 0.01
            Behavior on x { NumberAnimation { duration: app.dur(300); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: app.dur(240) } }

            ColumnLayout {
                id: mainCol
                width: parent.width
                spacing: 10

                // ── Güncelleme bildirimi (yeni sürüm bulunduğunda sorar) ──
                Rectangle {
                    id: updateBanner
                    Layout.fillWidth: true
                    visible: app.updater && app.updater.updateAvailable && app.updater.latestRelease !== null
                             && app.cfg.dismissedVersion !== app.updater.latestRelease.tag
                    implicitHeight: updRow.implicitHeight + 14
                    radius: app.cardRadius
                    color: Qt.alpha(Kirigami.Theme.highlightColor, 0.16)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.35)

                    RowLayout {
                        id: updRow
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 8 }
                        spacing: 8

                        Item {
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            SysIcon { anchors.fill: parent; names: ["system-software-update", "download"] }
                        }

                        QQC2.Label {
                            Layout.fillWidth: true
                            text: app.updater.installing
                                  ? "Güncelleniyor…"
                                  : ("Yeni sürüm: " + (app.updater.latestRelease ? app.updater.latestRelease.tag : ""))
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: Kirigami.Theme.textColor
                            elide: Text.ElideRight
                        }

                        ActionButton {
                            text: "Güncelle"
                            highlighted: true
                            implicitHeight: 28
                            leftPadding: 10; rightPadding: 10
                            enabled: !app.updater.installing
                            onClicked: app.updater.installRelease(app.updater.latestRelease)
                        }

                        IconButton {
                            app: panel.app
                            flat: true
                            implicitWidth: 26; implicitHeight: 26
                            iconSize: 14
                            iconNames: ["window-close", "dialog-close"]
                            onClicked: {
                                if (app.updater.latestRelease)
                                    app.cfg.dismissedVersion = app.updater.latestRelease.tag
                            }
                        }
                    }
                }

                // ── klasik düzenlerde üst başlık ──
                HeaderBar { Layout.fillWidth: true; app: panel.app; visible: app.cfg.layout !== 0 }
                PowerStrip { id: psTop; app: panel.app; visible: app.cfg.layout !== 0 && (app.powerOpen || psTop.Layout.preferredHeight > 0.5) }

                // ── Modern düzen: üstte medya bandı ──
                MediaBanner {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 92
                    visible: app.cfg.layout === 0 && app.cfg.showMedia
                    app: panel.app
                }

                // ── Düzenleme modu çubuğu (karoya basılı tutunca açılır) ──
                Rectangle {
                    Layout.fillWidth: true
                    visible: app.editMode
                    implicitHeight: editRow.implicitHeight + 12
                    radius: height / 2
                    color: Qt.alpha(Kirigami.Theme.highlightColor, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.35)
                    RowLayout {
                        id: editRow
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 6 }
                        spacing: 6
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: "Karoları sürükleyip bırakın"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Kirigami.Theme.textColor
                            elide: Text.ElideRight
                        }
                        ActionButton {
                            text: "Sıfırla"
                            flat: true
                            implicitHeight: 26
                            leftPadding: 8; rightPadding: 8
                            onClicked: app.resetTileOrder()
                        }
                        ActionButton {
                            text: "Bitti"
                            highlighted: true
                            implicitHeight: 26
                            leftPadding: 12; rightPadding: 12
                            onClicked: { app.editMode = false; app.dragFromIdx = -1 }
                        }
                    }
                }

                // ── Karolar (canlı kaydırmalı animasyonlu ızgara) ──
                Item {
                    id: tilesArea
                    Layout.fillWidth: true
                    readonly property int cols: Math.max(1, app.cfg.tileShape === 3 ? 2 : app.cfg.columns)
                    readonly property int colGap: (app.cfg.tileShape === 3 || app.cfg.tileShape === 4) ? 8 : 0
                    readonly property int rowGap: (app.cfg.tileShape === 3 || app.cfg.tileShape === 4) ? 8 : 6
                    readonly property int cellH: app.cfg.tileShape === 4 ? 56 : (app.cfg.tileShape === 3 ? 58 : 96)
                    readonly property real cellW: cols > 0 ? Math.max(10, (width - colGap * (cols - 1)) / cols) : width
                    property var liveOrder: []
                    property string draggingId: ""
                    property string pendingOrder: ""
                    readonly property int itemCount: liveOrder.length > 0 ? liveOrder.length : app.visibleTiles.length
                    readonly property int rows: Math.max(1, Math.ceil(itemCount / cols))
                    readonly property int maxCollapsedRows: Math.max(1, app.cfg.collapsedTileRows || 2)
                    readonly property bool canCollapse: !!app.cfg.collapseTiles && rows > maxCollapsedRows
                    property bool tilesExpanded: false
                    readonly property bool isCollapsed: canCollapse && !tilesExpanded && !app.editMode
                    readonly property int shownRows: isCollapsed ? maxCollapsedRows : rows
                    readonly property int hiddenCount: isCollapsed ? Math.max(0, itemCount - maxCollapsedRows * cols) : 0
                    readonly property real fullHeight: itemCount > 0 ? (rows * cellH + Math.max(0, rows - 1) * rowGap) : 0
                    readonly property real targetHeight: itemCount > 0 ? (shownRows * cellH + Math.max(0, shownRows - 1) * rowGap) : 0
                    implicitHeight: targetHeight
                    Layout.preferredHeight: implicitHeight
                    clip: draggingId === "" && (isCollapsed || implicitHeight < fullHeight - 1)
                    Behavior on implicitHeight { NumberAnimation { duration: app.dur(260); easing.type: Easing.OutCubic } }

                    function slotX(idx) { return (idx % cols) * (cellW + colGap) }
                    function slotY(idx) { return Math.floor(idx / cols) * (cellH + rowGap) }
                    function indexOfId(id) {
                        var i = liveOrder.indexOf(id)
                        return i >= 0 ? i : Math.max(0, app.visibleTiles.indexOf(id))
                    }
                    function syncFromApp() {
                        if (draggingId === "" && pendingOrder === "")
                            liveOrder = app.visibleTiles.slice()
                    }
                    function flushPending() {
                        commitTimer.stop()
                        if (pendingOrder !== "") {
                            var ord = pendingOrder
                            pendingOrder = ""
                            app.cfg.tileOrder = ord
                        }
                    }
                    function startDrag(id) {
                        flushPending()
                        if (liveOrder.length !== app.visibleTiles.length)
                            liveOrder = app.visibleTiles.slice()
                        draggingId = id
                    }
                    function hoverMove(id, cx, cy) {
                        if (draggingId !== id || liveOrder.length <= 1) return
                        var cur = liveOrder.indexOf(id)
                        if (cur < 0) return
                        var stepX = cellW + colGap
                        var stepY = cellH + rowGap
                        var col = Math.max(0, Math.min(cols - 1, Math.floor((cx + colGap * 0.5) / stepX)))
                        var row = Math.max(0, Math.min(rows - 1, Math.floor((cy + rowGap * 0.5) / stepY)))
                        var target = Math.max(0, Math.min(liveOrder.length - 1, row * cols + col))
                        if (target !== cur) {
                            var next = liveOrder.slice()
                            next.splice(cur, 1)
                            next.splice(target, 0, id)
                            liveOrder = next
                        }
                    }
                    function commitDrag() {
                        if (draggingId === "") return
                        var finalOrder = liveOrder.slice()
                        draggingId = ""
                        var curVis = app.visibleTiles
                        var changed = finalOrder.length === curVis.length && finalOrder.some(function(v, i) { return v !== curVis[i] })
                        if (changed) {
                            var full = (app.cfg.tileOrder || "").split(",").filter(function(x) { return x.length > 0 })
                            var visSet = {}
                            for (var i = 0; i < finalOrder.length; i++) visSet[finalOrder[i]] = true
                            var hidden = full.filter(function(x) { return !visSet[x] })
                            pendingOrder = finalOrder.concat(hidden).join(",")
                            commitTimer.restart()
                        }
                    }

                    Timer {
                        id: commitTimer
                        interval: Math.max(40, app.dur(200))
                        onTriggered: tilesArea.flushPending()
                    }
                    Connections {
                        target: panel.app
                        function onVisibleTilesChanged() { tilesArea.syncFromApp() }
                        function onPopupOpenChanged() { if (!panel.app.popupOpen) tilesArea.tilesExpanded = false }
                        function onEditModeChanged() {
                            if (!panel.app.editMode) {
                                if (tilesArea.draggingId !== "") tilesArea.commitDrag()
                                tilesArea.flushPending()
                            }
                        }
                    }
                    Component.onCompleted: syncFromApp()

                    // Sürüklenen karonun tam olarak nereye bırakılacağını gösteren parlak yuva
                    Rectangle {
                        id: dropSlot
                        visible: tilesArea.draggingId !== ""
                        readonly property int targetIdx: tilesArea.draggingId !== "" ? tilesArea.indexOfId(tilesArea.draggingId) : 0
                        x: tilesArea.slotX(targetIdx)
                        y: tilesArea.slotY(targetIdx)
                        width: tilesArea.cellW
                        height: tilesArea.cellH
                        z: 0
                        radius: app.cfg.tileShape === 4 ? height / 2
                              : (app.cfg.tileShape === 3 ? Math.min(height / 2, Math.max(12, app.cardRadius * 0.75))
                                                         : Math.min(22, app.cardRadius))
                        color: Qt.alpha(Kirigami.Theme.highlightColor, 0.16)
                        border.width: 2
                        border.color: Qt.alpha(Kirigami.Theme.highlightColor, 0.8)
                        Behavior on x { NumberAnimation { duration: app.dur(180); easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: app.dur(180); easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 16, 26)
                            height: 4
                            radius: 2
                            color: Qt.alpha(Kirigami.Theme.highlightColor, 0.65)
                        }
                    }

                    Repeater {
                        model: app.visibleTiles
                        delegate: Tile {
                            id: t
                            required property string modelData
                            required property int index
                            readonly property var info: app.tileInfo(modelData)
                            tileId: modelData
                            tileGrid: tilesArea
                            slotIdx: tilesArea.indexOfId(modelData)
                            width: tilesArea.cellW
                            height: tilesArea.cellH
                            app: panel.app
                            order: index
                            popupOpen: app.popupOpen
                            shape: app.cfg.tileShape
                            cardRadius: app.cardRadius
                            iconNames: info.icons
                            label: info.label
                            subLabel: info.sub
                            badge: info.badge || ""
                            active: info.active
                            hasPage: app.cfg.tileShape === 4 ? (info.chevron === true) : (info.page !== "" || info.kcm !== "")
                            onClicked: app.tileClick(modelData)
                            onAltClicked: app.tileAlt(modelData)
                        }
                    }
                }

                // ── One UI 8 tarzı karo genişlet / daralt tutamacı ──
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    visible: tilesArea.canCollapse && !app.editMode

                    Rectangle {
                        anchors.centerIn: parent
                        height: 22
                        width: expandRow.implicitWidth + 20
                        radius: height / 2
                        color: Qt.alpha(Kirigami.Theme.textColor, expandMa.pressed ? 0.18 : (expandMa.containsMouse ? 0.13 : 0.07))
                        border.width: app.glass ? 1 : 0
                        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.10)
                        scale: expandMa.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: app.dur(120) } }
                        Behavior on scale { NumberAnimation { duration: app.dur(100) } }

                        RowLayout {
                            id: expandRow
                            anchors.centerIn: parent
                            spacing: 5
                            Item {
                                Layout.preferredWidth: 12; Layout.preferredHeight: 12
                                rotation: tilesArea.tilesExpanded ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: app.dur(240); easing.type: Easing.OutCubic } }
                                SysIcon { anchors.fill: parent; names: ["arrow-down", "go-down", "go-down-symbolic"] }
                            }
                            QQC2.Label {
                                text: tilesArea.tilesExpanded ? "Daha az" : ("+" + tilesArea.hiddenCount + " daha fazla")
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                opacity: 0.78
                                color: Kirigami.Theme.textColor
                            }
                        }

                        MouseArea {
                            id: expandMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tilesArea.tilesExpanded = !tilesArea.tilesExpanded
                        }
                    }
                }

                // ── Modern düzen: kaydırıcı kartı ──
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: sliderCol.implicitHeight + 20
                    visible: app.cfg.layout === 0 && app.cfg.showSliders && (app.be.hasBri || app.be.hasAudio)
                    radius: app.cardRadius
                    color: app.cardColor
                    border.width: app.glass ? 1 : 0
                    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
                    ColumnLayout {
                        id: sliderCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 2
                        HSlider {
                            Layout.fillWidth: true
                            visible: app.be.hasBri
                            app: panel.app; slim: true; plainIcon: true; showText: false
                            iconNames: ["brightness-high", "brightness-high-symbolic", "video-display-brightness", "display-brightness"]
                            enabledSlider: app.be.hasBri
                            value: app.be.brightness
                            onPressedChanged: app.be.draggingBri = pressed
                            onMoved: v => app.briTimerSet(v)
                            onChevronClicked: app.openPage("display")
                            onIconClicked: app.openPage("display")
                        }
                        HSlider {
                            Layout.fillWidth: true
                            visible: app.be.hasAudio
                            app: panel.app; slim: true; plainIcon: true; showText: false
                            textScale: app.maxVol
                            iconNames: P.volIcons(app.be.volume, app.be.muted)
                            value: app.be.muted ? 0 : Math.min(1, app.be.volume / app.maxVol)
                            peakLevel: app.be.muted ? 0 : app.be.audioPeak
                            onPressedChanged: { app.be.draggingVol = pressed; if (!pressed) app.volFeedback() }
                            onMoved: v => app.volTimerSet(v * app.maxVol)
                            onChevronClicked: app.openPage("audio")
                            onIconClicked: app.be.toggleMute()
                        }
                    }
                }

                StatsPill { Layout.fillWidth: true; app: panel.app; visible: app.cfg.layout === 0 && app.cfg.showStats }

                // ── Düzen 1: medya kartı + dikey hap kaydırıcılar ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 172
                    spacing: 12
                    visible: app.cfg.layout === 1 && (app.cfg.showMedia || app.cfg.showSliders)
                    MediaCard { Layout.fillWidth: true; Layout.fillHeight: true; app: panel.app; visible: app.cfg.showMedia }
                    VSlider {
                        Layout.preferredWidth: 50; Layout.fillHeight: true
                        visible: app.cfg.showSliders && app.be.hasBri
                        app: panel.app
                        iconNames: ["brightness-high", "brightness-high-symbolic", "video-display-brightness", "display-brightness"]
                        enabledSlider: app.be.hasBri
                        value: app.be.brightness
                        onPressedChanged: app.be.draggingBri = pressed
                        onMoved: v => app.briTimerSet(v)
                        onChevronClicked: app.openPage("display")
                        onIconClicked: app.openPage("display")
                    }
                    VSlider {
                        Layout.preferredWidth: 50; Layout.fillHeight: true
                        visible: app.cfg.showSliders && app.be.hasAudio
                        app: panel.app
                        iconNames: P.volIcons(app.be.volume, app.be.muted)
                        value: app.be.muted ? 0 : Math.min(1, app.be.volume / app.maxVol)
                        onPressedChanged: { app.be.draggingVol = pressed; if (!pressed) app.volFeedback() }
                        onMoved: v => app.volTimerSet(v * app.maxVol)
                        onChevronClicked: app.openPage("audio")
                        onIconClicked: app.be.toggleMute()
                    }
                }

                // ── Düzen 2/3: yatay kaydırıcılar + medya ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    visible: app.cfg.layout >= 2
                    HSlider {
                        Layout.fillWidth: true
                        visible: app.cfg.showSliders && app.be.hasBri
                        app: panel.app
                        iconNames: ["brightness-high", "brightness-high-symbolic", "video-display-brightness", "display-brightness"]
                        enabledSlider: app.be.hasBri
                        value: app.be.brightness
                        onPressedChanged: app.be.draggingBri = pressed
                        onMoved: v => app.briTimerSet(v)
                        onChevronClicked: app.openPage("display")
                        onIconClicked: app.openPage("display")
                    }
                    HSlider {
                        Layout.fillWidth: true
                        visible: app.cfg.showSliders && app.be.hasAudio
                        app: panel.app
                        textScale: app.maxVol
                        iconNames: P.volIcons(app.be.volume, app.be.muted)
                        value: app.be.muted ? 0 : Math.min(1, app.be.volume / app.maxVol)
                        peakLevel: app.be.muted ? 0 : app.be.audioPeak
                        onPressedChanged: { app.be.draggingVol = pressed; if (!pressed) app.volFeedback() }
                        onMoved: v => app.volTimerSet(v * app.maxVol)
                        onChevronClicked: app.openPage("audio")
                        onIconClicked: app.be.toggleMute()
                    }
                    MediaCard {
                        Layout.fillWidth: true
                        Layout.preferredHeight: app.cfg.layout === 3 ? 72 : 150
                        visible: app.cfg.showMedia
                        app: panel.app
                        compact: app.cfg.layout === 3
                    }
                }

                // ── Modern düzen: altta kullanıcı çubuğu ──
                PowerStrip { id: psBottom; app: panel.app; visible: app.cfg.layout === 0 && (app.powerOpen || psBottom.Layout.preferredHeight > 0.5) }
                HeaderBar { Layout.fillWidth: true; app: panel.app; footer: true; visible: app.cfg.layout === 0 }

                QQC2.Label {
                    Layout.alignment: Qt.AlignHCenter
                    visible: app.cfg.showHint
                    text: "Ok işaretine veya sağ tık → menü  ·  alttaki fırça → özelleştir"
                    font.pixelSize: 10; opacity: 0.4
                    color: Kirigami.Theme.textColor
                }
            }
        }

        // ── alt sayfa ──
        Loader {
            id: pageLoader
            width: viewport.width
            height: viewport.height
            x: app.page === "" ? viewport.width : 0
            opacity: app.page === "" ? 0 : 1
            visible: opacity > 0.01
            Behavior on x { NumberAnimation { duration: app.dur(300); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: app.dur(240) } }
            Connections {
                target: panel.app
                function onShownPageChanged() {
                    var files = { wifi: "WifiPage.qml", bt: "BtPage.qml", audio: "AudioPage.qml", display: "DisplayPage.qml", power: "PowerPage.qml", media: "MediaPage.qml", kdeconnect: "KdeConnectPage.qml" }
                    if (files[panel.app.shownPage]) pageLoader.setSource(files[panel.app.shownPage], { "app": panel.app })
                }
            }
        }
        }
    }
}
