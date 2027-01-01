import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "parsers.js" as P

PlasmoidItem {
    id: root

    // ───────── Yapılandırma → görünüm özellikleri ─────────
    readonly property var cfg: Plasmoid.configuration
    readonly property real speed: cfg.animations ? cfg.animSpeed / 100 : 0
    readonly property real maxVol: cfg.raiseMaxVolume ? 1.5 : 1.0
    readonly property int cardRadius: cfg.cardRadius
    readonly property bool glass: cfg.glass
    readonly property color cardColor: Qt.alpha(Kirigami.Theme.textColor, cfg.cardOpacity / 100)
    readonly property color _themeBg: Kirigami.Theme.backgroundColor
    readonly property bool darkTheme: (0.299 * _themeBg.r
                                     + 0.587 * _themeBg.g
                                     + 0.114 * _themeBg.b) < 0.5
    on_ThemeBgChanged: reapplyThemeAndBlur()
    onDarkThemeChanged: reapplyThemeAndBlur()
    readonly property var be: beObj
    readonly property var updater: updaterObj
    readonly property var customList: { try { var a = JSON.parse(cfg.customTiles); return Array.isArray(a) ? a : [] } catch (e) { return [] } }
    property string page: ""
    property string shownPage: ""
    property bool popupOpen: false
    property real closedAt: 0
    property real _lastToggleAt: 0
    readonly property int panelLocation: Plasmoid.location
    property Item compactItem: null
    property Item popupAnchorItem: null
    property bool powerOpen: false
    property int confirmIdx: -1
    property bool editMode: false
    property int dragFromIdx: -1
    property var blurHelper: null
    function dur(ms) { return Math.round(ms * speed) }

    Plasmoid.icon: "preferences-system"
    activationTogglesExpanded: false
    preferredRepresentation: compactRepresentation
    // stil 0 = Plasma tema çerçevesi, 1 = çerçevesiz özelleştirilebilir kart (NoBackground: kapanışta blur ezilmez)
    Plasmoid.backgroundHints: cfg.backgroundStyle === 0 ? PlasmaCore.Types.DefaultBackground : PlasmaCore.Types.NoBackground
    toolTipMainText: "Kontrol İstasyonu"
    toolTipSubText: (be.wifiOn ? (be.wifiSsid || (be.ethOn ? "Ethernet" : "Wi-Fi")) : "Wi-Fi kapalı")
                    + (be.batPct >= 0 ? "  ·  Pil %" + be.batPct : "")

    Backend {
        id: beObj
        popupOpen: root.popupOpen
        page: root.page
        pollMs: root.cfg.pollMs
        darkScheme: root.cfg.darkScheme
        lightScheme: root.cfg.lightScheme
        darkTheme: root.darkTheme
        customTiles: root.customList
    }

    ConfigStore {
        id: cfgStore
        cfg: root.cfg
    }

    Updater {
        id: updaterObj
        repo: root.cfg.updateRepo || "SIRIUS-B1T3/kglasscontrol"
        currentVersion: (Plasmoid && Plasmoid.metaData && Plasmoid.metaData.version) ? Plasmoid.metaData.version : "3.42"
        createBackup: !!root.cfg.createBackup
        configStore: cfgStore
    }
    Timer {
        id: startupUpdateTimer
        interval: 5000
        running: root.cfg.autoCheckUpdates && cfgStore.loaded
        repeat: false
        onTriggered: updaterObj.checkUpdates(root.cfg.autoInstallUpdates)
    }
    Timer {
        id: periodicUpdateTimer
        interval: 2 * 60 * 60 * 1000
        running: root.cfg.autoCheckUpdates && cfgStore.loaded
        repeat: true
        onTriggered: updaterObj.checkUpdates(root.cfg.autoInstallUpdates)
    }
    Connections {
        target: root.cfg
        function onAutoInstallUpdatesChanged() {
            if (root.cfg.autoInstallUpdates && cfgStore.loaded)
                updaterObj.checkUpdates(true)
        }
        function onAutoCheckUpdatesChanged() {
            if (root.cfg.autoCheckUpdates && cfgStore.loaded)
                updaterObj.checkUpdates(root.cfg.autoInstallUpdates)
        }
    }

    onPageChanged: if (page !== "") shownPage = page
    onPopupOpenChanged: {
        try { Plasmoid.status = popupOpen ? PlasmaCore.Types.RequiresAttentionStatus : PlasmaCore.Types.ActiveStatus } catch (e) {}
        if (!popupOpen) { page = ""; powerOpen = false; confirmIdx = -1; editMode = false; dragFromIdx = -1; cfgStore.saveNow() }
        else if (cfg.autoCheckUpdates && cfgStore.loaded && (updaterObj.lastCheckAt === 0 || Date.now() - updaterObj.lastCheckAt > 30 * 60 * 1000)) {
            updaterObj.checkUpdates(cfg.autoInstallUpdates)
        }
        if (popupOpen && !useStd && !ownDialog) ensureDialog()      // kendi pencere: ilk açılışta tembel oluştur
        if (useStd) { if (expanded !== popupOpen) expanded = popupOpen }
        else if (ownDialog) {
            if (popupOpen) {
                updateAnchor()
                applyDialogProps()
                try { ownDialog.hideOnWindowDeactivate = false } catch (e) {}
                ownDialog.visible = true
                Qt.callLater(positionDialog)
                Qt.callLater(updateLiveBlur)
                blurSettleTimer.restart()
                try { ownDialog.requestActivate() } catch (e) {}
                armDeactivate.restart()
            } else {
                armDeactivate.stop()
                blurSettleTimer.stop()
                ownDialog.visible = false
                updateLiveBlur()
            }
        }
    }
    function togglePopup() {
        var now = Date.now()
        if (now - _lastToggleAt < 240) return
        if (!popupOpen && now - closedAt < 220) return
        _lastToggleAt = now
        if (!useStd && expanded) expanded = false
        popupOpen = !popupOpen
    }
    Connections {
        target: Plasmoid
        function onActivated() { root.togglePopup() }
    }
    onExpandedChanged: {
        if (useStd) {
            popupOpen = expanded
        } else if (expanded) {
            expanded = false
            Qt.callLater(function () { if (!root.useStd && root.expanded) root.expanded = false })
        }
    }
    function openPage(p) { page = p }
    function restartConfirmTimer() { confirmReset.restart() }
    function openConfigure() {
        try { var a = Plasmoid.internalAction("configure"); if (a) { popupOpen = false; a.trigger() } } catch (e) {}
    }
    function closeAndOpenKcm(k) { popupOpen = false; be.openKcm(k) }

    // kaydırıcı komutlarını seyrelt
    property real pendingBri: 0
    property real pendingVol: 0
    function briTimerSet(v) { be.brightness = v; pendingBri = v; if (!briTimer.running) briTimer.start() }
    function volTimerSet(v) { be.volume = v; be.muted = false; pendingVol = v; if (!volTimer.running) volTimer.start() }
    function volFeedback() { if (cfg.volumeFeedback) be.playVolumeFeedback() }
    Timer { id: briTimer; interval: 70; onTriggered: root.be.setBrightness(root.pendingBri) }
    Timer { id: volTimer; interval: 70; onTriggered: root.be.setVolume(root.pendingVol) }
    Timer { id: confirmReset; interval: 3000; onTriggered: root.confirmIdx = -1 }

    // ───────── Karo tanımları ─────────
    readonly property var allTiles: ["wifi", "bt", "dnd", "night", "dark", "eco", "kdeconnect", "airplane", "caffeine", "profile", "shot"]
    readonly property var visibleTiles: {
        var hidden = cfg.hiddenTiles.split(","), extra = cfg.extraTiles.split(",")
        var list = allTiles.filter(function (id) {
            if (id === "airplane") return extra.indexOf("airplane") >= 0 && (be.hasWifi || be.hasBt)
            if (hidden.indexOf(id) >= 0) return false
            if (id === "wifi" && !be.hasWifi && !be.ethOn) return false
            if (id === "bt" && !be.hasBt) return false
            if (id === "dnd" && !be.hasDnd) return false
            if (id === "night" && !be.hasNight) return false
            if (id === "dark" && !be.hasThemeSwitch) return false
            if (id === "caffeine" && !be.hasCaffeine) return false
            if (id === "shot" && !be.hasShot) return false
            if ((id === "profile" || id === "eco") && be.profile === "") return false
            if (id === "kdeconnect" && !be.kdcPresent) return false
            return true
        })
        for (var i = 0; i < customList.length; i++) list.push("c" + i)
        var orderRaw = (cfg.tileOrder || "").trim()
        if (orderRaw !== "") {
            var ord = orderRaw.split(",").filter(function (x) { return x !== "" })
            var sorted = []
            for (var oi = 0; oi < ord.length; oi++) {
                if (list.indexOf(ord[oi]) >= 0 && sorted.indexOf(ord[oi]) < 0) sorted.push(ord[oi])
            }
            for (var li = 0; li < list.length; li++) {
                if (sorted.indexOf(list[li]) < 0) sorted.push(list[li])
            }
            return sorted
        }
        return list
    }
    function moveTile(fromIdx, toIdx) {
        var arr = visibleTiles.slice()
        if (fromIdx < 0 || toIdx < 0 || fromIdx >= arr.length || toIdx >= arr.length || fromIdx === toIdx) return
        var item = arr.splice(fromIdx, 1)[0]
        arr.splice(toIdx, 0, item)
        cfg.tileOrder = arr.join(",")
    }
    function resetTileOrder() {
        cfg.tileOrder = ""
    }

    function tileInfo(id) {
        if (/^c[0-9]+$/.test(id)) {
            var ci = parseInt(id.substring(1)), ct = customList[ci] || {}
            return { label: ct.name || "Özel", icons: [ct.icon, "system-run", "utilities-terminal"], page: "", kcm: "", chevron: false,
                     sub: "", active: !!be.customActive[ci] }
        }
        switch (id) {
        case "kdeconnect": {
            var ready = be.kdcDevices.filter(function (d) { return d.paired && d.reachable })
            var d0 = ready.length > 0 ? ready[0] : null
            var kBadge = (d0 && d0.charge >= 0) ? ("%" + d0.charge) : ""
            var kSub = d0 ? (d0.name + (ready.length > 1 ? " +" + (ready.length - 1) : ""))
                          : (be.kdcDevices.length > 0 ? "Bağlı değil" : "Cihaz yok")
            return { label: "KDE Connect", icons: ["kdeconnect", "smartphone", "phone"], page: "kdeconnect", kcm: "kcm_kdeconnect", chevron: false,
                     badge: kBadge, sub: kSub, active: ready.length > 0 }
        }
        case "airplane":
            return { label: "Uçak Modu", icons: ["flightmode-on", "network-flightmode-on", "airplane-mode", "flightmode-on-symbolic"], page: "", kcm: "", chevron: false,
                     sub: be.airplaneOn ? "Açık" : "Kapalı", active: be.airplaneOn }
        case "wifi": {
            var conn = be.wifiOn && be.wifiSsid !== ""
            return { label: "Wi-Fi", icons: P.wifiIcons(be.wifiOn, conn, be.wifiSignal, be.ethOn), page: "wifi", kcm: "", chevron: true,
                     sub: be.wifiOn ? (be.wifiSsid || (be.ethOn ? "Ethernet" : "Bağlı değil")) : (be.ethOn ? "Ethernet" : "Kapalı"),
                     active: be.wifiOn }
        }
        case "bt":
            return { label: "Bluetooth",
                     icons: be.btOn
                            ? ["network-bluetooth-activated", "network-bluetooth-activated-symbolic", "preferences-system-bluetooth", "bluetooth-active", "bluetooth"]
                            : ["network-bluetooth-inactive-symbolic", "network-bluetooth", "preferences-system-bluetooth-inactive-symbolic", "preferences-system-bluetooth", "bluetooth-disabled", "bluetooth"],
                     page: "bt", kcm: "", chevron: true, sub: be.btOn ? (be.btDevice || "Açık") : "Kapalı", active: be.btOn }
        case "dnd":
            return { label: "Rahatsız Etme", icons: be.dndOn ? ["notifications-disabled", "notification-disabled", "notification-disabled-symbolic"] : ["notifications", "notification-active", "preferences-desktop-notification"],
                     page: "", kcm: "kcm_notifications", sub: be.dndOn ? "Açık" : "Kapalı", active: be.dndOn }
        case "night":
            return { label: "Gece Işığı", icons: be.nightOn ? ["redshift-status-on", "redshift-status-on-symbolic", "weather-clear-night"] : ["redshift-status-off", "redshift-status-off-symbolic", "weather-clear-night"],
                     page: "display", kcm: "", sub: be.nightOn ? "Açık" : "Kapalı", active: be.nightOn }
        case "dark":
            return { label: "Koyu Tema", icons: ["weather-clear-night", "preferences-desktop-theme-global", "preferences-desktop-color"],
                     page: "display", kcm: "", sub: darkTheme ? "Açık" : "Kapalı", active: darkTheme }
        case "eco":
            return { label: "Güç Tasarrufu", icons: ["battery-profile-powersave", "battery-020-profile-powersave", "preferences-system-power-management", "battery-low"],
                     page: "power", kcm: "", sub: be.profile === "power-saver" ? "Açık" : "Kapalı", active: be.profile === "power-saver" }
        case "caffeine":
            return { label: "Kafein", icons: ["system-suspend-inhibited", "preferences-desktop-screensaver", "media-playback-start"],
                     page: "", kcm: "", sub: be.caffeineOn ? "Uyku engelli" : "Kapalı", active: be.caffeineOn }
        case "profile":
            return { label: "Güç Modu", icons: ["battery-profile-" + (be.profile === "power-saver" ? "powersave" : be.profile || "balanced"), "speedometer", "preferences-system-power-management"],
                     page: "power", kcm: "",
                     sub: be.profile === "power-saver" ? "Tasarruf" : be.profile === "performance" ? "Performans" : "Dengeli",
                     active: be.profile === "performance" || be.profile === "power-saver" }
        default:
            return { label: "Ekran Al", icons: ["spectacle", "camera-photo", "applets-screenshooter"], page: "", kcm: "", chevron: false, sub: "", active: false }
        }
    }
    function tileToggle(id) {
        if (/^c[0-9]+$/.test(id)) {
            var i = parseInt(id.substring(1)), wasActive = !!be.customActive[i]
            be.customPress(i)
            if (!wasActive) popupOpen = false
            return
        }
        switch (id) {
        case "kdeconnect": openPage("kdeconnect"); break
        case "airplane": be.toggleAirplane(); break
        case "wifi": be.toggleWifi(); break
        case "bt": be.toggleBt(); break
        case "dnd": be.toggleDnd(); break
        case "night": be.toggleNight(); break
        case "dark": be.toggleTheme(); break
        case "caffeine": be.toggleCaffeine(); break
        case "profile": be.cycleProfile(); break
        case "eco": be.setProfile(be.profile === "power-saver" ? "balanced" : "power-saver"); break
        case "shot": popupOpen = false; be.screenshot(); break
        }
    }
    function tileOpen(id) {
        var i = tileInfo(id)
        if (i.page) openPage(i.page)
        else if (i.kcm) closeAndOpenKcm(i.kcm)
    }
    function tileClick(id) {
        var i = tileInfo(id)
        if (cfg.clickMode === 1 && (i.page || i.kcm)) tileOpen(id); else tileToggle(id)
    }
    function tileAlt(id) {
        if (cfg.clickMode === 1) tileToggle(id); else tileOpen(id)
    }

    function greeting() {
        var h = be.now.getHours()
        return h < 6 ? "İyi geceler" : h < 12 ? "Günaydın" : h < 18 ? "İyi günler" : h < 23 ? "İyi akşamlar" : "İyi geceler"
    }
    function displayName() {
        var n = be.fullName || be.userName
        return n ? n.split(" ")[0] : ""
    }

    // ───────── Panel simgesi ─────────
    compactRepresentation: MouseArea {
        id: compact
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        readonly property bool singleIconMode: root.cfg.panelCustomIcon !== ""
        readonly property int squareSide: Math.max(Kirigami.Units.iconSizes.smallMedium, (height > 0 ? height : Kirigami.Units.iconSizes.medium))
        Layout.minimumWidth: singleIconMode ? squareSide : Math.max(squareSide, row.implicitWidth + 12)
        Layout.preferredWidth: singleIconMode ? squareSide : Math.max(squareSide, row.implicitWidth + 12)
        Layout.maximumWidth: singleIconMode ? squareSide : Layout.preferredWidth
        Layout.minimumHeight: Kirigami.Units.iconSizes.smallMedium
        Component.onCompleted: { root.compactItem = compact; root.popupAnchorItem = popupAnchor }
        onClicked: mouse => { if (mouse.button === Qt.MiddleButton) root.be.toggleMute(); else root.togglePopup() }
        onWheel: wheel => { root.volTimerSet(Math.max(0, Math.min(root.maxVol, root.be.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))); root.volFeedback() }

        // Wayland + X11 akıllı konum çıpası (PlasmaCore.Dialog.visualParent bunu okur)
        Item {
            id: popupAnchor
            x: 0; y: 0
            width: compact.width
            height: compact.height
        }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6
            scale: compact.pressed ? 0.90 : (compact.containsMouse ? 1.07 : 1.0)
            Behavior on scale { NumberAnimation { duration: root.dur(100) } }
            readonly property int isz: Math.max(12, Math.min(compact.height - 6, 18))
            SysIcon { visible: root.cfg.panelCustomIcon !== ""; rev: root.be.iconRev; Layout.preferredWidth: row.isz; Layout.preferredHeight: row.isz; names: [root.cfg.panelCustomIcon] }
            SysIcon { visible: root.cfg.panelCustomIcon === "" && root.cfg.panelWifi; rev: root.be.iconRev; Layout.preferredWidth: row.isz; Layout.preferredHeight: row.isz; names: P.wifiIcons(root.be.wifiOn, root.be.wifiSsid !== "", root.be.wifiSignal, root.be.ethOn) }
            SysIcon { visible: root.cfg.panelCustomIcon === "" && root.cfg.panelBt; rev: root.be.iconRev; Layout.preferredWidth: row.isz; Layout.preferredHeight: row.isz; names: root.be.btOn ? ["network-bluetooth-activated", "network-bluetooth-activated-symbolic", "preferences-system-bluetooth", "bluetooth-active", "bluetooth"] : ["network-bluetooth-inactive-symbolic", "network-bluetooth", "preferences-system-bluetooth", "bluetooth-disabled", "bluetooth"] }
            SysIcon { visible: root.cfg.panelCustomIcon === "" && root.cfg.panelVolume; rev: root.be.iconRev; Layout.preferredWidth: row.isz; Layout.preferredHeight: row.isz; names: P.volIcons(root.be.volume, root.be.muted) }
            SysIcon { visible: root.cfg.panelCustomIcon === "" && root.cfg.panelBattery && root.be.batPct >= 0; rev: root.be.iconRev; Layout.preferredWidth: row.isz; Layout.preferredHeight: row.isz; names: P.batIcons(root.be.batPct, root.be.charging) }
            QQC2.Label {
                visible: root.cfg.panelCustomIcon === "" && root.cfg.panelBattery && root.cfg.panelBatteryText && root.be.batPct >= 0
                text: root.be.batPct + "%"
                font.pixelSize: 11
                color: Kirigami.Theme.textColor
            }
        }
    }

    // ───────── Açılan panel ─────────

    // ───────── Popup: standart Plasma popup'ı (mod 0) veya kendi çerçevesiz penceremiz (mod 1) ─────────

    // ───────── Popup: kendi çerçevesiz penceremiz; oluşturulamazsa Plasma'nın standart popup'ı ─────────
    property var ownDialog: null
    property var ownContent: null      // güçlü referans: çöp toplayıcı içeriği silmesin
    property bool dialogFailed: false
    readonly property bool useStd: cfg.popupMode === 0 || dialogFailed

    fullRepresentation: stdPopup
    Component {
        id: stdPopup
        Item {
            Layout.minimumWidth: root.useStd && stdLoader.item ? stdLoader.item.implicitWidth : 1
            Layout.preferredWidth: root.useStd && stdLoader.item ? stdLoader.item.implicitWidth : 1
            Layout.minimumHeight: root.useStd && stdLoader.item ? stdLoader.item.implicitHeight : 1
            Layout.preferredHeight: root.useStd && stdLoader.item ? stdLoader.item.implicitHeight : 1
            implicitWidth: root.useStd && stdLoader.item ? stdLoader.item.implicitWidth : 1
            implicitHeight: root.useStd && stdLoader.item ? stdLoader.item.implicitHeight : 1
            Loader {
                id: stdLoader
                anchors.fill: parent
                active: root.useStd
                sourceComponent: contentComp
            }
        }
    }
    Component { id: contentComp; PopupContent { app: root } }

    function updateAnchor() {
        if (!compactItem || !popupAnchorItem) return
        try {
            var pt = compactItem.mapToGlobal(0, 0)
            var w = (ownDialog && ownDialog.width > 0) ? ownDialog.width : cfg.popupWidth
            var scrX = Screen.virtualX
            var scrY = Screen.virtualY
            var scrW = Screen.width
            var scrH = Screen.height
            var pad = 10
            var gap = Math.max(0, cfg.popupGap || 0)
            var loc = panelLocation

            var btnCenterX = pt.x + compactItem.width / 2
            var targetLeftX = btnCenterX - w / 2
            var targetAnchorY = 0

            if (cfg.popupAlign === 0) {
                // Akıllı Otomatik: ekranın hangi tarafında açıldığına bakıp taşmadan hizala
                if (loc === PlasmaCore.Types.LeftEdge || loc === PlasmaCore.Types.RightEdge) {
                    targetLeftX = btnCenterX - w / 2
                } else if (btnCenterX > scrX + scrW * 0.65) {
                    targetLeftX = pt.x + compactItem.width - w
                } else if (btnCenterX < scrX + scrW * 0.35) {
                    targetLeftX = pt.x
                } else {
                    targetLeftX = btnCenterX - w / 2
                }
            } else if (cfg.popupAlign === 1) {
                // Butonun sol kenarı = 0 noktası
                targetLeftX = pt.x
            } else if (cfg.popupAlign === 2) {
                // Butonu ortala
                targetLeftX = btnCenterX - w / 2
            } else if (cfg.popupAlign === 3) {
                // Butonun sağ kenarına hizala
                targetLeftX = pt.x + compactItem.width - w
            } else if (cfg.popupAlign === 4) {
                // Sabit ekran konumu (0..2 üst satır, 3..5 alt satır; 0/3 sol, 1/4 orta, 2/5 sağ)
                var col = cfg.popupCorner % 3
                if (col === 0) targetLeftX = scrX + pad
                else if (col === 1) targetLeftX = scrX + (scrW - w) / 2
                else targetLeftX = scrX + scrW - w - pad
            }

            targetLeftX += (cfg.popupOffsetX || 0)
            var clampedX = Math.max(scrX + pad, Math.min(scrX + scrW - w - pad, targetLeftX))

            // Dikey boşluk: alttaki panelde yukarı, üstteki panelde aşağı it
            if (cfg.popupAlign === 4) {
                var isTop = cfg.popupCorner < 3
                if (isTop) {
                    targetAnchorY = (scrY + pad + gap) - pt.y
                } else {
                    var bottomEdgeY = (loc === PlasmaCore.Types.BottomEdge) ? (pt.y - gap) : (scrY + scrH - pad - gap)
                    targetAnchorY = bottomEdgeY - pt.y
                }
            } else {
                if (loc === PlasmaCore.Types.BottomEdge) targetAnchorY = -gap
                else if (loc === PlasmaCore.Types.TopEdge) targetAnchorY = gap
                else targetAnchorY = 0
            }

            // KWin Dialog, visualParent merkezine göre yatay ortalar → merkezi istenen hedefe kaydır
            if (loc === PlasmaCore.Types.LeftEdge && cfg.popupAlign !== 4) {
                popupAnchorItem.x = gap
                popupAnchorItem.y = 0
            } else if (loc === PlasmaCore.Types.RightEdge && cfg.popupAlign !== 4) {
                popupAnchorItem.x = -gap
                popupAnchorItem.y = 0
            } else {
                var desiredCenterX = clampedX + w / 2
                popupAnchorItem.x = Math.round(desiredCenterX - pt.x - compactItem.width / 2)
                popupAnchorItem.y = Math.round(targetAnchorY)
            }
            popupAnchorItem.width = compactItem.width
            popupAnchorItem.height = compactItem.height
        } catch (e) {}
    }

    function applyDialogProps() {
        if (!ownDialog) return
        try { ownDialog.visualParent = popupAnchorItem || compactItem } catch (e) {}
        var effLoc = panelLocation
        if (cfg.popupAlign === 4) {
            effLoc = (cfg.popupCorner < 3) ? PlasmaCore.Types.TopEdge : PlasmaCore.Types.BottomEdge
        }
        try { ownDialog.location = effLoc } catch (e) {}
        try { ownDialog.margin = 0 } catch (e) {}
        // 0 = çerçevesiz (kendi kartımız/camımız), 1 = Plasma temasının çerçevesi
        try { ownDialog.backgroundHints = cfg.backgroundStyle === 0 ? 1 : 0 } catch (e) {}
    }
    function positionDialog() {
        if (!ownDialog || !compactItem) return
        updateAnchor()
        applyDialogProps()
    }
    function ensureDialog() {
        if (ownDialog || dialogFailed || cfg.popupMode !== 1) return
        try {
            var initBg = cfg.backgroundStyle === 0
                ? "PlasmaCore.Dialog.StandardBackground"
                : "PlasmaCore.Dialog.NoBackground"
            var d = Qt.createQmlObject(
                "import QtQuick\nimport org.kde.plasma.core as PlasmaCore\n" +
                "PlasmaCore.Dialog { type: PlasmaCore.Dialog.AppletPopup; backgroundHints: " + initBg + "; flags: Qt.WindowStaysOnTopHint; hideOnWindowDeactivate: false }",
                root, "kisDialog")
            var content = contentComp.createObject(root, { "app": root })
            ownContent = content
            d.mainItem = content
            d.visibleChanged.connect(function () {
                if (!d.visible) {
                    root.closedAt = Date.now()
                    if (root.popupOpen && !root.useStd) root.popupOpen = false
                }
                Qt.callLater(root.updateLiveBlur)
                if (d.visible) blurSettleTimer.restart()
            })
            d.widthChanged.connect(function () { Qt.callLater(root.updateLiveBlur); blurSettleTimer.restart() })
            d.heightChanged.connect(function () { Qt.callLater(root.updateLiveBlur); blurSettleTimer.restart() })
            d.backgroundHintsChanged.connect(function () {
                if (root.cfg.backgroundStyle !== 0 && d.backgroundHints !== PlasmaCore.Dialog.NoBackground) {
                    Qt.callLater(root.reapplyThemeAndBlur)
                }
            })
            ownDialog = d
            applyDialogProps()
            Qt.callLater(root.updateLiveBlur)
            blurSettleTimer.restart()
        } catch (e) {
            console.warn("Kontrol Istasyonu: kendi penceresi olusturulamadi, standart popup kullaniliyor:", e)
            dialogFailed = true
        }
    }
    function initBlurHelper() {
        if (blurHelper) return
        try {
            blurHelper = Qt.createQmlObject(
                'import "blur" as KGlassControlBlur\nKGlassControlBlur.ControlBlurHelper {}',
                root, "kglassControlBlurHelper")
        } catch (e) {
            console.warn("Kontrol Istasyonu: blurHelper yuklenemedi:", e)
            blurHelper = null
        }
    }
    function updateLiveBlur() {
        if (!blurHelper || !ownDialog) return
        try {
            if (!useStd && cfg.backgroundStyle !== 0 && ownDialog.visible) {
                var pad = 12
                var effW = ownDialog.width > 0
                           ? ownDialog.width
                           : (ownContent && ownContent.implicitWidth > 0 ? ownContent.implicitWidth : (cfg.popupWidth + pad * 2))
                var effH = ownDialog.height > 0
                           ? ownDialog.height
                           : (ownContent && ownContent.implicitHeight > 0 ? ownContent.implicitHeight : 480)
                var cw = Math.max(0, Math.round(effW) - pad * 2)
                var ch = Math.max(0, Math.round(effH) - pad * 2)
                var rad = Math.max(0, cfg.cardRadius + 8)
                var con = cfg.blurContrast || 1.05
                var inten = cfg.blurIntensity || 1.0
                var sat = cfg.blurSaturation || 1.15
                blurHelper.setBlur(ownDialog, cw > 0 && ch > 0, pad, pad, cw, ch, rad, con, inten, sat)
            } else if (cfg.backgroundStyle !== 0) {
                blurHelper.setBlur(ownDialog, false, 0, 0, 0, 0, 0, 1.0, 1.0, 1.0)
            }
        } catch (e) {}
    }
    function reapplyThemeAndBlur() {
        if (!ownDialog) return
        applyDialogProps()
        Qt.callLater(updateLiveBlur)
        blurSettleTimer.restart()
        themeBlurTimer.restart()
    }
    Timer {
        id: blurSettleTimer
        interval: 60
        repeat: false
        onTriggered: root.updateLiveBlur()
    }
    Timer {
        id: themeBlurTimer
        interval: 260
        repeat: false
        onTriggered: {
            if (root.ownDialog) {
                root.applyDialogProps()
                root.updateLiveBlur()
            }
        }
    }
    Timer { id: armDeactivate; interval: 500; onTriggered: { if (root.ownDialog && root.popupOpen) { try { root.ownDialog.hideOnWindowDeactivate = true } catch (e) {} } } }
    Connections {
        target: root.cfg
        function onBackgroundStyleChanged() { root.applyDialogProps(); Qt.callLater(root.updateLiveBlur); blurSettleTimer.restart() }
        function onCardRadiusChanged() { Qt.callLater(root.updateLiveBlur); blurSettleTimer.restart() }
        function onBlurContrastChanged() { Qt.callLater(root.updateLiveBlur) }
        function onBlurIntensityChanged() { Qt.callLater(root.updateLiveBlur) }
        function onBlurSaturationChanged() { Qt.callLater(root.updateLiveBlur) }
        function onPopupModeChanged() {
            if (root.popupOpen) {
                root.popupOpen = false
            }
        }
    }
    Component.onCompleted: initBlurHelper()
    Connections {
        target: root.be
        function onIconRevChanged() {
            // Sistem ikon teması değiştiğinde tüm popup içeriğini yeniden oluşturarak bütün ikonları tazele
            if (root.ownDialog && root.ownContent) {
                var wasOpen = root.popupOpen
                var oldContent = root.ownContent
                var fresh = contentComp.createObject(root, { "app": root })
                root.ownContent = fresh
                root.ownDialog.mainItem = fresh
                oldContent.destroy()
                if (wasOpen) Qt.callLater(root.positionDialog)
            }
        }
    }
    onCompactItemChanged: applyDialogProps()
}
