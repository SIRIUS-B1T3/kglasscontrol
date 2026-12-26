#!/usr/bin/env bash
# Kontrol İstasyonu v3 — eski sürümü kaldırıp temiz kurar (sudo gerekmez).
D="$(cd "$(dirname "$0")" && pwd)/org.sirius.kontrolistasyonu"
kpackagetool6 -t Plasma/Applet -r org.sirius.kontrolistasyonu >/dev/null 2>&1
rm -rf "$HOME/.local/share/plasma/plasmoids/org.sirius.kontrolistasyonu"
kpackagetool6 -t Plasma/Applet -i "$D" && echo "Kuruldu (v3.9). Plasma'yı yeniden başlatıyorum..."
kquitapp6 plasmashell >/dev/null 2>&1; sleep 1; (kstart plasmashell >/dev/null 2>&1 &)
echo "Widget zaten panelde/masaüstündeyse kaldırıp yeniden ekle: Pano Öğesi Ekle → 'Kontrol İstasyonu'"
