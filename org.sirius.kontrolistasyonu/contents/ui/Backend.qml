import QtQuick
import org.kde.plasma.plasma5support as P5Support
import "parsers.js" as P

// Tüm sistem etkileşimi burada. Ek paket gerekmez: nmcli (NetworkManager), bluetoothctl (bluez),
// pactl (libpulse), gdbus (glib), kreadconfig6/kwriteconfig6 (KDE). Eksik olan araç sadece o özelliği gizler.
Item {
    id: be
    visible: false

    property bool popupOpen: false
    property string page: ""
    property int pollMs: 1500
    property string darkScheme: "BreezeDark"
    property string lightScheme: "BreezeLight"
    property bool darkTheme: false

    // ── Durum ──
    property string userName: ""
    property string fullName: ""
    property string homeDir: ""
    property string facePath: ""
    property bool wifiOn: false
    property string wifiSsid: ""
    property int wifiSignal: -1
    property bool ethOn: false
    property bool btOn: false
    property string btDevice: ""
    property bool dndOn: false
    property bool nightOn: false
    property bool caffeineOn: false
    property string profile: ""
    property string briApi: ""
    property string briId: ""
    property bool hasBri: false
    property int briMax: 100
    property real brightness: 0.5
    property real volume: 0.5
    property bool muted: false
    property int batPct: -1
    property string batState: ""
    property real batMinutes: 0
    property real batWatts: 0
    property real batHealth: 0
    property int batLimit: 0
    property bool tlpActive: false
    property string mediaPlayer: ""
    property string mediaStatus: ""
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaArt: ""
    property real mediaPos: 0
    property real mediaLen: 0
    property string mediaTrackId: ""
    property var players: []
    property string mediaSel: ""
    property string mediaIdentity: ""
    property string mediaDesktop: ""
    property bool mediaShuffle: false
    property string mediaLoop: "None"
    property bool mediaCanSeek: true
    property real _seekLockUntil: 0
    property string iconTheme: ""
    property int iconRev: 0
    property real _lastVolSoundAt: 0
    property real audioPeak: 0
    property var _volMon: null
    property string wallpaper: ""
    property var displays: []
    property var kbBacklight: null
    property bool audioDragging: false
    property var audio: ({ def: "", defsrc: "", sinks: [], sources: [], inputs: [] })
    property string _wifiSig: ""
    property real netDown: 0
    property real netUp: 0
    property var netPrev: null
    property var netDetails: ({ ip: "", ip6: "", gw: "", dns: [], hw: "", bssid: "", chan: "", freq: "", band: "", rate: "", signal: "", dbm: "", security: "", rows: [] })
    property bool kdcPresent: false
    property var kdcDevices: []
    property var extraBatteries: []
    // ── Dinamik KDE/sistem yetenekleri ──
    property bool hasWifi: true
    property bool hasBt: true
    property bool hasAudio: true
    property bool hasNight: true
    property bool hasDnd: true
    property bool hasShot: true
    property bool hasThemeSwitch: true
    property bool hasCaffeine: true
    property var customTiles: []
    property var customActive: []
    property var customLocal: ({})
    readonly property bool airplaneOn: !wifiOn && !btOn
    property real cpuPct: 0
    property real ramPct: 0
    property var cpuPrev: null
    property date now: new Date()
    property bool draggingBri: false
    property bool draggingVol: false

    // ── Sayfa verileri ──
    property var wifiList: []
    property bool wifiScanning: false
    property string wifiBusy: ""
    property string wifiError: ""
    property var btDevices: []
    property string btBusy: ""
    property var sinks: []
    property string defaultSink: ""

    readonly property bool charging: batState === "Charging" || batState === "Full"
    property var nm: null

    // ───────── Komut çalıştırıcı ─────────
    property var callbacks: ({})
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            exec.disconnectSource(sourceName)
            var cb = be.callbacks[sourceName]
            if (cb) {
                delete be.callbacks[sourceName]
                cb(data["stdout"] || "")
            }
        }
    }
    function run(cmd, cb) {
        if (cb) callbacks[cmd] = cb
        exec.connectSource(cmd)
    }
    function runLater(cmd) { run(cmd); refreshSoon.restart() }
    function q(s) { return P.shq(s) }

    // ───────── Betikler ─────────
    readonly property string pollScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
echo "wl=$(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list --rescan no 2>/dev/null | grep '^yes:' | head -1)"
echo "wifi=$(nmcli radio wifi 2>/dev/null)"
I=$(ip route show default 2>/dev/null | awk '{print $5; exit}')
if [ -n "$I" ]; then echo "net=$(cat /sys/class/net/$I/statistics/rx_bytes 2>/dev/null) $(cat /sys/class/net/$I/statistics/tx_bytes 2>/dev/null)"; fi
echo "eth=$(nmcli -t -f TYPE,STATE dev 2>/dev/null | grep -c '^ethernet:connected')"
echo "bt=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}')"
echo "btdev=$(bluetoothctl devices Connected 2>/dev/null | grep '^Device' | head -1 | cut -d' ' -f3-)"
echo "tlp=$(systemctl is-active tlp 2>/dev/null)"
nl=$(gdbus call --session --dest org.kde.KWin.NightLight --object-path /org/kde/KWin/NightLight --method org.freedesktop.DBus.Properties.Get org.kde.KWin.NightLight enabled 2>/dev/null | grep -oE 'true|false' | head -1)
if [ -z "$nl" ]; then nl=$(kreadconfig6 --file kwinrc --group NightColor --key Active 2>/dev/null); fi
echo "night=$nl"
echo "ictheme=$(kreadconfig6 --file kdeglobals --group Icons --key Theme 2>/dev/null)"
echo "caf=$(pgrep -f '[s]leep 31536000' >/dev/null && echo 1 || echo 0)"
p=$(gdbus call --system --dest net.hadess.PowerProfiles --object-path /net/hadess/PowerProfiles --method org.freedesktop.DBus.Properties.Get net.hadess.PowerProfiles ActiveProfile 2>/dev/null || gdbus call --system --dest org.freedesktop.UPower.PowerProfiles --object-path /org/freedesktop/UPower/PowerProfiles --method org.freedesktop.DBus.Properties.Get org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null)
echo "prof=$(echo "$p" | grep -o "'[^']*'" | tr -d "'")"
D=$(gdbus call --session --dest org.kde.ScreenBrightness --object-path /org/kde/ScreenBrightness --method org.freedesktop.DBus.Properties.Get org.kde.ScreenBrightness DisplaysDBusNames 2>/dev/null | grep -o "'[^']*'" | head -1 | tr -d "'")
if [ -n "$D" ]; then
  P=/org/kde/ScreenBrightness/$D; I=org.kde.ScreenBrightness.Display
  echo "briapi=new"; echo "brid=$D"
  echo "bri=$(gdbus call --session --dest org.kde.ScreenBrightness --object-path $P --method org.freedesktop.DBus.Properties.Get $I Brightness 2>/dev/null | grep -o '[0-9][0-9]*' | tail -1)"
  echo "brimax=$(gdbus call --session --dest org.kde.ScreenBrightness --object-path $P --method org.freedesktop.DBus.Properties.Get $I MaxBrightness 2>/dev/null | grep -o '[0-9][0-9]*' | tail -1)"
else
  L=org.kde.Solid.PowerManagement.Actions.BrightnessControl; P=/org/kde/Solid/PowerManagement/Actions/BrightnessControl
  echo "briapi=old"
  echo "bri=$(gdbus call --session --dest org.kde.Solid.PowerManagement --object-path $P --method $L.brightness 2>/dev/null | grep -o '[0-9][0-9]*' | tail -1)"
  echo "brimax=$(gdbus call --session --dest org.kde.Solid.PowerManagement --object-path $P --method $L.brightnessMax 2>/dev/null | grep -o '[0-9][0-9]*' | tail -1)"
fi
if [ -z "$D" ] && command -v brightnessctl >/dev/null 2>&1; then
  BC=$(brightnessctl g 2>/dev/null); BM=$(brightnessctl m 2>/dev/null)
  if [ -n "$BC" ] && [ -n "$BM" ]; then echo "briapi=ctl"; echo "bri=$BC"; echo "brimax=$BM"; fi
fi
echo "cpu=$(head -1 /proc/stat)"
echo "mem=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{print t" "a}' /proc/meminfo)"
if command -v pactl >/dev/null 2>&1; then
  echo "vol=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | head -1)"
  echo "mute=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null)"
elif command -v wpctl >/dev/null 2>&1; then
  WV=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
  echo "vol=$(echo "$WV" | awk '{printf "%d%%", $2*100}')"
  echo "$WV" | grep -qi MUTED && echo "mute=yes" || echo "mute=no"
fi
B=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
if [ -z "$B" ]; then
  for _p in /sys/class/power_supply/*; do
    if [ -r "$_p/type" ] && [ "$(cat "$_p/type" 2>/dev/null)" = "Battery" ] && [ -s "$_p/capacity" ]; then B="$_p"; break; fi
  done
fi
if [ -n "$B" ]; then
  E=energy; [ -e $B/energy_now ] || E=charge
  echo "bat=$(cat $B/capacity 2>/dev/null)"; echo "batst=$(cat $B/status 2>/dev/null)"
  echo "batd=$(cat $B/$E"_full_design" 2>/dev/null)"; echo "batlim=$(cat $B/charge_control_end_threshold 2>/dev/null)"
  echo "bate=$(cat $B/$E"_now" 2>/dev/null)"; echo "batf=$(cat $B/$E"_full" 2>/dev/null)"
  if [ -e $B/power_now ]; then echo "batp=$(cat $B/power_now)"; echo "batw=1"; else echo "batp=$(cat $B/current_now 2>/dev/null)"; fi
fi
for n in $(gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ListNames 2>/dev/null | grep -o "'org\.mpris\.MediaPlayer2\.[^']*'" | tr -d "'"); do
  echo "mpl=$n"
  echo "mpp=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.GetAll org.mpris.MediaPlayer2.Player 2>/dev/null | tr -s '[:space:]' ' ')"
  echo "mpm=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player Metadata 2>/dev/null | tr -s '[:space:]' ' ')"
  echo "mppos=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player Position 2>/dev/null | tr -s '[:space:]' ' ')"
  echo "mpi=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.GetAll org.mpris.MediaPlayer2 2>/dev/null | tr -s '[:space:]' ' ')"
done`

    readonly property string mediaOnlyScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
for n in $(gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ListNames 2>/dev/null | grep -o "'org\.mpris\.MediaPlayer2\.[^']*'" | tr -d "'"); do
  echo "mpl=$n"
  echo "mpp=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.GetAll org.mpris.MediaPlayer2.Player 2>/dev/null | tr -s '[:space:]' ' ')"
  echo "mpm=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player Metadata 2>/dev/null | tr -s '[:space:]' ' ')"
  echo "mppos=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player Position 2>/dev/null | tr -s '[:space:]' ' ')"
  echo "mpi=$(gdbus call --session --dest "$n" --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.GetAll org.mpris.MediaPlayer2 2>/dev/null | tr -s '[:space:]' ' ')"
done`

    function _applyPlayerList(pl) {
        players = pl
        var cur = null
        for (var i2 = 0; i2 < pl.length; i2++) if (mediaSel && pl[i2].name === mediaSel) cur = pl[i2]
        if (!cur) { for (var j = 0; j < pl.length; j++) if (pl[j].status === "Playing") { cur = pl[j]; break } }
        if (!cur && pl.length) cur = pl[0]
        var switched = cur ? (cur.name !== mediaPlayer) : (mediaPlayer !== "")
        mediaPlayer = cur ? cur.name : ""
        mediaStatus = cur ? cur.status : ""
        mediaTitle = cur ? (cur.title || cur.identity || "") : ""
        mediaArtist = cur ? cur.artist : ""
        mediaArt = cur ? cur.art : ""
        mediaLen = cur ? cur.length : 0
        if (switched || Date.now() >= _seekLockUntil) mediaPos = cur ? cur.pos : 0
        mediaTrackId = cur ? cur.trackid : ""
        mediaIdentity = cur ? cur.identity : ""
        mediaDesktop = cur ? cur.desktop : ""
        mediaShuffle = cur ? cur.shuffle : false
        mediaLoop = cur ? cur.loop : "None"
        mediaCanSeek = cur ? cur.canSeek : true
    }

    function selectPlayer(name) {
        if (!name || name === mediaPlayer) return
        mediaSel = name
        _seekLockUntil = 0
        _applyPlayerList(players)
        pollMediaFast()
    }

    function cyclePlayer(dir) {
        if (!players || players.length < 2) return
        var idx = 0
        for (var i = 0; i < players.length; i++) {
            if (players[i].name === mediaPlayer) { idx = i; break }
        }
        var next = (idx + (dir >= 0 ? 1 : -1) + players.length) % players.length
        selectPlayer(players[next].name)
    }

    function applyMediaOnly(out) { _applyPlayerList(P.parsePlayers(out)) }

    function pollMediaFast() { run(mediaOnlyScript, applyMediaOnly) }

    readonly property string infoScript: `U=$(id -un); echo "user=$U"; echo "full=$(getent passwd $U | cut -d: -f5 | cut -d, -f1)"; echo "home=$HOME"
for f in "$HOME/.face.icon" "$HOME/.face" "/var/lib/AccountsService/icons/$U"; do if [ -s "$f" ]; then echo "face=$f"; break; fi; done
w=$(gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript 'var o = ""; var ds = desktops(); for (var i = 0; i < ds.length; i++) { var d = ds[i]; d.currentConfigGroup = ["Wallpaper", d.wallpaperPlugin, "General"]; var v = d.readConfig("Image"); if (v) { o = v; break } } print(o)' 2>/dev/null | grep -o "'[^']*'" | head -1 | tr -d "'")
if [ -z "$w" ]; then w=$(grep '^Image=' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null | tail -1 | cut -d= -f2-); fi
w=$(echo "$w" | sed 's|^file://||')
if [ -d "$w" ]; then w=$(ls -S "$w"/contents/images/* 2>/dev/null | head -1); fi
echo "wall=$w"
(command -v nmcli >/dev/null 2>&1 && nmcli -t -f TYPE dev 2>/dev/null | grep -q '^wifi$') && echo "cap_wifi=1" || echo "cap_wifi=0"
(command -v bluetoothctl >/dev/null 2>&1 && bluetoothctl list 2>/dev/null | grep -q '^Controller') && echo "cap_bt=1" || echo "cap_bt=0"
((command -v pactl >/dev/null 2>&1 && pactl info >/dev/null 2>&1) || (command -v wpctl >/dev/null 2>&1 && wpctl get-volume @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1)) && echo "cap_audio=1" || echo "cap_audio=0"
(gdbus call --session --dest org.kde.KWin.NightLight --object-path /org/kde/KWin/NightLight --method org.freedesktop.DBus.Properties.Get org.kde.KWin.NightLight available 2>/dev/null | grep -q true || gdbus call --session --dest org.kde.KWin --object-path /ColorCorrect --method org.freedesktop.DBus.Properties.Get org.kde.kwin.ColorCorrect available 2>/dev/null | grep -q true) && echo "cap_night=1" || echo "cap_night=0"
(gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.NameHasOwner org.freedesktop.Notifications 2>/dev/null | grep -q true) && echo "cap_dnd=1" || echo "cap_dnd=0"
command -v spectacle >/dev/null 2>&1 && echo "cap_shot=1" || echo "cap_shot=0"
command -v plasma-apply-colorscheme >/dev/null 2>&1 && echo "cap_theme=1" || echo "cap_theme=0"
command -v systemd-inhibit >/dev/null 2>&1 && echo "cap_caf=1" || echo "cap_caf=0"`

    readonly property string wifiListScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan no 2>/dev/null; echo '##saved'; nmcli -t -f NAME,TYPE,DEVICE,TIMESTAMP connection show 2>/dev/null`
    readonly property string netDetailsScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
i=$(nmcli -t -f DEVICE,TYPE dev 2>/dev/null | sed -n 's/:wifi$//p' | head -1)
nmcli -t -f IP4.ADDRESS,IP6.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR,GENERAL.DEVICE dev show "$i" 2>/dev/null
nmcli -t -f ACTIVE,SSID,BSSID,CHAN,FREQ,RATE,SIGNAL,SECURITY dev wifi list --rescan no 2>/dev/null | grep '^yes:'
if [ -n "$i" ] && command -v iw >/dev/null 2>&1; then
  L=$(iw dev "$i" link 2>/dev/null)
  tx=$(echo "$L" | awk '/tx bitrate:/{print $3" "$4; exit}')
  rx=$(echo "$L" | awk '/rx bitrate:/{print $3" "$4; exit}')
  fq=$(echo "$L" | awk '/freq:/{print $2; exit}')
  sg=$(echo "$L" | awk '/signal:/{print $2" "$3; exit}')
  [ -n "$tx" ] && echo "iw_tx=$tx"
  [ -n "$rx" ] && echo "iw_rx=$rx"
  [ -n "$fq" ] && echo "iw_freq=$fq"
  [ -n "$sg" ] && echo "iw_sig=$sg"
fi`
    readonly property string upowerScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
if command -v upower >/dev/null 2>&1; then
  for d in $(upower -e 2>/dev/null); do
    case "$d" in *DisplayDevice*|*line_power*) continue ;; esac
    info=$(upower -i "$d" 2>/dev/null)
    ps=$(echo "$info" | awk -F: '/power supply:/{gsub(/^[ \t]+|[ \t]+$/,"",$2); print $2; exit}')
    np=$(echo "$info" | awk -F: '/native-path:/{gsub(/^[ \t]+|[ \t]+$/,"",$2); print $2; exit}')
    case "$np" in BAT*) [ "$ps" = "yes" ] && continue ;; esac
    mdl=$(echo "$info" | awk -F: '/model:/{sub(/^[^:]*:[ \t]*/,""); print; exit}')
    vnd=$(echo "$info" | awk -F: '/vendor:/{sub(/^[^:]*:[ \t]*/,""); print; exit}')
    st=$(echo "$info" | awk -F: '/state:/{gsub(/^[ \t]+|[ \t]+$/,"",$2); print $2; exit}')
    pct=$(echo "$info" | awk -F: '/percentage:/{match($2,/[0-9]+/); if (RSTART) print substr($2,RSTART,RLENGTH); exit}')
    lvl=$(echo "$info" | awk -F: '/battery-level:/{gsub(/^[ \t]+|[ \t]+$/,"",$2); print $2; exit}')
    ic=$(echo "$info" | awk -F: '/icon-name:/{gsub(/[ \t]+/,"",$2); print $2; exit}' | tr -d "'")
    kind=$(echo "$d" | awk -F/ '{print $NF}' | cut -d_ -f1)
    if [ -n "$pct" ] || [ -n "$lvl" ]; then echo "upb=$kind|$vnd|$mdl|$st|$pct|$lvl|$ic"; fi
  done
fi`
    readonly property string kdcScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
if command -v kdeconnect-cli >/dev/null 2>&1; then
  echo "kdc_present=1"
  kdeconnect-cli -l --id-name-only 2>/dev/null | while read -r id name; do
    if [ -z "$id" ]; then continue; fi
    P=/modules/kdeconnect/devices/$id
    g() { gdbus call --session --dest org.kde.kdeconnect --object-path $1 --method org.freedesktop.DBus.Properties.Get $2 $3 2>/dev/null; }
    reach=$(g $P org.kde.kdeconnect.device isReachable | grep -oE 'true|false')
    paired=$(g $P org.kde.kdeconnect.device isPaired | grep -oE 'true|false')
    if [ -z "$paired" ]; then paired=$(g $P org.kde.kdeconnect.device isTrusted | grep -oE 'true|false'); fi
    type=$(g $P org.kde.kdeconnect.device type | grep -o "'[^']*'" | tr -d "'")
    ch=$(g $P/battery org.kde.kdeconnect.device.battery charge | grep -o '[0-9-][0-9]*' | tail -1)
    chg=$(g $P/battery org.kde.kdeconnect.device.battery isCharging | grep -oE 'true|false')
    plg=$(gdbus call --session --dest org.kde.kdeconnect --object-path $P --method org.kde.kdeconnect.device.loadedPlugins 2>/dev/null | grep -o "'kdeconnect_[^']*'" | tr -d "'" | paste -sd, -)
    echo "kdc=$id|$name|$reach|$paired|$type|$ch|$chg|$plg"
  done
fi`
    readonly property string btListScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C; echo '##paired'; bluetoothctl devices Paired 2>/dev/null | grep '^Device'; echo '##conn'; bluetoothctl devices Connected 2>/dev/null | grep '^Device'; echo '##all'; bluetoothctl devices 2>/dev/null | grep '^Device'; echo '##info'; for m in $(bluetoothctl devices Paired 2>/dev/null | grep '^Device' | cut -d' ' -f2); do echo "bti=$m|$(bluetoothctl info $m 2>/dev/null | grep -E 'Icon:|Paired:|Trusted:|Battery Percentage:' | tr -s '[:space:]' ' ')"; done`
    readonly property string displayScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
S=org.kde.ScreenBrightness; O=/org/kde/ScreenBrightness
for d in $(gdbus call --session --dest $S --object-path $O --method org.freedesktop.DBus.Properties.Get $S DisplaysDBusNames 2>/dev/null | grep -o "'[^']*'" | tr -d "'"); do
  P=$O/$d
  g() { gdbus call --session --dest $S --object-path $P --method org.freedesktop.DBus.Properties.Get $S.Display $1 2>/dev/null; }
  echo "disp=$d|$(g Label | grep -o "'[^']*'" | head -1 | tr -d "'")|$(g Brightness | grep -o '[0-9][0-9]*' | tail -1)|$(g MaxBrightness | grep -o '[0-9][0-9]*' | tail -1)"
done
K=org.kde.Solid.PowerManagement.Actions.KeyboardBrightnessControl; KP=/org/kde/Solid/PowerManagement/Actions/KeyboardBrightnessControl
kb=$(gdbus call --session --dest org.kde.Solid.PowerManagement --object-path $KP --method $K.keyboardBrightness 2>/dev/null | grep -o '[0-9][0-9]*' | tail -1)
km=$(gdbus call --session --dest org.kde.Solid.PowerManagement --object-path $KP --method $K.keyboardBrightnessMax 2>/dev/null | grep -o '[0-9][0-9]*' | tail -1)
if [ -n "$kb" ]; then echo "kb=$kb|$km"; fi`
    readonly property string sinksScript: `export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C; echo "def=$(pactl get-default-sink 2>/dev/null)"; echo "defsrc=$(pactl get-default-source 2>/dev/null)"; echo "sinks=$(pactl -f json list sinks 2>/dev/null | tr -s '[:space:]' ' ')"; echo "sources=$(pactl -f json list sources 2>/dev/null | tr -s '[:space:]' ' ')"; echo "inputs=$(pactl -f json list sink-inputs 2>/dev/null | tr -s '[:space:]' ' ')"; echo "cards=$(pactl -f json list cards 2>/dev/null | tr -s '[:space:]' ' ')"; echo '##short'`

    // ───────── Anketleme ─────────
    function applyPoll(out) {
        var m = P.parseKv(out)
        var wl = m.wl ? P.splitEsc(m.wl) : []
        wifiOn = (m.wifi === "enabled")
        wifiSsid = wl.length >= 2 ? wl[1] : ""
        wifiSignal = wl.length >= 3 ? (parseInt(wl[2]) || 0) : -1
        ethOn = parseInt(m.eth) > 0
        btOn = (m.bt === "yes")
        btDevice = m.btdev || ""
        nightOn = (m.night === "true")
        if (m.ictheme && m.ictheme !== iconTheme) {
            var hadTheme = iconTheme !== ""
            iconTheme = m.ictheme
            if (hadTheme) iconRev = iconRev + 1
        }
        caffeineOn = (m.caf === "1")
        profile = m.prof || ""

        briApi = m.briapi || ""
        briId = m.brid || ""
        var bm = parseInt(m.brimax), b = parseInt(m.bri)
        hasBri = !isNaN(bm) && bm > 0 && !isNaN(b)
        if (hasBri) {
            briMax = bm
            if (!draggingBri) brightness = Math.max(0, Math.min(1, b / bm))
        }
        var mv = /(\d+)%/.exec(m.vol || "")
        if (mv && !draggingVol) volume = Math.max(0, Math.min(1.5, parseInt(mv[1]) / 100))
        muted = /yes/i.test(m.mute || "")

        var bp = parseInt(m.bat)
        batPct = isNaN(bp) ? -1 : bp
        batState = m.batst || ""
        batMinutes = P.batteryEstimate(batState, m.bate, m.batf, m.batp)
        var bd = parseFloat(m.batd), bf = parseFloat(m.batf)
        batHealth = (bd > 0 && bf > 0) ? Math.min(100, Math.round(100 * bf / bd)) : 0
        var bl = parseInt(m.batlim)
        batLimit = (!isNaN(bl) && bl > 0 && bl < 100) ? bl : 0
        tlpActive = (m.tlp === "active")
        batWatts = m.batw === "1" ? (parseFloat(m.batp) || 0) / 1000000 : 0

        _applyPlayerList(P.parsePlayers(out))

        var cp = (m.cpu || "").split(/\s+/).slice(1).map(Number)
        if (cp.length >= 5) {
            var tot = 0
            for (var i = 0; i < Math.min(8, cp.length); i++) tot += cp[i]
            var idl = cp[3] + (cp[4] || 0)
            if (cpuPrev && tot > cpuPrev.t) cpuPct = Math.max(0, Math.min(100, 100 * (1 - (idl - cpuPrev.i) / (tot - cpuPrev.t))))
            cpuPrev = { t: tot, i: idl }
        }
        var mm = (m.mem || "").split(" ")
        if (mm.length >= 2 && parseFloat(mm[0]) > 0) ramPct = 100 * (1 - parseFloat(mm[1]) / parseFloat(mm[0]))

        var nt = (m.net || "").split(" ")
        if (nt.length >= 2 && nt[0] !== "") {
            var rx = parseFloat(nt[0]), tx = parseFloat(nt[1]), tnow = Date.now()
            if (netPrev && tnow > netPrev.t && rx >= netPrev.rx) {
                var dt = (tnow - netPrev.t) / 1000
                netDown = (rx - netPrev.rx) / dt
                netUp = (tx - netPrev.tx) / dt
            }
            netPrev = { rx: rx, tx: tx, t: tnow }
        }
        var flags = []
        for (var ci = 0; ci < customTiles.length; ci++) {
            if (effCheck(customTiles[ci]) !== "") flags.push(m["cc" + ci] === "1")
            else flags.push(!!customLocal[ci])
        }
        customActive = flags

        readDnd()
        now = new Date()
    }
    function applyInfo(out) {
        var m = P.parseKv(out)
        userName = m.user || ""
        fullName = m.full || ""
        homeDir = m.home || ""
        facePath = m.face || ""
        try { wallpaper = m.wall ? decodeURIComponent(m.wall) : "" } catch (e) { wallpaper = m.wall || "" }
        if (m.cap_wifi !== undefined) hasWifi = (m.cap_wifi === "1")
        if (m.cap_bt !== undefined) hasBt = (m.cap_bt === "1")
        if (m.cap_audio !== undefined) hasAudio = (m.cap_audio === "1")
        if (m.cap_night !== undefined) hasNight = (m.cap_night === "1")
        if (m.cap_dnd !== undefined) hasDnd = (m.cap_dnd === "1")
        if (m.cap_shot !== undefined) hasShot = (m.cap_shot === "1")
        if (m.cap_theme !== undefined) hasThemeSwitch = (m.cap_theme === "1")
        if (m.cap_caf !== undefined) hasCaffeine = (m.cap_caf === "1")
    }
    function effCheck(t) {
        if (!t) return ""
        if (t.check) return t.check
        if (parseInt(t.second) === 2) return "pgrep -f " + q(P.bracketPattern(t.cmd2 || t.cmd))
        return ""
    }
    function customChecks() {
        var out = ""
        for (var i = 0; i < customTiles.length; i++) {
            var c = effCheck(customTiles[i])
            if (c !== "") out += "\nif sh -c " + q(c) + " >/dev/null 2>&1; then echo \"cc" + i + "=1\"; else echo \"cc" + i + "=0\"; fi"
        }
        return out
    }
    function poll() { run(pollScript + customChecks(), applyPoll); pollPage() }
    onCustomTilesChanged: Qt.callLater(poll)
    function pollPage() {
        if (page === "wifi") { refreshWifi(false); if (wifiSsid !== "") fetchNetDetails() }
        else if (page === "bt") refreshBt()
        else if (page === "audio") refreshAudio()
        else if (page === "display") refreshDisplays()
        else if (page === "power") refreshPower()
        else if (page === "kdeconnect") refreshKdc()
    }
    function refreshPower() {
        run(upowerScript, function (o) { extraBatteries = P.parseExtraBatteries(o) })
    }
    function refreshWifi(rescan) {
        if (rescan) { wifiScanning = true; run("nmcli dev wifi rescan 2>/dev/null; sleep 2; echo done", function () { run(wifiListScript, applyWifiList); wifiScanning = false }) }
        run(wifiListScript, applyWifiList)
    }
    function applyWifiList(out) {
        var arr = P.parseWifiList(out)
        var sig = JSON.stringify(arr.map(function (n) { return [n.ssid, n.inUse, n.saved, n.secured] }))
        if (sig !== _wifiSig) { _wifiSig = sig; wifiList = arr }   // sinyal dalgalanması listeyi sıfırlamasın
    }
    property string _btSig: ""
    function refreshKdc() {
        run(kdcScript, function (o) {
            var r = P.parseKdc(o)
            kdcPresent = r.present
            kdcDevices = r.devices
        })
    }
    function fetchNetDetails() { run(netDetailsScript, function (o) { netDetails = P.parseNetDetails(o) }) }
    function kdcRun(id, args) { runLater("kdeconnect-cli -d " + q(id) + " " + args) }
    function kdcShare(id, path) { kdcRun(id, "--share " + q(path)) }
    function kdcBrowse(id) {
        var safeId = String(id || "").replace(/[^A-Za-z0-9_-]/g, "")
        if (!safeId) return
        run("gdbus call --session --dest org.kde.kdeconnect --object-path /modules/kdeconnect/devices/" + safeId
            + "/sftp --method org.kde.kdeconnect.device.sftp.startBrowsing >/dev/null 2>&1 || "
            + "(kdeconnect-cli -d " + q(id) + " --mount >/dev/null 2>&1 && "
            + "MP=$(kdeconnect-cli -d " + q(id) + " --get-mount-point 2>/dev/null) && [ -n \"$MP\" ] && nohup setsid xdg-open \"$MP\" >/dev/null 2>&1 &)")
    }
    function kdcSms(id) {
        run("if command -v kdeconnect-sms >/dev/null 2>&1; then nohup setsid kdeconnect-sms --device " + q(id)
            + " >/dev/null 2>&1 & else nohup setsid kdeconnect-app >/dev/null 2>&1 & fi")
    }
    function toggleAirplane() {
        if (airplaneOn) { wifiOn = true; runLater("nmcli radio wifi on; rfkill unblock bluetooth") }
        else { wifiOn = false; btOn = false; runLater("nmcli radio wifi off; bluetoothctl power off; rfkill block bluetooth") }
    }
    function connDown(name) { wifiBusy = name; run("nmcli connection down id " + q(name) + " 2>&1; echo ok", function () { wifiBusy = ""; refreshWifi(false); poll() }) }

    function customPress(i) {
        var t = customTiles[i]
        if (!t) return
        var bg = function (c) { return "nohup setsid sh -c " + q(c) + " >/dev/null 2>&1 &" }
        var active = !!customActive[i]
        var second = parseInt(t.second) || 0
        var loc = customLocal
        if (!active) {
            run(bg(t.cmd)); loc[i] = true
        } else if (second === 0) {
            run(bg(t.cmd))
        } else if (second === 1) {
            if (t.cmd2) run(bg(t.cmd2)); loc[i] = false
        } else if (second === 2) {
            run("pkill -f " + q(P.bracketPattern(t.cmd2 || t.cmd))); loc[i] = false
        } else {
            loc[i] = false
        }
        customLocal = loc
        var flags = customActive.slice(); flags[i] = !!loc[i]; customActive = flags
        refreshSoon.restart()
    }
    function refreshBt() {
        run(btListScript, function (o) {
            var arr = P.parseBtDevices(o)
            var sig = JSON.stringify(arr)
            if (sig !== _btSig) { _btSig = sig; btDevices = arr }
        })
    }
    property string _audSig: ""
    function refreshAudio() {
        run(sinksScript, function (o) {
            if (audioDragging) return
            var r = P.parseAudio(o)
            var sig = JSON.stringify(r)
            if (sig !== _audSig) { _audSig = sig; audio = r; sinks = r.sinks; defaultSink = r.def }
        })
    }
    function refreshDisplays() {
        run(displayScript, function (o) {
            if (draggingBri) return
            var r = P.parseDisplays(o)
            displays = r.displays
            kbBacklight = r.kb
        })
    }
    function setDisplayBrightness(id, frac, max) {
        run("gdbus call --session --dest org.kde.ScreenBrightness --object-path /org/kde/ScreenBrightness/" + id + " --method org.kde.ScreenBrightness.Display.SetBrightness " + Math.max(1, Math.round(frac * max)) + " 1")
    }
    function setKeyboardBrightness(v) {
        run("gdbus call --session --dest org.kde.Solid.PowerManagement --object-path /org/kde/Solid/PowerManagement/Actions/KeyboardBrightnessControl --method org.kde.Solid.PowerManagement.Actions.KeyboardBrightnessControl.setKeyboardBrightness " + Math.round(v))
    }
    function setSinkVolume(name, frac) { run("pactl set-sink-mute " + q(name) + " 0; pactl set-sink-volume " + q(name) + " " + Math.round(frac * 100) + "%") }
    function clampVolumesTo100() {
        var cmds = []
        if (audio && Array.isArray(audio.sinks)) {
            audio.sinks.forEach(function (s) { if (s.vol > 1.001) cmds.push("pactl set-sink-volume " + q(s.name) + " 100%") })
        }
        if (audio && Array.isArray(audio.sources)) {
            audio.sources.forEach(function (s) { if (s.vol > 1.001) cmds.push("pactl set-source-volume " + q(s.name) + " 100%") })
        }
        if (audio && Array.isArray(audio.inputs)) {
            audio.inputs.forEach(function (inp) { if (inp.vol > 1.001) cmds.push("pactl set-sink-input-volume " + inp.index + " 100%") })
        }
        // Varsayılan çıkışı da sistemden canlı kontrol edip %100 üstündeyse doğrudan %100'e indir
        cmds.push("if command -v pactl >/dev/null 2>&1; then V=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -o '[0-9]\\+%' | head -1 | tr -d '%'); if [ -n \"$V\" ] && [ \"$V\" -gt 100 ]; then pactl set-sink-volume @DEFAULT_SINK@ 100%; fi; elif command -v wpctl >/dev/null 2>&1; then wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 100% 2>/dev/null || true; fi")
        if (volume > 1.0) volume = 1.0
        run(cmds.join("; ") + "; echo ok", function () { _audSig = ""; refreshAudio(); poll() })
    }
    function setSourceVolume(name, frac) { run("pactl set-source-mute " + q(name) + " 0; pactl set-source-volume " + q(name) + " " + Math.round(frac * 100) + "%") }
    function setInputVolume(index, frac) { run("pactl set-sink-input-mute " + index + " 0; pactl set-sink-input-volume " + index + " " + Math.round(frac * 100) + "%") }
    function toggleSinkMute(name) { run("pactl set-sink-mute " + q(name) + " toggle; echo ok", function () { _audSig = ""; refreshAudio() }) }
    function toggleSourceMute(name) { run("pactl set-source-mute " + q(name) + " toggle; echo ok", function () { _audSig = ""; refreshAudio() }) }
    function toggleInputMute(index) { run("pactl set-sink-input-mute " + index + " toggle; echo ok", function () { _audSig = ""; refreshAudio() }) }
    function setCardProfile(card, profile) { run("pactl set-card-profile " + q(card) + " " + q(profile) + "; echo ok", function () { _audSig = ""; refreshAudio() }) }
    function setSource(name) { run("pactl set-default-source " + q(name) + "; echo ok", function () { _audSig = ""; refreshAudio() }) }

    Timer { id: pollTimer; interval: be.popupOpen ? be.pollMs : 8000; repeat: true; running: true; triggeredOnStart: true; onTriggered: be.poll() }
    Timer { id: kdcTimer; interval: be.popupOpen ? 6000 : 45000; repeat: true; running: true; triggeredOnStart: true; onTriggered: be.refreshKdc() }
    Timer { id: refreshSoon; interval: 700; onTriggered: be.poll() }
    Timer { id: fastMediaSoon; interval: 180; onTriggered: be.pollMediaFast() }
    onPopupOpenChanged: if (popupOpen) { run(infoScript, applyInfo); poll() }
    onPageChanged: if (page === "wifi") refreshWifi(true); else pollPage()
    Component.onCompleted: {
        run(infoScript, applyInfo)
        try {
            nm = Qt.createQmlObject("import QtQuick\nimport org.kde.notificationmanager as NM\nNM.Settings {}", be, "kisNotifSettings")
        } catch (e) { nm = null }
        try {
            _volMon = Qt.createQmlObject(
                "import QtQuick\nimport org.kde.plasma.private.volume as Vol\n" +
                "Vol.VolumeMonitor { target: (be.popupOpen && !be.muted) ? Vol.PreferredDevice.sink : null }",
                be, "kisVolMon")
            _volMon.volumeChanged.connect(function () {
                be.audioPeak = (be.popupOpen && !be.muted) ? Math.max(0, Math.min(1, _volMon.volume || 0)) : 0
            })
        } catch (e) { _volMon = null }
    }

    // ───────── Rahatsız Etme ─────────
    function readDnd() {
        if (nm) {
            try {
                nm.load()
                var u = nm.notificationsInhibitedUntil
                dndOn = !!u && u > new Date()
                return
            } catch (e) {}
        }
        run("kreadconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until", function (o) {
            var d = new Date(o.trim())
            dndOn = !isNaN(d.getTime()) && d > new Date()
        })
    }
    function toggleDnd() {
        var on = !dndOn
        dndOn = on
        if (nm) {
            try {
                if (on) { var d = new Date(); d.setFullYear(d.getFullYear() + 1); nm.notificationsInhibitedUntil = d }
                else nm.notificationsInhibitedUntil = undefined
                nm.save()
                return
            } catch (e) {}
        }
        runLater(on ? "kwriteconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until $(date -d '+1 year' +%Y-%m-%dT%H:%M:%S)"
                    : "kwriteconfig6 --file plasmanotifyrc --group DoNotDisturb --key Until --delete")
    }

    // ───────── Eylemler ─────────
    function toggleWifi() { wifiOn = !wifiOn; runLater("nmcli radio wifi " + (wifiOn ? "on" : "off")); if (wifiOn) Qt.callLater(function () { page === "wifi" && refreshWifi(true) }) }
    function toggleBt() {
        btOn = !btOn
        runLater(btOn ? "rfkill unblock bluetooth; sleep 0.5; bluetoothctl power on" : "bluetoothctl power off")
    }
    function toggleNight() {
        nightOn = !nightOn
        var v = nightOn ? "true" : "false"
        runLater("if [ \"$(kreadconfig6 --file kwinrc --group NightColor --key Active 2>/dev/null)\" = \"" + v + "\" ]; then "
                 + "kwriteconfig6 --file kwinrc --group NightColor --key Active --delete; fi; "
                 + "kwriteconfig6 --file kwinrc --group NightColor --key Active --type bool --notify " + v)
    }
    function toggleTheme() { runLater("plasma-apply-colorscheme " + q(darkTheme ? lightScheme : darkScheme)) }
    function toggleCaffeine() {
        caffeineOn = !caffeineOn
        runLater(caffeineOn
            ? "if command -v kde-inhibit >/dev/null; then nohup setsid kde-inhibit --power --screenSaver sleep 31536000 >/dev/null 2>&1 & else nohup setsid systemd-inhibit --what=idle:sleep --who='Kontrol Istasyonu' --why='Kafein modu' sleep 31536000 >/dev/null 2>&1 & fi"
            : "pkill -f '[s]leep 31536000'")
    }
    function setProfile(p) {
        profile = p
        var v = q("<'" + p + "'>")
        runLater("gdbus call --system --dest net.hadess.PowerProfiles --object-path /net/hadess/PowerProfiles --method org.freedesktop.DBus.Properties.Set net.hadess.PowerProfiles ActiveProfile " + v
                 + " >/dev/null 2>&1 || gdbus call --system --dest org.freedesktop.UPower.PowerProfiles --object-path /org/freedesktop/UPower/PowerProfiles --method org.freedesktop.DBus.Properties.Set org.freedesktop.UPower.PowerProfiles ActiveProfile " + v)
    }
    function cycleProfile() { setProfile(profile === "power-saver" ? "balanced" : (profile === "balanced" ? "performance" : "power-saver")) }

    function setBrightness(v) {
        brightness = v
        var val = Math.max(1, Math.round(v * briMax))
        if (briApi === "new")
            run("gdbus call --session --dest org.kde.ScreenBrightness --object-path /org/kde/ScreenBrightness/" + briId + " --method org.kde.ScreenBrightness.Display.SetBrightness " + val + " 1")
        else if (briApi === "ctl")
            run("brightnessctl s " + Math.max(1, Math.round(v * 100)) + "%")
        else
            run("gdbus call --session --dest org.kde.Solid.PowerManagement --object-path /org/kde/Solid/PowerManagement/Actions/BrightnessControl --method org.kde.Solid.PowerManagement.Actions.BrightnessControl.setBrightness " + val)
    }
    function setVolume(v) {
        volume = v; muted = false
        var pct = Math.round(v * 100)
        run("if command -v pactl >/dev/null 2>&1; then pactl set-sink-mute @DEFAULT_SINK@ 0; pactl set-sink-volume @DEFAULT_SINK@ " + pct + "%; elif command -v wpctl >/dev/null 2>&1; then wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " + pct + "%; fi")
    }
    function playVolumeFeedback() {
        var nowMs = Date.now()
        if (nowMs - _lastVolSoundAt < 140) return
        _lastVolSoundAt = nowMs
        run("if command -v canberra-gtk-play >/dev/null 2>&1; then canberra-gtk-play -i audio-volume-change >/dev/null 2>&1 & "
            + "elif [ -f /usr/share/sounds/ocean/stereo/audio-volume-change.oga ]; then (paplay /usr/share/sounds/ocean/stereo/audio-volume-change.oga || pw-play /usr/share/sounds/ocean/stereo/audio-volume-change.oga) >/dev/null 2>&1 & "
            + "elif [ -f /usr/share/sounds/freedesktop/stereo/audio-volume-change.oga ]; then (paplay /usr/share/sounds/freedesktop/stereo/audio-volume-change.oga || pw-play /usr/share/sounds/freedesktop/stereo/audio-volume-change.oga) >/dev/null 2>&1 & fi")
    }
    function toggleMute() {
        muted = !muted
        runLater("if command -v pactl >/dev/null 2>&1; then pactl set-sink-mute @DEFAULT_SINK@ toggle; elif command -v wpctl >/dev/null 2>&1; then wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; fi")
    }
    function setSink(name) {
        defaultSink = name
        run("pactl set-default-sink " + q(name) + "; for i in $(pactl list short sink-inputs | cut -f1); do pactl move-sink-input $i " + q(name) + "; done; echo ok",
            function () { _audSig = ""; refreshAudio(); poll() })
    }

    function wifiConnect(net, password) {
        wifiError = ""; wifiBusy = net.ssid
        var cmd = (net.kind && net.kind !== "wifi") ? "nmcli connection up id " + q(net.ssid) : (net.saved && !password)
            ? "nmcli connection up id " + q(net.ssid)
            : "nmcli dev wifi connect " + q(net.ssid) + (password ? " password " + q(password) : "")
        run("export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C; " + cmd + " 2>&1; echo \"##rc=$?\"", function (o) {
            wifiBusy = ""
            var m = /##rc=(\d+)/.exec(o)
            if (m && m[1] !== "0") wifiError = (o.split("\n")[0] || "Bağlanılamadı").replace(/^Error:\s*/, "")
            refreshWifi(false); poll()
        })
    }
    function wifiDisconnect() {
        wifiBusy = wifiSsid
        run("nmcli dev disconnect $(nmcli -t -f DEVICE,TYPE dev | sed -n 's/:wifi$//p' | head -1) 2>&1; echo ok", function () { wifiBusy = ""; refreshWifi(false); poll() })
    }
    function wifiForget(ssid) { run("nmcli connection delete id " + q(ssid) + "; echo ok", function () { refreshWifi(false) }) }

    function btConnect(dev) { btBusy = dev.mac; run("bluetoothctl connect " + dev.mac + " 2>&1; echo ok", function () { btBusy = ""; refreshBt(); poll() }) }
    function btDisconnect(dev) { btBusy = dev.mac; run("bluetoothctl disconnect " + dev.mac + " 2>&1; echo ok", function () { btBusy = ""; refreshBt(); poll() }) }

    function mediaCtl(method) { mediaCtlFor(mediaPlayer, method) }
    function mediaCtlFor(name, method) {
        if (!name) return
        if (name === mediaPlayer) {
            if (method === "PlayPause") mediaStatus = (mediaStatus === "Playing" ? "Paused" : "Playing")
            else if (method === "Play") mediaStatus = "Playing"
            else if (method === "Pause" || method === "Stop") mediaStatus = "Paused"
        }
        var cmd = "if command -v dbus-send >/dev/null 2>&1; then dbus-send --session --type=method_call --dest=" + q(name)
                + " /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player." + method
                + "; else gdbus call --session --dest " + q(name) + " --object-path /org/mpris/MediaPlayer2 --method org.mpris.MediaPlayer2.Player." + method + "; fi"
        run(cmd, function () { fastMediaSoon.restart() })
    }
    function mediaSetProp(prop, variant) {
        if (!mediaPlayer) return
        runLater("gdbus call --session --dest " + q(mediaPlayer) + " --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.Set org.mpris.MediaPlayer2.Player " + prop + " " + q(variant))
    }
    function toggleShuffle() { mediaShuffle = !mediaShuffle; mediaSetProp("Shuffle", "<" + (mediaShuffle ? "true" : "false") + ">") }
    function cycleLoop() {
        var n = mediaLoop === "None" ? "Playlist" : (mediaLoop === "Playlist" ? "Track" : "None")
        mediaLoop = n
        mediaSetProp("LoopStatus", "<'" + n + "'>")
    }
    function mediaSeek(frac) {
        if (!mediaPlayer || mediaLen <= 0) return
        var targetUs = Math.max(0, Math.min(mediaLen, Math.round(frac * mediaLen)))
        var deltaUs = Math.round(targetUs - mediaPos)
        mediaPos = targetUs
        _seekLockUntil = Date.now() + 1800
        var tid = mediaTrackId || "/org/mpris/MediaPlayer2/TrackList/NoTrack"
        var cmd = "if command -v dbus-send >/dev/null 2>&1; then "
                + "dbus-send --session --type=method_call --print-reply --dest=" + q(mediaPlayer)
                + " /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.SetPosition objpath:" + q(tid) + " int64:" + targetUs
                + " >/dev/null 2>&1 || dbus-send --session --type=method_call --dest=" + q(mediaPlayer)
                + " /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.Seek int64:" + deltaUs
                + "; else gdbus call --session --dest " + q(mediaPlayer) + " --object-path /org/mpris/MediaPlayer2 --method org.mpris.MediaPlayer2.Player.SetPosition " + q(tid) + " " + targetUs
                + " >/dev/null 2>&1 || gdbus call --session --dest " + q(mediaPlayer) + " --object-path /org/mpris/MediaPlayer2 --method org.mpris.MediaPlayer2.Player.Seek -- " + deltaUs + "; fi"
        run(cmd, function () { fastMediaSoon.restart() })
    }
    function mediaSeekRelative(deltaSec) {
        if (!mediaPlayer || !mediaCanSeek) return
        var us = Math.round(deltaSec * 1000000)
        if (mediaLen > 0) {
            mediaPos = Math.max(0, Math.min(mediaLen, mediaPos + us))
            _seekLockUntil = Date.now() + 1400
        }
        var cmd = "if command -v dbus-send >/dev/null 2>&1; then dbus-send --session --type=method_call --dest=" + q(mediaPlayer)
                + " /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.Seek int64:" + us
                + "; else gdbus call --session --dest " + q(mediaPlayer) + " --object-path /org/mpris/MediaPlayer2 --method org.mpris.MediaPlayer2.Player.Seek -- " + us + "; fi"
        run(cmd, function () { fastMediaSoon.restart() })
    }
    function openSystemMonitor() { run("plasma-systemmonitor || ksysguard || systemsettings") }
    function openKdeConnect() {
        run("if command -v kdeconnect-app >/dev/null 2>&1; then nohup setsid kdeconnect-app >/dev/null 2>&1 & "
            + "elif command -v kdeconnect-settings >/dev/null 2>&1; then nohup setsid kdeconnect-settings >/dev/null 2>&1 & "
            + "else kcmshell6 kcm_kdeconnect >/dev/null 2>&1 || systemsettings kcm_kdeconnect >/dev/null 2>&1 & fi")
    }
    function openKcm(name) {
        if (name === "kcm_kdeconnect") { openKdeConnect(); return }
        run("kcmshell6 " + name + " >/dev/null 2>&1 || systemsettings " + name)
    }
    function screenshot() { run("sleep 0.5; spectacle -r") }
    function powerAction(cmd) { run(cmd) }
}
