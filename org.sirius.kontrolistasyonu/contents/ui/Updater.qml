import QtQuick
import org.kde.plasma.plasma5support as P5Support

// GitHub Releases üzerinden sürüm denetimi, otomatik güncelleme ve eski sürüme geri dönüş yöneticisi
Item {
    id: up
    visible: false

    property string repo: "SIRIUS-B1T3/kglasscontrol"
    property string currentVersion: "3.41"
    property bool createBackup: false
    property string backupDir: "~/.local/share/kglasscontrol/backups"
    property string backupsTotalSize: ""
    property var configStore: null
    property bool checking: false
    property bool installing: false
    property bool needsRestart: false
    property real lastCheckAt: 0
    property string statusText: ""
    property string errorText: ""
    property var releases: []
    property var localBackups: []
    property var latestRelease: null
    property bool updateAvailable: false
    property bool _autoInstallPending: false

    function shq(s) { return "'" + String(s || "").replace(/'/g, "'\\''") + "'" }

    // Semver karşılaştırma: a > b → 1, a < b → -1, eşit → 0
    function compareVersions(a, b) {
        function parse(v) {
            var clean = String(v || "").trim().replace(/^[vV]/, "")
            var parts = clean.split("-")
            var nums = parts[0].split(".").map(function (x) { var n = parseInt(x, 10); return isNaN(n) ? 0 : n })
            return { nums: nums, pre: parts.length > 1 ? parts[1] : "" }
        }
        var pa = parse(a), pb = parse(b)
        var len = Math.max(pa.nums.length, pb.nums.length)
        for (var i = 0; i < len; i++) {
            var na = i < pa.nums.length ? pa.nums[i] : 0
            var nb = i < pb.nums.length ? pb.nums[i] : 0
            if (na !== nb) return na > nb ? 1 : -1
        }
        if (pa.pre === "" && pb.pre !== "") return 1
        if (pa.pre !== "" && pb.pre === "") return -1
        return pa.pre === pb.pre ? 0 : (pa.pre > pb.pre ? 1 : -1)
    }

    property var callbacks: ({})
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            exec.disconnectSource(sourceName)
            var cb = up.callbacks[sourceName]
            if (cb) {
                delete up.callbacks[sourceName]
                cb(data["stdout"] || "", data["stderr"] || "", data["exit code"] || 0)
            }
        }
    }
    function run(cmd, cb) {
        if (cb) callbacks[cmd] = cb
        exec.connectSource(cmd)
    }

    function refreshVersion(doneCb) {
        var cmd = "grep -o '\"Version\"[[:space:]]*:[[:space:]]*\"[^\"]*\"' \"$HOME/.local/share/plasma/plasmoids/org.sirius.kontrolistasyonu/metadata.json\" 2>/dev/null | head -1 | cut -d'\"' -f4"
        run(cmd, function (out) {
            var v = (out || "").trim()
            if (v !== "") currentVersion = v
            if (doneCb) doneCb(currentVersion)
        })
    }

    function refreshBackups() {
        var cmd = "B=\"$HOME/.local/share/kglasscontrol/backups\"; "
                + "if [ -d \"$B\" ]; then "
                + "echo \"##total=$(du -sh \"$B\" 2>/dev/null | awk '{print $1}')\"; "
                + "for d in \"$B\"/*/; do [ -d \"$d\" ] || continue; "
                + "n=$(basename \"$d\"); s=$(du -sh \"$d\" 2>/dev/null | awk '{print $1}'); "
                + "echo \"$n|$s\"; done | sort -Vr; fi"
        run(cmd, function (out) {
            var arr = []
            var tot = ""
            var lines = out.trim().split("\n")
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim()
                if (l.indexOf("##total=") === 0) { tot = l.substring(8).trim(); continue }
                if (l !== "") {
                    var p = l.split("|")
                    arr.push({ version: p[0], size: p.length > 1 ? p[1] : "" })
                }
            }
            backupsTotalSize = arr.length > 0 ? tot : ""
            localBackups = arr
        })
    }

    function deleteBackup(ver) {
        if (!ver || installing) return
        var safeVer = String(ver).replace(/[^A-Za-z0-9._-]/g, "_")
        if (!safeVer || safeVer === "." || safeVer === "..") return
        run("rm -rf \"$HOME/.local/share/kglasscontrol/backups/" + safeVer + "\" && echo OK", function () {
            statusText = "v" + ver + " yedeği silindi."
            refreshBackups()
        })
    }

    function deleteAllBackups() {
        if (installing) return
        run("rm -rf \"$HOME/.local/share/kglasscontrol/backups\" && echo OK", function () {
            statusText = "Tüm yerel yedekler silindi."
            refreshBackups()
        })
    }

    function openBackupDir() {
        run("mkdir -p \"$HOME/.local/share/kglasscontrol/backups\" && nohup setsid xdg-open \"$HOME/.local/share/kglasscontrol/backups\" >/dev/null 2>&1 &")
    }

    function restartPlasma(preMsg, doneMsg) {
        var warnBody = preMsg || "Güncelleme uygulanması için KDE Plasma 3 saniye içinde yeniden başlatılacak…"
        var okBody = doneMsg || ("Kontrol İstasyonu (v" + currentVersion + ") başarıyla güncellendi ve Plasma yenilendi!")
        var helper = [
            "#!/usr/bin/env bash",
            "send_notif() {",
            "  local icon=\"$1\" title=\"$2\" body=\"$3\"",
            "  if command -v notify-send >/dev/null 2>&1; then",
            "    notify-send -a 'Kontrol İstasyonu' -i \"$icon\" \"$title\" \"$body\" >/dev/null 2>&1 || true",
            "  else",
            "    gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications "
                + "--method org.freedesktop.Notifications.Notify 'Kontrol İstasyonu' 0 \"$icon\" \"$title\" \"$body\" '[]' '{}' 5000 >/dev/null 2>&1 || true",
            "  fi",
            "}",
            "send_notif 'system-software-update' 'Plasma Yeniden Başlatılıyor' " + shq(warnBody),
            "sleep 3",
            "if systemctl --user is-active --quiet plasma-plasmashell 2>/dev/null; then",
            "  systemctl --user restart plasma-plasmashell",
            "else",
            "  kquitapp6 plasmashell >/dev/null 2>&1 || killall plasmashell >/dev/null 2>&1 || true",
            "  sleep 1",
            "  nohup plasmashell --no-respawn >/dev/null 2>&1 </dev/null &",
            "fi",
            "for _i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do",
            "  if gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus "
                + "--method org.freedesktop.DBus.NameHasOwner org.freedesktop.Notifications 2>/dev/null | grep -q true; then",
            "    sleep 1.5",
            "    break",
            "  fi",
            "  sleep 1",
            "done",
            "send_notif 'emblem-default' 'Güncelleme Başarılı' " + shq(okBody),
            "rm -f \"$0\""
        ].join("\n") + "\n"
        var launch = "printf '%s' " + shq(helper) + " > /tmp/kglasscontrol-restart.sh && chmod +x /tmp/kglasscontrol-restart.sh && "
                   + "(systemd-run --user --no-block --collect /usr/bin/bash /tmp/kglasscontrol-restart.sh </dev/null >/dev/null 2>&1 || "
                   + "setsid -f /usr/bin/bash /tmp/kglasscontrol-restart.sh </dev/null >/dev/null 2>&1)"
        run(launch)
    }

    function _decodeXml(s) {
        return String(s || "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&apos;/g, "'")
            .replace(/&amp;/g, "&")
    }

    function _parseAtomReleases(xml, cleanRepo) {
        var list = []
        var entryRe = /<entry>([\s\S]*?)<\/entry>/g
        var m
        while ((m = entryRe.exec(xml)) !== null) {
            var block = m[1]
            var lm = /href="[^"]*\/releases\/tag\/([^"]+)"/.exec(block)
            var tm = /<title[^>]*>([\s\S]*?)<\/title>/.exec(block)
            var um = /<updated>([^<]+)<\/updated>/.exec(block)
            var cm = /<content[^>]*>([\s\S]*?)<\/content>/.exec(block)
            var tag = lm ? decodeURIComponent(lm[1]) : (tm ? _decodeXml(tm[1]).trim() : "")
            if (!tag) continue
            var ver = tag.replace(/^[vV]/, "")
            var name = tm ? _decodeXml(tm[1]).trim() : tag
            var body = ""
            if (cm) {
                body = _decodeXml(cm[1])
                    .replace(/<li[^>]*>/gi, "• ")
                    .replace(/<\/(li|p|div|h[1-6])>/gi, "\n")
                    .replace(/<br\s*\/?>/gi, "\n")
                    .replace(/<[^>]+>/g, "")
                    .replace(/\n{2,}/g, "\n")
                    .trim()
            }
            list.push({
                tag: tag,
                version: ver,
                name: name,
                body: body,
                publishedAt: um ? um[1].slice(0, 10) : "",
                downloadUrl: "https://github.com/" + cleanRepo + "/releases/download/" + encodeURIComponent(tag) + "/org.sirius.kontrolistasyonu.plasmoid",
                isZip: true,
                prerelease: false
            })
        }
        return list
    }

    function checkUpdates(autoInstall) {
        if (checking || installing) return
        var cleanRepo = String(repo || "").trim().replace(/^https?:\/\/github\.com\//, "").replace(/\/+$/, "")
        if (!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(cleanRepo)) {
            errorText = "Geçersiz GitHub deposu: " + repo
            return
        }
        checking = true
        errorText = ""
        statusText = "GitHub sürümleri denetleniyor…"
        _autoInstallPending = !!autoInstall
        lastCheckAt = Date.now()

        refreshVersion(function () {
            var apiUrl = "https://api.github.com/repos/" + cleanRepo + "/releases?per_page=20"
            var atomUrl = "https://github.com/" + cleanRepo + "/releases.atom"
            var script = [
                "BODY=$(curl -sS --connect-timeout 8 --max-time 15 -H 'Accept: application/vnd.github+json' -H 'User-Agent: kglasscontrol' -w '\\n##HTTP=%{http_code}' " + shq(apiUrl) + " 2>/dev/null || true)",
                "CODE=$(printf '%s\\n' \"$BODY\" | tail -n 1 | sed 's/^##HTTP=//')",
                "if [ \"$CODE\" = '200' ]; then",
                "  echo '##FMT=json'",
                "  printf '%s\\n' \"$BODY\" | sed '$d'",
                "else",
                "  ATOM=$(curl -fsSL --connect-timeout 8 --max-time 15 -H 'User-Agent: kglasscontrol' " + shq(atomUrl) + " 2>/dev/null || true)",
                "  if [ -n \"$ATOM\" ]; then",
                "    echo '##FMT=atom'",
                "    printf '%s\\n' \"$ATOM\"",
                "  else",
                "    exit 1",
                "  fi",
                "fi"
            ].join("\n")
            run("bash -c " + shq(script), function (out, err, code) {
                checking = false
                if (code !== 0 || !out.trim()) {
                    errorText = "Sürümler alınamadı (ağ hatası veya henüz release yayınlanmamış)."
                    statusText = ""
                    return
                }
                try {
                    var list = []
                    if (out.indexOf("##FMT=atom") === 0) {
                        list = _parseAtomReleases(out.substring(out.indexOf("\n") + 1), cleanRepo)
                    } else {
                        var jsonPart = out.indexOf("##FMT=json") === 0 ? out.substring(out.indexOf("\n") + 1) : out
                        var raw = JSON.parse(jsonPart)
                        if (!Array.isArray(raw)) {
                            errorText = (raw && raw.message) ? raw.message : "Beklenmeyen API yanıtı."
                            statusText = ""
                            return
                        }
                        for (var i = 0; i < raw.length; i++) {
                            var r = raw[i]
                            if (r.draft) continue
                            var dl = r.tarball_url || ""
                            var isZip = false
                            if (Array.isArray(r.assets)) {
                                for (var j = 0; j < r.assets.length; j++) {
                                    var a = r.assets[j]
                                    if (/\.(plasmoid|zip)$/i.test(a.name || "")) {
                                        dl = a.browser_download_url
                                        isZip = true
                                        break
                                    }
                                }
                            }
                            var tag = r.tag_name || ""
                            var ver = tag.replace(/^[vV]/, "")
                            list.push({
                                tag: tag,
                                version: ver,
                                name: r.name || tag,
                                body: (r.body || "").trim(),
                                publishedAt: (r.published_at || "").slice(0, 10),
                                downloadUrl: dl,
                                isZip: isZip,
                                prerelease: !!r.prerelease
                            })
                        }
                    }
                    releases = list
                    var latest = null
                    for (var k = 0; k < list.length; k++) {
                        if (!list[k].prerelease) { latest = list[k]; break }
                    }
                    if (!latest && list.length > 0) latest = list[0]
                    latestRelease = latest
                    updateAvailable = latest !== null && compareVersions(latest.version, currentVersion) > 0
                    if (list.length === 0) {
                        statusText = "Bu depoda henüz yayınlanmış sürüm (release) yok."
                    } else if (updateAvailable) {
                        statusText = "Yeni sürüm mevcut: " + latest.tag
                        if (_autoInstallPending) {
                            _autoInstallPending = false
                            installRelease(latest)
                        }
                    } else {
                        statusText = "Güncelsiniz (v" + currentVersion + ")."
                    }
                } catch (e) {
                    errorText = "Sürüm listesi çözümlenemedi."
                    statusText = ""
                }
            })
        })
    }

    function installRelease(rel) {
        if (!rel || !rel.downloadUrl || installing) return
        if (configStore && configStore.saveNow) configStore.saveNow()
        installing = true
        needsRestart = false
        errorText = ""
        statusText = rel.tag + " indiriliyor ve kuruluyor…"

        var curVer = String(currentVersion || "backup").replace(/[^A-Za-z0-9._-]/g, "_")
        var script = [
            "set -e",
            "CUR=\"$HOME/.local/share/plasma/plasmoids/org.sirius.kontrolistasyonu\"",
            createBackup
                ? ("BROOT=\"$HOME/.local/share/kglasscontrol/backups\"; BDIR=\"$BROOT/" + curVer + "\"; "
                   + "if [ -d \"$CUR\" ] && [ ! -d \"$BDIR\" ]; then mkdir -p \"$BDIR\"; cp -a \"$CUR/.\" \"$BDIR/\"; fi; "
                   + "ls -1 \"$BROOT\" 2>/dev/null | sort -Vr | tail -n +4 | while read -r old; do [ -n \"$old\" ] && rm -rf \"$BROOT/$old\"; done")
                : ":",
            "TMP=$(mktemp -d)",
            "trap 'rm -rf \"$TMP\"' EXIT",
            "ARCH=\"$TMP/pkg\"",
            "curl -fsSL --connect-timeout 10 --max-time 60 -L " + shq(rel.downloadUrl) + " -o \"$ARCH\"",
            rel.isZip ? "mkdir -p \"$TMP/src\" && unzip -q \"$ARCH\" -d \"$TMP/src\"" : "mkdir -p \"$TMP/src\" && tar -xzf \"$ARCH\" -C \"$TMP/src\"",
            "META=$(find \"$TMP/src\" -maxdepth 4 -name metadata.json -exec grep -l 'org.sirius.kontrolistasyonu' {} + | head -1)",
            "if [ -z \"$META\" ]; then echo 'NO_META' >&2; exit 2; fi",
            "PKG=$(dirname \"$META\")",
            "kpackagetool6 -t Plasma/Applet -u \"$PKG\" >/dev/null 2>&1 || { kpackagetool6 -t Plasma/Applet -r org.sirius.kontrolistasyonu >/dev/null 2>&1 || true; rm -rf \"$CUR\"; kpackagetool6 -t Plasma/Applet -i \"$PKG\"; }",
            "echo 'UPDATE_OK'"
        ].join("\n")

        run("bash -c " + shq(script), function (out, err, code) {
            installing = false
            refreshBackups()
            if (code === 0 && out.indexOf("UPDATE_OK") >= 0) {
                currentVersion = rel.version
                statusText = rel.tag + " kuruldu! Plasma 3 saniye içinde yeniden başlatılacak…"
                updateAvailable = false
                needsRestart = true
                restartPlasma(
                    rel.tag + " kuruldu. Değişikliklerin geçerli olması için KDE Plasma 3 saniye içinde yeniden başlatılacak…",
                    "Kontrol İstasyonu " + rel.tag + " başarıyla kuruldu ve Plasma yenilendi!"
                )
            } else {
                errorText = "Kurulum başarısız: " + (err.trim() || ("hata kodu " + code))
                statusText = ""
            }
        })
    }

    function restoreBackup(ver) {
        if (!ver || installing) return
        if (configStore && configStore.saveNow) configStore.saveNow()
        installing = true
        needsRestart = false
        errorText = ""
        statusText = "v" + ver + " yedeği geri yükleniyor…"

        var safeVer = String(ver).replace(/[^A-Za-z0-9._-]/g, "_")
        var script = [
            "set -e",
            "SRC=\"$HOME/.local/share/kglasscontrol/backups/" + safeVer + "\"",
            "CUR=\"$HOME/.local/share/plasma/plasmoids/org.sirius.kontrolistasyonu\"",
            "if [ ! -f \"$SRC/metadata.json\" ]; then echo 'NO_BACKUP' >&2; exit 2; fi",
            "kpackagetool6 -t Plasma/Applet -u \"$SRC\" >/dev/null 2>&1 || { kpackagetool6 -t Plasma/Applet -r org.sirius.kontrolistasyonu >/dev/null 2>&1 || true; rm -rf \"$CUR\"; kpackagetool6 -t Plasma/Applet -i \"$SRC\"; }",
            "echo 'RESTORE_OK'"
        ].join("\n")

        run("bash -c " + shq(script), function (out, err, code) {
            installing = false
            if (code === 0 && out.indexOf("RESTORE_OK") >= 0) {
                currentVersion = ver
                statusText = "v" + ver + " geri yüklendi! Plasma 3 saniye içinde yeniden başlatılacak…"
                needsRestart = true
                restartPlasma(
                    "v" + ver + " yedeği geri yüklendi. KDE Plasma 3 saniye içinde yeniden başlatılacak…",
                    "Kontrol İstasyonu v" + ver + " sürümüne başarıyla geri döndürüldü!"
                )
            } else {
                errorText = "Geri yükleme başarısız: " + (err.trim() || ("hata kodu " + code))
                statusText = ""
            }
        })
    }

    Component.onCompleted: {
        refreshVersion()
        refreshBackups()
    }
}
