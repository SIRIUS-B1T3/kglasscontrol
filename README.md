# Kontrol İstasyonu v2 (KDE Plasma 6)

Ek paket gerektirmez: nmcli (NetworkManager), bluetoothctl (bluez), pactl (libpulse), gdbus (glib), kreadconfig6/kwriteconfig6 (KDE).
Eksik bir araç sadece ilgili özelliği devre dışı bırakır.

- İkonlar sistem ikon temasından çekilir (aday listesinden temada olan ilki kullanılır).
- Varsayılan düzen "Modern": bulanık kapaklı medya bandı (ileri sarma), bölünmüş hap karolar, kaydırıcı kartı, CPU/RAM şeridi, alt kullanıcı çubuğu.
- Wi-Fi, Bluetooth, Ses, Ekran, Pil/Güç için alt sayfalar (karodaki ok işareti veya sağ tık).
- Avatar ve ad sistemden okunur; avatar → Kullanıcılar ayarı, pil → Pil ve Güç sayfası.
- Yapılandırma: düzen (3), karo şekli (4), köşe yuvarlaklığı, kart yoğunluğu, cam efekti, arka plan stili, animasyon hızı, karo seçimi, panel simgeleri, tema şemaları.

## Kurulum

**Tek komutla kurulum (önerilen):**
```bash
bash -c 'T=$(mktemp -d); trap "rm -rf $T" EXIT; curl -fsSL https://github.com/SIRIUS-B1T3/kglasscontrol/archive/refs/heads/feat/auto-update-and-ui-polish.tar.gz | tar -xz -C "$T" && bash "$T"/kglasscontrol-*/install.sh'
```

*(Repo içinde `main` dalı açıldığında `feat/auto-update-and-ui-polish` yerine `main` kullanılabilir.)*

**Yerel klasörden kurulum:** `bash install.sh` (eski sürümü kaldırıp temiz kurar, plasmashell yeniden başlar)

## v3.2
- Medya: tüm MPRIS oynatıcıları (VLC, Chrome, Spotify…) listelenir; banda tıklayınca Plasma tarzı Medya sayfası (oynatıcı sekmeleri, büyük kapak, ileri sarma, karıştır/tekrarla). Başlık yoksa dosya adı gösterilir.
- Ses: Aygıtlar/Uygulamalar sekmeleri, mikrofon, azami sesi yükselt. Bluetooth: cihaz türü/pil/ayrıntılar. Ekran: çoklu ekran + klavye aydınlatması.
- Arka plan: "Cam" modu (duvar kâğıdı bulanık). Özel komut karoları, özel panel simgesi.

## v3.3
- SysIcon düzeltildi: ikon temasında bulunmayan adlar artık "?" yerine bir sonraki aday ikona geçer.
- Medya: tarayıcı çift oynatıcısı (Brave/Chrome + plasma-browser-integration) tekilleştirildi; tek oynatıcıda sekme çubuğu gizlenir.
- Ses: kısa aygıt adları (port açıklaması), bağlı olmayan çıkış/girişler gizlenir, "…" menüsü (tüm sesleri çal, kart profilleri).
- Ağlar: Bluetooth ağı / VPN / Ethernet profilleri, son kullanım, anlık hız, ayrıntılar, uçak modu.
- KDE Connect sayfası + karosu; Özel Komutlar sekmesi (ikinci basış davranışı seçilebilir).

## v3.4
- Popup artık widget'ın kendi PlasmaCore.Dialog penceresi (Plasma'nın CompactApplet.qml'indeki yöntemle): panelde kare kutu çerçeve yok.
  Ayarlardan "Plasma'nın standart popup'ı"na dönülebilir.
- Cam arka plan: duvar kâğıdı her açılışta Plasma'dan (PlasmaShell D-Bus) canlı okunur; duvar kâğıdı değişince yenilenir.

## v3.5
- Hata düzeltmesi: PlasmaCore.Dialog'da olmayan `margin` özelliği kaldırıldı. Pencere dinamik oluşturulur; oluşturulamazsa otomatik olarak Plasma'nın standart popup'ına düşer.

## v3.6
- Boş/şeffaf görünme sorunu için: temsil düzeni v3.3'teki gibi (preferredRepresentation yok, fullRepresentation her zaman tanımlı). Kendi pencere ilk tıklamada oluşturulur.

## v3.7
- Varsayılan açılır pencere yine Plasma'nın standart popup'ı (kararlı). Kendi çerçevesiz pencere "DENEYSEL" seçenek olarak Görünüm ayarlarında.
- Kendi pencere: içerik nesnesine güçlü referans + üst öğe verildi, açılışta kısa süre pasifleşme-gizleme devre dışı ve requestActivate çağrılır.

## v3.8
- Asıl hata düzeltildi: PopupContent içindeki `root` özelliği, main.qml'deki `app: root` bağlamasını gölgeliyordu; `app` hiç dolmuyor, tüm düzenler üst üste çıkıyor ve karolar kayboluyordu. Özellik kaldırıldı (`panel.app` kullanılıyor).

## v3.9
- Medya bandı: bulanık kapak kart alanından büyük çizilip yuvarlak maskeyle kırpılıyor (kenar halesi/gölge kalktı); koyu degrade yerine hafif düz örtü.
- IconButton: ikon rengi üst temayı devralıyor (koyu bandda düğmeler artık beyaz).
- Standart popup'ta cam/kart, tema çerçevesinin üstünü örter (kare kutu görünümü azalır).
