import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Tüm kullanıcı ayarlarını ~/.config/kglasscontrol/config.json dosyasında küresel olarak saklar.
// Eklenti güncellendiğinde, eski sürüme dönüldüğünde veya panelden kaldırılıp yeniden eklendiğinde ayarlar korunur.
Item {
    id: store
    visible: false

    property var cfg: null
    property bool loaded: false
    property bool hydrating: false

    readonly property var keys: [
        "darkScheme", "lightScheme", "pollMs", "layout", "tileShape", "columns",
        "cardRadius", "cardOpacity", "glass", "popupMode", "popupAlign", "popupCorner",
        "popupOffsetX", "popupGap",
        "backgroundStyle", "glassTint", "glassBlur", "panelOpacity", "blurContrast",
        "blurIntensity", "blurSaturation", "popupWidth",
        "animations", "animSpeed", "clickMode", "showMedia", "mediaBlurBg", "panelMediaBlur",
        "showSliders", "showStats",
        "showHint", "hiddenTiles", "collapseTiles", "collapsedTileRows", "tileOrder", "customTiles", "extraTiles",
        "raiseMaxVolume", "volumeFeedback", "panelCustomIcon", "panelWifi", "panelBt", "panelVolume",
        "panelBattery", "panelBatteryText", "updateRepo", "autoCheckUpdates",
        "autoInstallUpdates", "createBackup", "dismissedVersion"
    ]

    function shq(s) { return "'" + String(s || "").replace(/'/g, "'\\''") + "'" }

    property var callbacks: ({})
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            exec.disconnectSource(sourceName)
            var cb = store.callbacks[sourceName]
            if (cb) {
                delete store.callbacks[sourceName]
                cb(data["stdout"] || "", data["exit code"] || 0)
            }
        }
    }
    function run(cmd, cb) {
        if (cb) callbacks[cmd] = cb
        exec.connectSource(cmd)
    }

    function loadGlobal() {
        if (!cfg) return
        run("cat \"$HOME/.config/kglasscontrol/config.json\" 2>/dev/null || true", function (out) {
            var trimmed = (out || "").trim()
            if (trimmed !== "") {
                try {
                    var obj = JSON.parse(trimmed)
                    if (obj && typeof obj === "object") {
                        hydrating = true
                        for (var i = 0; i < keys.length; i++) {
                            var k = keys[i]
                            if (obj.hasOwnProperty(k) && obj[k] !== undefined && cfg[k] !== obj[k]) {
                                try { cfg[k] = obj[k] } catch (e) {}
                            }
                        }
                        hydrating = false
                        loaded = true
                        return
                    }
                } catch (e) {
                    hydrating = false
                }
            }
            loaded = true
            saveNow()
        })
    }

    function snapshot() {
        var obj = {}
        if (!cfg) return obj
        for (var i = 0; i < keys.length; i++) {
            var k = keys[i]
            try {
                if (cfg[k] !== undefined) obj[k] = cfg[k]
            } catch (e) {}
        }
        return obj
    }

    function saveNow() {
        if (!cfg || hydrating || !loaded) return
        var jsonStr = JSON.stringify(snapshot(), null, 2) + "\n"
        var cmd = "mkdir -p \"$HOME/.config/kglasscontrol\" && printf '%s' " + shq(jsonStr)
                + " > \"$HOME/.config/kglasscontrol/.config.json.tmp\" && "
                + "mv -f \"$HOME/.config/kglasscontrol/.config.json.tmp\" \"$HOME/.config/kglasscontrol/config.json\""
        run(cmd)
    }

    function scheduleSave() {
        if (!loaded || hydrating) return
        saveTimer.restart()
    }

    Timer {
        id: saveTimer
        interval: 350
        repeat: false
        onTriggered: store.saveNow()
    }

    Connections {
        target: store.cfg
        ignoreUnknownSignals: true
        function onValueChanged() { store.scheduleSave() }
    }

    Component.onCompleted: Qt.callLater(loadGlobal)
}
