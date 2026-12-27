import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "parsers.js" as P

Item {
    id: panel
    property var app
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

        // Çerçevesiz modlar: yüksek kontrastlı buzlu saydam kart (1) veya duvar kâğıdı camı (2)
        Rectangle {
            anchors.fill: parent
            visible: app.cfg.backgroundStyle === 1
            radius: panel.outerRadius
            readonly property color baseSurface: app.darkTheme
                ? Kirigami.Theme.backgroundColor
                : Qt.tint(Kirigami.Theme.backgroundColor, Qt.rgba(0.87, 0.91, 0.96, 0.42))
            color: Qt.alpha(baseSurface, app.cfg.panelOpacity / 100)
            border.width: 1
            border.color: app.darkTheme ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.16)

            // İnce iç cam parıltısı (tutarlı yükseltilmiş kart görünümü)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, parent.radius - 1)
                color: "transparent"
                border.width: 1
                border.color: app.darkTheme ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.72)
            }
        }
        GlassBackground {
            anchors.fill: parent
            visible: app.cfg.backgroundStyle === 2
            active: app.popupOpen && app.cfg.backgroundStyle === 2
            wallpaper: app.be.wallpaper
            radius: panel.outerRadius
            tint: app.cfg.glassTint / 100
            blurAmount: app.cfg.glassBlur / 100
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

                // ── Karolar ──
                GridLayout {
                    Layout.fillWidth: true
                    columns: app.cfg.tileShape === 3 ? 2 : app.cfg.columns
                    columnSpacing: (app.cfg.tileShape === 3 || app.cfg.tileShape === 4) ? 8 : 0
                    rowSpacing: (app.cfg.tileShape === 3 || app.cfg.tileShape === 4) ? 8 : 6
                    Repeater {
                        model: app.visibleTiles
                        delegate: Tile {
                            id: t
                            required property string modelData
                            required property int index
                            readonly property var info: app.tileInfo(modelData)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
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
