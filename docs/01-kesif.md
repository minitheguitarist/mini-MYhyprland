# 01 — Keşif sonuçları

Durum: **tamamlandı** (2026-12-12). Bu belge kullanıcı görüşmesinin ve salt okunur sistem incelemesinin kaydıdır. Sonraki belgelerdeki her karar buradaki bir maddeye dayanır.

## 1. Proje tanımı

Tek kullanıcı için, Fedora üzerinde Hyprland tabanlı, kendi görsel kimliği ve mimarisi olan bir masaüstü. Hazır dotfiles projelerinin (JaKooLit, end-4) kopyası ya da fork'u değildir; onlardan yalnız kapsam ve kurulum otomasyonu fikri alınır.

Kullanıcının önceki kurulumları bırakma nedenleri, bu projenin tasarım ilkelerini belirler:

| Şikâyet | Bu projedeki karşılığı |
|---|---|
| Temalar hoşuna gitmedi | Kendi tasarım dili: Morning Bliss |
| Kendi çalışmalarına entegre etmek zordu | Sade, okunabilir, tek kişinin değiştirebileceği mimari |
| Her formattan sonra ölçek, bulanıklık ve kısayolları baştan ayarlamak | Tek komutla, elle ayar gerektirmeyen kurulum; ölçekler ve kısayollar depoda sabit |

## 2. Donanım ve sistem (doğrulanmış)

Aşağıdakiler 2026-12-12'de sistemden salt okunur olarak okundu.

| Konu | Bulgu |
|---|---|
| Model | ASUS ROG Zephyrus G14 GA403UV |
| GPU | AMD Radeon 780M (amdgpu) + NVIDIA RTX 4060 Mobile (nvidia açık çekirdek modülü 620.73.04) |
| Dahili ekran | 2880×1800, 120 Hz OLED. İnceleme anında **NVIDIA kartına bağlıydı** (`eDP-2`); laptop dGPU/mux modunda çalışıyordu |
| Harici ekran | 1920×1080, 200 Hz, HDMI. **HDMI çıkışı NVIDIA kartına bağlı** (`HDMI-A-1` nvidia altında) |
| Secure Boot | **Kapalı; kapalı kalacak** (kullanıcı kararı). Modül imzalama kapsam dışı |
| GPU kullanımı | Kullanıcı laptopu ya **iGPU modunda** (pil gerektiğinde) ya **dGPU modunda** (performans) kullanır; hibrit mod kullanılmaz. Modu kullanıcı kendisi değiştirir |
| Çift önyükleme | Windows mevcut, GRUB'da kayıtlı. **Kapsam dışı, dokunulmayacak** |
| Çekirdek | 7.3.7 (fc45) |
| Hyprland | 0.57.2, yapılandırma biçimi **Lua** (`hyprland.lua`). Fedora resmî deposunda yok; `sdegler/hyprland` COPR'ından geliyor |
| Quickshell | 0.3.2 COPR'dan (`errornointernet/quickshell`); Fedora resmî deposunda 0.2.1 var |
| ASUS araçları | `asusctl` 6.5.0 (terra deposu), `asusd` etkin. `supergfxctl` yok |
| Güç yönetimi | `tuned` ve `tuned-ppd` maskelenmiş; `power-profiles-daemon` yok. Güç profilinin sahibi `asusd` (`quiet`/`balanced`/`performance`) |
| GPU modu algılama | `/sys/devices/platform/asus-nb-wmi/gpu_mux_mode` ve `dgpu_disable` (bkz. 05-temel-olcum.md §4) |
| Oyun araçları | `steam`, `gamescope`, `gamemoded` kurulu; `mangohud` Fedora deposunda mevcut, kurulu değil |
| Klavye | Sistem düzeni `tr,us` |
| Mevcut oturum | GNOME/Wayland. `~/.config` altında önceki Hyprland kurulumunun dosyaları var; **bu projede dokunulmayacak** |

## 3. Kullanım senaryoları

### 3.1 Ekran profilleri

Dört profil istenir. İkisi birincil, ikisi "sorunsuz çalışsın" düzeyindedir.

| Profil | Öncelik | Ne zaman | Hedef |
|---|---|---|---|
| **Mobil** — pilde, yalnız dahili ekran | Birincil | Gün içinde üniversitede | Pil ömrü; ama her şeyi kapatmadan |
| **Masa** — kapak kapalı, yalnız HDMI | Birincil | Her akşam yurtta | Performans |
| Çift ekran — dahili + harici | İkincil | Nadiren | Çalışsın yeter |
| Prizde, yalnız dahili | İkincil | Nadiren | Çalışsın yeter |

Mobil profil **ayarlanabilir** olmalı: neyin kısılacağı bir ayar ekranında tek tek seçilir. Varsayılan durum:

- Dahili ekran 60 Hz'e iner
- Hareketli duvar kâğıdı durur
- Cam ve gölge azalır (animasyonlar kalır)

Ekran kartını uyutmak profilin işi **değildir**: kullanıcı pil gerektiğinde zaten iGPU moduna geçer. Profil yalnız mevcut GPU modunu algılar ve gösterir.

### 3.2 Girdi ve pencere yönetimi

- Dokunmatik yüzey, klavye ve fare dengeli kullanılır. Jestler ve tıklanabilir arayüz, kısayollar kadar önemlidir.
- Döşeme: otomatik ikiye bölme (dwindle benzeri).
- Çalışma alanları: her ekranın kendi seti.
- macOS'tan korunacaklar: Spotlight tarzı arama, üç parmak jestleri. Geri kalanı Hyprland mantığıyla sıfırdan.
- Klavye: US + Türkçe, geçişli. Geçiş kısayolu ve barda düzen göstergesi gerekir.

### 3.3 Kısayollar (temel)

Kullanıcının kas hafızası. Aşama 3'te prototip üzerinde gözden geçirilecek.

| Kısayol | İşlev |
|---|---|
| Super (tek basış) | Spotlight araması *(yeni öneri)* |
| Super + D | Genel bakış *(önceden uygulama menüsüydü)* |
| Super + Enter | Terminal |
| Super + Q | Aktif pencereyi kapat |
| Super + E | Dosya yöneticisi |
| Super + F | Tam ekran |
| Super + Space | Yüzen / döşeme geçişi |
| Super + Shift + I | Bölme yönünü değiştir |
| Super + 1–9 | Çalışma alanına geç |
| Super + ← / → | Önceki / sonraki çalışma alanı |
| Super + Shift + 1–9 | Pencereyi çalışma alanına taşı |
| Super + Alt + 1–9 | Pencere taşıma (alternatif) |
| Super + ↑ / ↓ | Parlaklık artır / azalt |
| Super + L | Kilitle |
| Super + Alt + D | Monitör profili menüsü |

Eklenecek, tuşu henüz belirlenmemiş olanlar: imlecin altındaki pencereyi odaklayıp tam ekran yapma, klavye düzeni geçişi, AI paneli, performans göstergesi, oyun modu, barı üst/sol arasında taşıma.

### 3.4 Geliştirme ve AI

- Terminal: Kitty. Editör: Zed. Tema bu ikisine uygulanır; başka uygulamaya yayılmaz.
- AI aracı: kullanıcının kendi projesi olan MY-DOT (Tauri penceresi, yerel llama.cpp + CUDA). Kısayolla açılan AI paneli bu uygulamayı gösterir. Modeli başlatma ve durdurma MY-DOT'un kendi arayüzündedir; masaüstü buna karışmaz.
- Tarayıcı: Zen Browser. Dosya yöneticisi: Dolphin (KDE).

### 3.5 Oyun

- Kaynaklar: Steam/Proton, diğer mağazalar, emülatörler, rekabetçi online.
- Rekabetçi oyun: CS2 (VAC; çekirdek düzeyinde anti-cheat yok, ama anti-cheat var).
- Ekran: duruma göre hem harici 200 Hz hem dahili OLED.
- Oyun modu: efektler kapanır, bildirimler susar, performans göstergesi kısayolla açılır, oyun açılınca kendiliğinden devreye girer; elle açıp kapatmak her zaman mümkündür.
- Oyun modu açılırken MY-DOT'un yerel modeli çalışıyorsa, bir bildirim "kapatılsın mı?" diye sorar; onaylanırsa model durdurulur.

## 4. Tasarım kararları

### 4.1 Kimlik

- **Ana dil: Morning Bliss.** Şeftali → pembe → lavanta → gök mavisi arasında yumuşak geçişler, saten yüzeyler, organik eğriler.
- **İkincil dil: Liquid Glass.** Yalnız vurgu olarak; ince kenar ışığı ve sınırlı saydamlık. Sistem cama boğulmaz.
- Referans görseller: üç adet soyut, akışkan, açık tonlu görsel; ayrıca kullanıcının telefonundaki ana ekran ve kilit ekranı duvar kâğıtları (şeftali-lavanta-mavi zeminde ince cam şerit; pembe-mor zeminde yanardöner sıvı cam). Birebir kopyalanmaz.
- Telefon ana ekranından alınan ipuçları: yuvarlak kapsül biçimli arama kutusu ve bildirim kartı, duvar kâğıdının rengini alan yarı saydam alt şerit, koyu opak bildirim yüzeyi.

### 4.2 Renk ve mod

| Konu | Karar |
|---|---|
| Ana mod | Koyu. Elle geçilen ikincil bir açık mod da var |
| Koyu zemin | Kabuk yüzeyleri (bar vb.) tam OLED siyahı. Pencere içleri uygulamanın kendi koyu teması |
| Doygunluk | İki set de kalır: "yumuşak" ve "canlı"; ayar ekranından seçilir (karar: 2026-12-12) |
| Renk kaynağı | Arayüzün bütün renkleri duvar kâğıdına bağlı; ama otomatik çıkarım yerine **seçkideki her görsel için elle hazırlanmış palet** |

### 4.3 Kabuk biçimi

- **Bar:** tam genişlikte, ince, kenarlardan hafif kopuk (yüzen). Varsayılan konum üst; istenince sola alınabilir. Opak tam siyah, cam yok.
- **Bar görünürlüğü:** normalde her zaman görünür. Tam ekran uygulamalarda ve oyunlarda kaybolur.
- **Bar içeriği:** çalışma alanları, saat, pil, ağ, ses, klavye düzeni, çalan müzik (ilerleme animasyonuyla).
- **Kontrol paneli:** bardan açılır. Wi-Fi, Bluetooth, parlaklık, ses; ayrıca profil ve güç ayarları.
- **Geometri:** 8–10 px boşluk, 12–14 px köşe.
- **Cam:** yalnız odakta olmayan pencerelerde buzlu cam. Odaktaki pencere opak.
- **Odak imleci izler:** imleç hangi pencerenin üzerindeyse o etkindir; tıklayarak geçiş değil (eski ayarlardaki alışkanlık). Ayarlardan kapatılabilir.
- **Yazı ve ikon:** nötr grotesk yazı, renkli (iki tonlu pastel) ikonlar.
- **Dock yok.**

### 4.4 Hareket

- Pencere animasyonu: oyuncu sekme (belirgin taşma). Her yerde aynı karakter; oyun modu ve mobil profil dışında kısıtlama yok.
- Çalışma alanı geçişi: yatay kayma (üç parmak sağa-sola ile uyumlu).
- Bildirimler: sağ üstten kayarak gelir.

### 4.5 Duvar kâğıdı

Üç mod, kullanıcı aralarında geçiş yapar: **hareketli**, **elle seçme**, **güne göre otomatik**.

### 4.6 Bileşenler

| Bileşen | Kapsam |
|---|---|
| Başlatıcı | Spotlight tarzı: uygulama, dosya, hesap makinesi, web araması |
| Genel bakış | Tüm ekranı kaplar (Windows 10'un tam ekran başlangıç görünümünden ilham). Alanlar, pencereler ve widget'lar |
| Masaüstü widget'ları | Var |
| Bildirimler | Sağ üstten; geçmiş ve sessize alma |
| Kontrol paneli | Hızlı ayarlar, profil ve güç seçenekleri |
| AI paneli | Kısayolla açılan MY-DOT penceresi |
| Kilit ekranı, güç menüsü, OSD, pano geçmişi, ekran görüntüsü | Varsayılan olarak kapsamda |
| Ayar ekranı | Mobil profil seçenekleri, duvar kâğıdı modu, bar konumu, açık/koyu |
| Oyun modu ve performans göstergesi | Var |

## 5. Cevapların birbirine değdiği yerler

Bu maddeler `02-mimari.md` ve `03-yol-haritasi.md` içinde çözülür.

1. **MY-DOT ve iGPU modu.** MY-DOT CUDA ister; iGPU modunda NVIDIA kartı yoktur. Çözüm: masaüstü karışmaz; modeli kullanıcı MY-DOT içinden yönetir.
2. **MY-DOT ve oyun.** 8 GB VRAM'i model ile oyun paylaşamaz. Çözüm: oyun modu bildirimle sorar.
3. **GPU modu masaüstünün dışında belirlenir.** Kabuk her iki modda (iGPU ve dGPU) aynı şekilde çalışmalı; her ikisi de test edilir.
4. **HDMI NVIDIA'ya bağlı.** Masa profili dGPU modunu gerektirir. iGPU modunda HDMI ekranın çalışıp çalışmadığı cihazda doğrulanacak; çalışmıyorsa kabuk bunu açıkça bildirir.
5. **Oyuncu sekme, her yerde.** Sık yapılan işlemlerde yorabilir; dozu prototipte ayarlanacak.
6. **Odak dışı pencerelerde buzlu cam.** En pahalı saydamlık biçimi; maliyeti ölçülecek.
7. **Açık mod.** Her duvar kâğıdı için iki palet demek.
8. **Tam dinamik renk ve tek kimlik.** Elle hazırlanmış paletlerle çözüldü.

## 6. Açık konular

Kullanıcıdan cevap bekleyenler:

- Pilde boşta güç ölçümü (`tools/olcum-guc.sh`) ve iGPU modunda HDMI denemesi (bkz. 05-temel-olcum.md §10).
- Duvar kâğıdı seçkisi: depoya girecek görsellerin tam çözünürlüklü ve lisansı uygun hâlleri.

Karara bağlananlar: Dolphin'in renk şeması da belirteçlerden üretilecek (kullanıcı onayı, 2026-12-12).

Prototipte karara bağlanacaklar:

- Sekme animasyonunun dozu
- Genel bakışın yerleşimi
- Widget'ların içeriği ve yeri
- Tam siyah kabuk yüzeylerinin gerçek görünümü
