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

Kurucunun **kurmadığı ve ayarlamadığı** şeyler aşağıda ayrı bir bölümde; sıfır kurulumda onları elle yapmanız gerekir.

## Kurucunun yapmadıkları

Kurucu yalnız masaüstünün kendisini kurar. Sıfırdan kurulan bir sistemde aşağıdakiler **size kalır**.

### Kurucudan önce gerekenler

| Ne | Neden kurucu yapmaz | Ne yapmalı |
|---|---|---|
| Fedora ve bir giriş ekranı (GDM, SDDM…) | Kurucu oturum açmış bir kullanıcıyla çalışır | Fedora Workstation kurulumu yeter |
| Ekran kartı sürücüsü (NVIDIA) | Çekirdek modülü, yeniden başlatma ve Secure Boot kararı gerektirir | RPM Fusion'dan `akmod-nvidia` |
| `git` | Depoyu indirmek için | `sudo dnf install git` |

### Kurucunun hiç dokunmadıkları

| Ne | Etkisi | Ne yapmalı |
|---|---|---|
| ASUS araçları: `asusctl`, ROG Control Center | Yoksa güç profili `power-profiles-daemon`'a düşer (o da yoksa gizlenir), GPU modu görünmez, ROG tuşu bir şey açmaz | Terra ya da `lukenukem/asus-linux` deposundan kurun |
| İmleç teması (Bibata) | Fedora deposunda paketi yok. Kurulu değilse sistemin varsayılan imleci kullanılır | Temayı `~/.local/share/icons/` altına koyun; adı makine profilinde (`cursor_theme`) |
| Duvar kâğıtlarınız | Kurucu görsel indirmez | Görsellerinizi `~/Pictures/Wallpapers/` altına koyun. Paletlerin sahneleri için: `tools/duvar-uret.sh` |
| skwd-wall'ın kendi ayarları | Kurucu yalnız paketi kurar ve Super + W'ye bağlar | Kaynaklar, geçişler, Steam/Wallhaven hesabı: seçicinin içinden. Renk üretimini uygulamalara yazdırmayı açmayın; bu temayla çakışır |
| Wallpaper Engine sahneleri | Steam ve Wallpaper Engine lisansı gerekir | Steam'i ve Wallpaper Engine'i kurup sahneleri indirin |
| Uçbirim istemi (zsh, oh-my-zsh, tema) | Kabuk tercihi kişiseldir. Kurucu yalnız Kitty'nin rengini ve yazı tipini ayarlar | Kendi `~/.zshrc` dosyanızı geri koyun |
| Zed'in kendisi | Zed Fedora deposunda yok | Zed'i kendiniz kurun; tema dosyası hazır bekler. Zed kurulu değilken `uygulama` adımı Zed kısmını atlar; kurduktan sonra `tools/kur.sh uygulama` |
| Tarayıcı ve varsayılan tarayıcı | Kurucu tarayıcı kurmaz, varsayılanı değiştirmez | Kurduktan sonra: `xdg-settings set default-web-browser <ad>.desktop`. Bozuk bir kayıt varsa `tools/kur.sh dogrula` uyarır |
| MY-DOT (Super + A paneli) | Ayrı bir proje | Kurulu değilse Super + A bir şey açmaz |
| Diğer uygulamalar (Steam, KDE Connect, müzik çalar…) | Masaüstünün parçası değil | İhtiyacınıza göre |
| Önyükleyici, bölümler, sistem servisleri | Bilerek kapsam dışı | — |

### Kurucunun kurup ayarını size bıraktıkları

- **Kabuk ayarları** (bar konumu, palet, mod, doygunluk, profil anahtarları) varsayılanla açılır: Seher · koyu · yumuşak. Super + I ile değiştirin. Ayarlar `~/.local/state/quickshell/` altında durur; taşımak isterseniz o klasörü yedekleyin.
- **Makine profili:** tanınmayan bilgisayar genel profille açılır (her ekran kendi kipinde, ölçeksiz, ABD klavyesi). Yüksek yenileme hızı, kesirli ölçek ve Türkçe klavye için profil yazmanız gerekir (bir sonraki bölüm).
- **Hava durumu konumu:** kurucu sorar; atlarsanız hava kartı görünmez (`tools/kur.sh konum`).
- **Harici ekran parlaklığı:** monitörün menüsünde DDC/CI açık olmalı.
- **MangoHud:** yalnız görünümü ayarlanır; oyunlarda açmak için Steam'de başlatma seçeneğine `mangohud %command%` yazın.

### Kurucu neleri kurar (merak edenler için)

Hyprland ve yardımcıları (kilit, boşta kalma, gece ışığı, yetki istemi, portal, `uwsm`), Quickshell, Kitty, skwd-wall v2, Dolphin ve küçük resim eklentileri, Inter ve JetBrains Mono, `qt5ct`/`qt6ct`, MangoHud, parlaklık/medya/ekran görüntüsü/pano araçları, Node.js. Tam liste `tools/kur.sh` dosyasının başında.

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
