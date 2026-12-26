#!/usr/bin/env bash
# Kontrol İstasyonu v3 — eski sürümü kaldırıp temiz kurar (sudo gerekmez).
set -e
D="$(cd "$(dirname "$0")" && pwd)/org.sirius.kontrolistasyonu"
kpackagetool6 -t Plasma/Applet -u "$D" >/dev/null 2>&1 || {
    kpackagetool6 -t Plasma/Applet -r org.sirius.kontrolistasyonu >/dev/null 2>&1 || true
    rm -rf "$HOME/.local/share/plasma/plasmoids/org.sirius.kontrolistasyonu"
    kpackagetool6 -t Plasma/Applet -i "$D"
}
VER=$(grep -o '"Version"[[:space:]]*:[[:space:]]*"[^"]*"' "$D/metadata.json" 2>/dev/null | head -1 | cut -d'"' -f4)
echo "Kuruldu (v${VER:-son sürüm}). Plasma yenileniyor..."

if systemctl --user is-active --quiet plasma-plasmashell 2>/dev/null; then
    systemctl --user restart plasma-plasmashell
else
    kquitapp6 plasmashell >/dev/null 2>&1 || true
    sleep 1
    nohup plasmashell --no-respawn >/dev/null 2>&1 </dev/null &
fi
echo "Widget zaten panelde/masaüstündeyse kaldırıp yeniden ekle: Pano Öğesi Ekle → 'Kontrol İstasyonu'"
