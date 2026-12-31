.pragma library

// "a:b\:c:d" -> ["a","b:c","d"]  (nmcli -t kaçışlarını çözer)
function splitEsc(line, sep) {
    sep = sep || ":"
    var out = [], cur = ""
    for (var i = 0; i < line.length; i++) {
        var c = line.charAt(i)
        if (c === "\\" && i + 1 < line.length) { cur += line.charAt(i + 1); i++ }
        else if (c === sep) { out.push(cur); cur = "" }
        else cur += c
    }
    out.push(cur)
    return out
}

function shq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

function parseKv(out) {
    var m = {}
    String(out).split("\n").forEach(function (l) {
        var i = l.indexOf("=")
        if (i > 0) m[l.substring(0, i)] = l.substring(i + 1).trim()
    })
    return m
}

function fmtAgo(ts) {
    ts = parseInt(ts)
    if (!ts) return "Hiç kullanılmadı"
    var d = Math.max(0, Math.floor(Date.now() / 1000) - ts)
    if (d < 60) return "En son: az önce"
    if (d < 3600) return "En son: " + Math.floor(d / 60) + " dk önce"
    if (d < 86400) return "En son: " + Math.floor(d / 3600) + " sa önce"
    if (d < 172800) return "En son: dün"
    return "En son: " + Math.floor(d / 86400) + " gün önce"
}

function fmtRate(bps) {
    if (!(bps >= 0)) return "0 B/s"
    if (bps < 1024) return Math.round(bps) + " B/s"
    if (bps < 1048576) return (bps / 1024).toFixed(1) + " KiB/s"
    return (bps / 1048576).toFixed(1) + " MiB/s"
}

function parseWifiList(out) {
    var parts = String(out).split("##saved")
    var savedWifi = {}, others = []
    if (parts.length > 1) parts[1].split("\n").forEach(function (l) {
        if (!l.trim()) return
        var f = splitEsc(l)           // NAME:TYPE:DEVICE:TIMESTAMP
        var name = f[0], type = f[1] || "", dev = (f[2] || "").trim(), ts = parseInt(f[3]) || 0
        var active = dev !== "" && dev !== "--"
        if (type === "802-11-wireless") savedWifi[name] = { ts: ts }
        else if (type === "bluetooth") others.push({ kind: "bluetooth", ssid: name, signal: -1, secured: false, security: "", inUse: active, saved: true, enterprise: false, ts: ts })
        else if (type === "vpn" || type === "wireguard") others.push({ kind: "vpn", ssid: name, signal: -1, secured: false, security: "", inUse: active, saved: true, enterprise: false, ts: ts })
        else if (type === "802-3-ethernet") others.push({ kind: "ethernet", ssid: name, signal: -1, secured: false, security: "", inUse: active, saved: true, enterprise: false, ts: ts })
    })
    var best = {}
    parts[0].split("\n").forEach(function (l) {
        if (!l.trim()) return
        var f = splitEsc(l)
        if (f.length < 3) return
        var inUse = f[0].trim() === "*"
        var ssid = f[1]
        if (!ssid) return
        var sig = parseInt(f[2]) || 0
        var sec = (f[3] || "").trim()
        var secured = sec !== "" && sec !== "--"
        var cur = best[ssid]
        if (!cur || inUse || (!cur.inUse && sig > cur.signal)) {
            best[ssid] = { kind: "wifi", ssid: ssid, signal: sig, secured: secured, security: sec,
                           inUse: inUse || (cur ? cur.inUse : false), saved: !!savedWifi[ssid],
                           enterprise: sec.indexOf("802.1X") >= 0, ts: savedWifi[ssid] ? savedWifi[ssid].ts : 0 }
        }
    })
    var arr = Object.keys(best).map(function (k) { return best[k] }).concat(others)
    arr.forEach(function (n) { n.lastUsed = n.saved ? fmtAgo(n.ts) : "" })
    arr.sort(function (a, b) {
        if (a.inUse !== b.inUse) return a.inUse ? -1 : 1
        if (a.saved !== b.saved) return a.saved ? -1 : 1
        if (a.saved) return b.ts - a.ts
        return b.signal - a.signal
    })
    return arr
}

function parseNetDetails(out) {
    var d = { ip: "", ip6: "", gw: "", dns: [], hw: "", bssid: "", chan: "", freq: "", band: "", rate: "", signal: "", dbm: "", security: "", rows: [] }
    var iwTx = "", iwRx = "", iwFreq = "", iwSig = ""
    String(out).split("\n").forEach(function (l) {
        var t = l.trim()
        if (t.indexOf("iw_tx=") === 0) { iwTx = t.substring(6).trim(); return }
        if (t.indexOf("iw_rx=") === 0) { iwRx = t.substring(6).trim(); return }
        if (t.indexOf("iw_freq=") === 0) { iwFreq = t.substring(8).trim(); return }
        if (t.indexOf("iw_sig=") === 0) { iwSig = t.substring(7).trim(); return }
        var m = /^(IP4\.ADDRESS|IP6\.ADDRESS|IP4\.GATEWAY|IP4\.DNS|GENERAL\.HWADDR)(?:\[\d+\])?:(.*)$/.exec(t)
        if (m) {
            var v = m[2].replace(/\\:/g, ":").trim()
            if (!v || v === "--") return
            if (m[1] === "IP4.ADDRESS" && !d.ip) d.ip = v
            else if (m[1] === "IP6.ADDRESS" && !d.ip6) d.ip6 = v
            else if (m[1] === "IP4.GATEWAY") d.gw = v
            else if (m[1] === "IP4.DNS") d.dns.push(v)
            else if (m[1] === "GENERAL.HWADDR") d.hw = v
        } else if (l.indexOf("yes:") === 0) {
            var f = splitEsc(l)          // ACTIVE:SSID:BSSID:CHAN:FREQ:RATE:SIGNAL:SECURITY
            d.bssid = f[2] || ""
            d.chan = f[3] || ""
            d.freq = f[4] || ""
            d.rate = f[5] || ""
            d.signal = f[6] || ""
            d.security = f[7] || ""
        }
    })
    function fmtBitrate(s) {
        var m = /^(\d+(?:\.\d+)?)\s*(\S+)/.exec(s || "")
        if (!m) return { val: "", unit: "" }
        var val = m[1].replace(/\.0+$/, "")
        var unit = m[2].replace(/MBit\/s/i, "Mbit/s").replace(/GBit\/s/i, "Gbit/s").replace(/kBit\/s/i, "kbit/s")
        return { val: val, unit: unit }
    }
    var tx = fmtBitrate(iwTx), rx = fmtBitrate(iwRx)
    if (rx.val && tx.val) {
        if (rx.val === tx.val && rx.unit === tx.unit) d.rate = tx.val + " " + tx.unit
        else if (rx.unit === tx.unit) d.rate = "↓ " + rx.val + " · ↑ " + tx.val + " " + tx.unit
        else d.rate = "↓ " + rx.val + " " + rx.unit + " · ↑ " + tx.val + " " + tx.unit
    } else if (tx.val) {
        d.rate = tx.val + " " + tx.unit
    } else if (rx.val) {
        d.rate = rx.val + " " + rx.unit
    }

    var mhz = parseInt(iwFreq) || parseInt(d.freq) || 0
    if (mhz > 0) {
        d.band = mhz >= 5925 ? "6 GHz" : (mhz >= 4900 ? "5 GHz" : "2.4 GHz")
        d.freq = mhz + " MHz"
    }
    d.dbm = iwSig

    var freqLabel = ""
    if (d.band && d.freq) freqLabel = d.band + " (" + d.freq + (d.chan ? " · Kanal " + d.chan : "") + ")"
    else if (d.freq) freqLabel = d.freq + (d.chan ? " · Kanal " + d.chan : "")
    else if (d.chan) freqLabel = "Kanal " + d.chan

    var sigLabel = ""
    if (d.signal && d.dbm) sigLabel = "%" + d.signal + " (" + d.dbm + ")"
    else if (d.signal) sigLabel = "%" + d.signal
    else if (d.dbm) sigLabel = d.dbm

    function addRow(k, v) { if (v && String(v).trim() !== "") d.rows.push({ k: k, v: String(v).trim() }) }
    addRow("IPv4 adresi:", d.ip)
    addRow("IPv6 adresi:", d.ip6)
    addRow("Ağ geçidi:", d.gw)
    addRow("DNS:", d.dns.join(", "))
    addRow("Frekans:", freqLabel)
    addRow("Hız:", d.rate)
    addRow("Sinyal:", sigLabel)
    addRow("Güvenlik:", d.security)
    addRow("BSSID:", d.bssid)
    addRow("MAC adresi:", d.hw)
    return d
}

function _btLines(block) {
    var res = []
    block.split("\n").forEach(function (l) {
        var m = /^Device\s+([0-9A-Fa-f:]{17})\s*(.*)$/.exec(l.trim())
        if (m) res.push({ mac: m[1], name: m[2] || m[1] })
    })
    return res
}

function btTypeLabel(icon) {
    if (/headset|headphone|audio-card|speaker/.test(icon)) return "Ses aygıtı"
    if (/phone/.test(icon)) return "Telefon"
    if (/keyboard/.test(icon)) return "Klavye"
    if (/mouse|pointing/.test(icon)) return "Fare"
    if (/gaming|joystick|gamepad/.test(icon)) return "Oyun kumandası"
    if (/computer|laptop/.test(icon)) return "Bilgisayar"
    if (/watch|wearable/.test(icon)) return "Giyilebilir"
    return "Aygıt"
}

function parseBtDevices(out) {
    var s = String(out)
    var iP = s.indexOf("##paired"), iC = s.indexOf("##conn"), iA = s.indexOf("##all"), iI = s.indexOf("##info")
    var paired = _btLines(s.substring(iP + 8, iC))
    var conn = _btLines(s.substring(iC + 6, iA))
    var all = _btLines(s.substring(iA + 5, iI < 0 ? s.length : iI))
    var info = {}
    if (iI >= 0) s.substring(iI + 6).split("\n").forEach(function (l) {
        var m = /^bti=([0-9A-Fa-f:]{17})\|(.*)$/.exec(l.trim())
        if (!m) return
        var t = m[2]
        var ic = /Icon:\s*(\S+)/.exec(t), bt = /Battery Percentage:\s*0x[0-9a-fA-F]+\s*\((\d+)\)/.exec(t)
        info[m[1]] = { icon: ic ? ic[1] : "", paired: /Paired:\s*yes/.test(t), trusted: /Trusted:\s*yes/.test(t), battery: bt ? parseInt(bt[1]) : -1 }
    })
    var base = paired.length ? paired : all
    var connSet = {}
    conn.forEach(function (d) { connSet[d.mac] = true })
    var arr = base.map(function (d) {
        var i = info[d.mac] || { icon: "", paired: true, trusted: false, battery: -1 }
        return { mac: d.mac, name: d.name, connected: !!connSet[d.mac], icon: i.icon, type: btTypeLabel(i.icon),
                 paired: i.paired, trusted: i.trusted, battery: i.battery }
    })
    arr.sort(function (a, b) {
        if (a.connected !== b.connected) return a.connected ? -1 : 1
        return a.name.localeCompare(b.name)
    })
    return arr
}

function _gv(re, s) {
    var m = re.exec(s)
    if (!m) return ""
    var v = m[1] !== undefined && m[1] !== "" ? m[1] : (m[2] || "")
    return v.replace(/\\(.)/g, "$1")
}

function normalizeArtUrl(url) {
    if (!url) return ""
    var u = String(url).trim()
    // Java/Kotlin (ör. SimpMusic) tek eğik çizgili "file:/tmp/..." döndürür → Qt için "file:///tmp/..." yap
    if (/^file:\/(?!\/)/.test(u)) u = "file:///" + u.substring(6)
    return u
}

function parseMedia(meta) {
    var s = String(meta || "")
    var artist = _gv(/'xesam:artist':\s*<\[\s*(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")/, s)
    if (!artist) artist = _gv(/'xesam:albumArtist':\s*<\[\s*(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")/, s)
    if (!artist) artist = _gv(/'xesam:album':\s*<(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")>/, s)
    return {
        title: _gv(/'xesam:title':\s*<(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")>/, s),
        artist: artist,
        art: normalizeArtUrl(_gv(/'mpris:artUrl':\s*<(?:'([^']*)'|"([^"]*)")>/, s)),
        trackid: _gv(/'mpris:trackid':\s*<(?:objectpath\s+)?(?:'([^']*)'|"([^"]*)")>/, s),
        length: parseInt(_gv(/'mpris:length':\s*<(?:u?int64\s+)?(\d+)>/, s)) || 0
    }
}

function parseSinks(out) {
    var s = String(out)
    var m = parseKv(s.split("##short")[0])
    var def = m.def || ""
    var list = []
    try {
        var arr = JSON.parse(m.sinks)
        arr.forEach(function (x) {
            var props = x.properties || {}
            list.push({ name: x.name, desc: x.description || x.name,
                        icon: sinkKind(x.name, props), isDefault: x.name === def })
        })
    } catch (e) {
        var sh = s.split("##short")[1] || ""
        sh.split("\n").forEach(function (l) {
            var f = l.split("\t")
            if (f.length >= 2 && f[1]) list.push({ name: f[1], desc: f[1], icon: sinkKind(f[1], {}), isDefault: f[1] === def })
        })
    }
    return { def: def, list: list }
}

function sinkKind(name, props) {
    var n = (name + " " + (props["device.form_factor"] || "") + " " + (props["device.api"] || "")).toLowerCase()
    if (n.indexOf("headphone") >= 0 || n.indexOf("headset") >= 0 || n.indexOf("bluez") >= 0) return "headphones"
    if (n.indexOf("hdmi") >= 0 || n.indexOf("displayport") >= 0) return "display"
    return "speaker"
}

function sinkIcons(kind) {
    if (kind === "headphones") return ["audio-headphones", "audio-headset", "audio-speakers"]
    if (kind === "display") return ["video-display", "video-television", "audio-speakers"]
    return ["audio-speakers", "audio-card", "audio-volume-high"]
}

function wifiLevel(sig) { return sig < 0 ? 0 : (sig <= 10 ? 0 : sig <= 30 ? 20 : sig <= 50 ? 40 : sig <= 70 ? 60 : sig <= 90 ? 80 : 100) }

function wifiIcons(on, connected, sig, eth) {
    if (!on && eth) return ["network-wired-activated", "network-wired"]
    if (!on) return ["network-wireless-off", "network-wireless-disconnected", "network-wireless-offline", "network-wireless"]
    if (!connected) {
        if (eth) return ["network-wired-activated", "network-wired"]
        return ["network-wireless-disconnected", "network-wireless-offline", "network-wireless-0", "network-wireless"]
    }
    var l = wifiLevel(sig)
    return ["network-wireless-connected-" + l, "network-wireless-" + l, "network-wireless-connected", "network-wireless"]
}

function volIcons(vol, muted) {
    var n = (muted || vol <= 0.001) ? "muted" : (vol < 0.34 ? "low" : (vol < 0.67 ? "medium" : "high"))
    return ["audio-volume-" + n, "audio-volume-" + n + "-symbolic", "audio-speakers-symbolic", "audio-speakers"]
}

function batIcons(pct, charging) {
    var p = Math.max(0, Math.min(100, pct))
    var l = String(Math.round(p / 10) * 10)
    while (l.length < 3) l = "0" + l
    var base = "battery-" + l
    return charging ? [base + "-charging", "battery-100-charging", base, "battery-100", "battery"] : [base, "battery-100", "battery"]
}

function fmtMinutes(min) {
    if (!isFinite(min) || min <= 0) return ""
    var h = Math.floor(min / 60), m = Math.round(min % 60)
    if (m === 60) { h++; m = 0 }
    return h > 0 ? h + " sa " + m + " dk" : m + " dk"
}

function batteryEstimate(state, e, f, p) {
    e = parseFloat(e); f = parseFloat(f); p = parseFloat(p)
    if (!(p > 0) || !(e >= 0)) return 0
    if (state === "Discharging") return e / p * 60
    if (state === "Charging" && f > 0) return Math.max(0, f - e) / p * 60
    return 0
}

function fmtTimeUs(us) {
    var s = Math.max(0, Math.floor(us / 1000000))
    var m = Math.floor(s / 60), r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
}

function titleFromUrl(url) {
    if (!url || url.indexOf("file://") !== 0) return ""
    var seg = url.substring(url.lastIndexOf("/") + 1)
    try { return decodeURIComponent(seg) } catch (e) { return seg }
}

function _fillPlayer(p, s) {
    var md = parseMedia(s)
    p.status = _gv(/'PlaybackStatus':\s*<(?:'([^']*)'|"([^"]*)")>/, s)
    p.title = md.title
    p.artist = md.artist
    p.art = md.art
    p.length = md.length
    p.trackid = md.trackid
    p.url = _gv(/'xesam:url':\s*<(?:'([^']*)'|"([^"]*)")>/, s)
    if (!p.title && p.url) p.title = titleFromUrl(p.url)
    p.pos = parseInt(_gv(/'Position':\s*<(?:u?int64\s+)?(\d+)>/, s)) || 0
    p.shuffle = /'Shuffle':\s*<true>/.test(s)
    p.loop = _gv(/'LoopStatus':\s*<(?:'([^']*)'|"([^"]*)")>/, s) || "None"
    p.canSeek = !/'CanSeek':\s*<false>/.test(s)
}

function _mergeMeta(p, s) {
    var md = parseMedia(s)
    if (md.title) p.title = md.title
    if (md.artist) p.artist = md.artist
    if (md.art) p.art = md.art
    if (md.length > 0) p.length = md.length
    if (md.trackid) p.trackid = md.trackid
    var u = _gv(/'xesam:url':\s*<(?:'([^']*)'|"([^"]*)")>/, s)
    if (u) p.url = u
    if (!p.title && p.url) p.title = titleFromUrl(p.url)
}

function parsePlayers(out) {
    var players = [], cur = null
    String(out).split("\n").forEach(function (l) {
        if (l.indexOf("mpl=") === 0) { cur = { name: l.substring(4).trim(), identity: "", desktop: "", status: "", title: "", artist: "", art: "", length: 0, trackid: "", url: "", pos: 0, shuffle: false, loop: "None", canSeek: true }; players.push(cur) }
        else if (cur && l.indexOf("mpp=") === 0) _fillPlayer(cur, l.substring(4))
        else if (cur && l.indexOf("mpm=") === 0) _mergeMeta(cur, l.substring(4))
        else if (cur && l.indexOf("mppos=") === 0) {
            var pm = /(?:u?int64\s+)?(\d+)/.exec(l.substring(6))
            if (pm) { var pv = parseInt(pm[1]) || 0; if (pv > 0 || cur.pos === 0) cur.pos = pv }
        }
        else if (cur && l.indexOf("mpi=") === 0) {
            var s = l.substring(4)
            cur.identity = _gv(/'Identity':\s*<(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)")>/, s)
            cur.desktop = _gv(/'DesktopEntry':\s*<(?:'([^']*)'|"([^"]*)")>/, s)
        }
    })
    return dedupePlayers(players)
}

function _pct(x) {
    var v = x && x.volume ? x.volume : null
    if (!v) return 0
    var k = Object.keys(v)[0]
    return k ? (parseInt(String(v[k].value_percent)) || 0) / 100 : 0
}

function _devInfo(x) {
    var ap = null
    ;(x.ports || []).forEach(function (p) { if (p.name === x.active_port) ap = p })
    var label = (ap && ap.description) ? ap.description : (x.description || x.name)
    return { unavailable: !!ap && String(ap.availability || "") === "not available", label: label }
}

function parseAudio(out) {
    var m = parseKv(String(out).split("##short")[0])
    var res = { def: m.def || "", defsrc: m.defsrc || "", sinks: [], sources: [], inputs: [] }
    function arr(k) { try { return JSON.parse(m[k]) || [] } catch (e) { return [] } }
    var cards = arr("cards").map(function (c) {
        var pr = c.properties || {}
        var profs = []
        Object.keys(c.profiles || {}).forEach(function (k) {
            var pf = c.profiles[k]
            if (k === "off" || pf.available === false) return
            profs.push({ name: k, desc: pf.description || k, active: k === c.active_profile })
        })
        return { index: c.index, name: c.name, alsa: pr["alsa.card"] || pr["api.alsa.card"] || "", profiles: profs }
    })
    function cardFor(x) {
        var pr = x.properties || {}
        var alsa = pr["alsa.card"] || pr["api.alsa.card"] || ""
        for (var i = 0; i < cards.length; i++) {
            if (x.card !== undefined && x.card !== null && cards[i].index === x.card) return cards[i]
            if (alsa !== "" && cards[i].alsa === alsa) return cards[i]
        }
        return null
    }
    arr("sinks").forEach(function (x) {
        var di = _devInfo(x), c = cardFor(x)
        if (di.unavailable && x.name !== res.def) return
        res.sinks.push({ name: x.name, desc: x.description || x.name, label: di.label, icon: sinkKind(x.name, x.properties || {}),
                         vol: _pct(x), mute: !!x.mute, isDefault: x.name === res.def,
                         card: c ? c.name : "", profiles: c ? c.profiles : [] })
    })
    arr("sources").forEach(function (x) {
        if (String(x.name).indexOf(".monitor") >= 0) return
        var di = _devInfo(x), c = cardFor(x)
        if (di.unavailable && x.name !== res.defsrc) return
        res.sources.push({ name: x.name, desc: x.description || x.name, label: di.label, vol: _pct(x), mute: !!x.mute,
                           isDefault: x.name === res.defsrc, card: c ? c.name : "", profiles: c ? c.profiles : [] })
    })
    arr("inputs").forEach(function (x) {
        var pr = x.properties || {}
        res.inputs.push({ index: x.index, name: pr["application.name"] || pr["media.name"] || "Uygulama", icon: pr["application.icon_name"] || "",
                          vol: _pct(x), mute: !!x.mute })
    })
    return res
}

function parseDisplays(out) {
    var res = { displays: [], kb: null }
    String(out).split("\n").forEach(function (l) {
        var m = /^disp=([^|]*)\|([^|]*)\|(\d*)\|(\d*)$/.exec(l.trim())
        if (m && m[3] !== "" && m[4] !== "") res.displays.push({ id: m[1], label: m[2] || m[1], value: parseInt(m[3]), max: Math.max(1, parseInt(m[4])) })
        var k = /^kb=(\d+)\|(\d+)$/.exec(l.trim())
        if (k && parseInt(k[2]) > 0) res.kb = { value: parseInt(k[1]), max: parseInt(k[2]) }
    })
    return res
}

function dedupePlayers(list) {
    var hasPbi = list.some(function (p) { return /plasma-browser-integration/i.test(p.name) })
    if (!hasPbi) return list
    return list.filter(function (p) {
        return /plasma-browser-integration/i.test(p.name) || !/[.](chromium|chrome|brave|firefox|vivaldi|opera|edge)/i.test(p.name)
    })
}

function parseKdc(out) {
    var res = { present: false, devices: [] }
    String(out).split("\n").forEach(function (l) {
        if (l.indexOf("kdc_present=1") === 0) res.present = true
        var m = /^kdc=([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)(?:\|(.*))?$/.exec(l.trim())
        if (m) res.devices.push({ id: m[1], name: m[2], reachable: m[3] === "true", paired: m[4] === "true", type: m[5] || "smartphone",
                                  charge: (m[6] !== "" && parseInt(m[6]) >= 0) ? parseInt(m[6]) : -1, charging: m[7] === "true",
                                  plugins: m[8] ? m[8].split(",").filter(function (x) { return x !== "" }) : [] })
    })
    res.devices.sort(function (a, b) {
        if (a.reachable !== b.reachable) return a.reachable ? -1 : 1
        return a.name.localeCompare(b.name)
    })
    return res
}

function kdcIcons(type) {
    if (type === "tablet") return ["tablet", "smartphone", "computer"]
    if (type === "laptop") return ["computer-laptop", "laptop", "computer"]
    if (type === "desktop") return ["computer", "video-display", "computer-laptop"]
    if (type === "tv") return ["video-television", "tv", "computer"]
    return ["smartphone", "phone", "kdeconnect"]
}

function parseExtraBatteries(out) {
    var list = []
    var kindLabels = {
        mouse: "Kablosuz Fare", keyboard: "Kablosuz Klavye", headset: "Kulaklık",
        headphones: "Kulaklık", gaming: "Oyun Kumandası", phone: "Telefon",
        tablet: "Tablet", pen: "Kalem", media: "Medya Aygıtı", ups: "UPS", battery: "Harici Pil"
    }
    var stateLabels = {
        "charging": "Şarj oluyor", "fully-charged": "Dolu", "discharging": "Pil kullanılıyor",
        "pending-charge": "Şarj bekleniyor", "pending-discharge": "Beklemede", "empty": "Boş"
    }
    var lvlPct = { full: 100, high: 80, normal: 50, low: 20, critical: 5 }
    String(out || "").split("\n").forEach(function (l) {
        var m = /^upb=([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)\|([^|]*)\|(.*)$/.exec(l.trim())
        if (!m) return
        var kind = (m[1] || "battery").toLowerCase()
        var vnd = (m[2] || "").trim(), mdl = (m[3] || "").trim()
        var name = mdl
        if (!name) name = vnd ? (vnd + " " + (kindLabels[kind] || "Aygıt")) : (kindLabels[kind] || "Bağlı Aygıt")
        else if (vnd && name.toLowerCase().indexOf(vnd.toLowerCase()) < 0) name = vnd + " " + name
        var st = (m[4] || "").toLowerCase()
        var pct = m[5] !== "" ? parseInt(m[5]) : (lvlPct[(m[6] || "").toLowerCase()] !== undefined ? lvlPct[(m[6] || "").toLowerCase()] : -1)
        if (isNaN(pct) || pct < 0) return
        var charging = (st === "charging" || st === "fully-charged")
        list.push({
            kind: kind, name: name, state: st, stateLabel: stateLabels[st] || "Bağlı",
            pct: Math.max(0, Math.min(100, pct)), charging: charging, icon: (m[7] || "").trim()
        })
    })
    return list
}

function upowerIcons(kind, pct, charging) {
    if (kind === "mouse") return ["input-mouse", "mouse", "battery"]
    if (kind === "keyboard") return ["input-keyboard", "keyboard", "battery"]
    if (kind === "headset" || kind === "headphones") return ["audio-headphones", "audio-headset", "battery"]
    if (kind === "gaming") return ["input-gaming", "input-gamepad", "battery"]
    if (kind === "phone") return ["smartphone", "phone", "battery"]
    if (kind === "tablet" || kind === "pen") return ["input-tablet", "tablet", "battery"]
    return batIcons(pct, charging)
}

function bracketPattern(p) {
    p = String(p || "")
    return (p.length > 1 && /[A-Za-z0-9]/.test(p.charAt(0))) ? "[" + p.charAt(0) + "]" + p.substring(1) : p
}
