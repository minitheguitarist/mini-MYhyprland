# mini-MYhyprland — Morning Bliss

Fedora üzerinde Hyprland için kişisel bir masaüstü: pastel "Morning Bliss" paletleri, OLED için tam siyah kabuk yüzeyleri, yaylı animasyonlar ve tek bir tasarım diliyle bar, paneller, bildirimler, genel bakış ve uygulama temaları.

> **Durum:** yalnız bir makinede (ASUS ROG Zephyrus G14 GA403UV, Fedora 45, Hyprland 0.57, Quickshell 0.3) günlük kullanımda denendi. Temiz bir Fedora kurulumunda baştan sona kurulum henüz sınanmadı; kurucu boş bir ev dizininde ve kuru çalıştırmada sınandı.

## Ne var

- **Kabuk (Quickshell):** bar (romen rakamlı alanlar, dalgalı müzik çizgisi, saat ve tarih, hava), kontrol paneli (Wi-Fi ve Bluetooth listeleri, ses çıkışı, ekran başına parlaklık, güç profili), bildirimler, Spotlight, genel bakış, müzik kartı, güç menüsü, ayarlar.
- **Hyprland (Lua):** ekran başına çalışma alanı setleri, oyun modu, pil/priz/ekran profilleri, hareketler.
- **Tema:** dört palet × koyu/açık × yumuşak/canlı. Tek kaynak `tokens/`; Hyprland, kabuk, kilit ekranı, Qt/Dolphin, Kitty ve Zed aynı belirteçlerden üretilir.
- **Duvar kâğıdı:** [skwd-wall v2](https://github.com/liixini/skwd-wall/tree/v2) (görsel, video, canlı sahne); yoksa kabuğun kendi çizdiği sahne.
- **Yazı tipi:** Inter (arayüz), Inter Display (başlık), JetBrains Mono (kod ve uçbirim).

## Kurulum

Gereken: Fedora, `git`, `sudo` yetkisi. Depoyu kalıcı bir yere alın; yapılandırma buraya **bağlanır**, kopyalanmaz.

```bash
git clone https://github.com/minitheguitarist/mini-MYhyprland.git ~/Projects/mini-MYhyprland
cd ~/Projects/mini-MYhyprland
tools/kur.sh --kuru     # önce bakın: neyi değiştirecek?
tools/kur.sh            # kur
```

Kurucu adım adım ilerler, her adımı ayrı da çalıştırabilirsiniz (`tools/kur.sh --help`):

| Adım | İş | Yetki |
|---|---|---|
| `depo` | COPR depoları: `sdegler/hyprland`, `errornointernet/quickshell`, `piixini/skwd-wall-v2` | sudo |
| `paket` | Eksik paketler; dnf listeyi gösterip onay sorar | sudo |
| `bag` | `~/.config/hypr` ve kabuğu depoya bağlar, belirteçleri üretir | kullanıcı |
| `makine` | Bu bilgisayara uyan makine profilini seçer (`hosts/`) | kullanıcı |
| `yazi` `qt` `dolphin` `uygulama` `mangohud` | Yazı tipi düzeni, Qt/Dolphin, Kitty/Zed, MangoHud | kullanıcı |
| `servis` | Kabukla çakışan `swaync` servisini kullanıcı düzeyinde maskeler | kullanıcı |
| `konum` | Hava durumu için şehir (isteğe bağlı) | kullanıcı |
| `dogrula` | Kurulumu denetler; hiçbir şeyi değiştirmez | kullanıcı |

Sonra oturumu kapatıp giriş ekranında **Hyprland** oturumunu seçin.

**Geri alma.** Kurucu değiştirdiği her dosyayı ve ayarı önce `~/.local/state/morningbliss/yedek/` altına yedekler. `tools/geri-al.sh` hepsini eski haline döndürür (paketler ve depolar hariç). Mevcut masaüstünüze (GNOME vb.) dokunulmaz; giriş ekranından her zaman seçilebilir.

**Kurucunun yapmadıkları:** NVIDIA sürücüsü, ASUS araçları (`asusctl`), önyükleyici, sistem servisleri, giriş ekranı. Bunlar sizin sisteminizde nasılsa öyle kalır.

## Başka bir bilgisayar

Ekran kipi, ölçek, klavye düzeni, fare ve özel tuşlar `hosts/` altındaki makine profilinde durur. Tanınmayan makine `hosts/genel.lua` ile açılır (her ekran kendi tercih ettiği kipte, ABD klavyesi). Kendi profiliniz için o dosyayı kopyalayın, `match` alanına `/sys/class/dmi/id/product_name` içindeki addan bir parça yazın ve `tools/kur.sh makine` çalıştırın.

Makineye bağlı olup profil dışında kalanlar: GPU modu göstergesi yalnız ASUS dizüstülerde görünür; güç profili `asusctl` yoksa `power-profiles-daemon` kullanır, ikisi de yoksa gizlenir.

## Kısayollar

| Tuş | İş |
|---|---|
| Super (tek basış) | Spotlight |
| Super + Enter / E | Uçbirim / dosya yöneticisi |
| Super + D, dört parmak yukarı | Genel bakış |
| Super + N / I / W | Kontrol paneli / ayarlar / duvar kâğıdı seçici |
| Super + 1–9, Super + tekerlek | Çalışma alanı |
| Super + Tab, Alt + Tab | Son kullanılan alan |
| Super + L | Kilitle |
| Super + G / Shift + G / Ctrl + G | Oyun modu / performans göstergesi / kare hızı |
| Super + Shift + E | Güç menüsü |
| Super + Ctrl + Shift + E | Oturumu kapat (kabuk yanıt vermezse) |

Tam liste: Ayarlar → Kısayollar.

## Depo düzeni

| Yol | İçerik |
|---|---|
| `tokens/` | Tasarım belirteçleri ve üretici (`node tokens/build.mjs`) |
| `hypr/` | Hyprland yapılandırması (Lua), kilit ekranı, boşta kalma |
| `shell/` | Quickshell kabuğu (QML) |
| `hosts/` | Makine profilleri |
| `system/` | Fontconfig, Kitty, MangoHud ayarları |
| `tools/` | Kurucu, geri alma, duvar kâğıdı üretimi, deneme oturumu |
| `prototype/` | Tasarımın tarayıcıda çalışan ilk prototipi |
| `docs/` | Keşif, mimari, kararlar ve her aşamanın notları |

Üretilen dosyalar (`generated/`), makine profili bağı ve hava durumu konumu depoya girmez.

## Geliştirme

```bash
tools/deneme-oturumu.sh                               # masaüstünü mevcut oturumda bir pencere olarak aç
node tokens/build.mjs --palette sedef --saturation vivid   # paleti değiştir
tools/duvar-uret.sh                                   # palet sahnelerini PNG olarak üret
```

Lisans: [LICENSE](LICENSE).
