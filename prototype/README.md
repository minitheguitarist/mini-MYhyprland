# Morning Bliss — HTML prototipi (Aşama 3)

Gerçek masaüstünden bağımsız, tarayıcıda çalışan etkileşimli tasarım prototipi. Amaç: bileşenlerin davranışını, geçişlerini ve hareket karakterini deneyip birlikte karar vermek. Kararların kaydı: [`docs/04-tasarim-kararlari.md`](../docs/04-tasarim-kararlari.md).

## Nasıl açılır

- `prototype/index.html` dosyasını çift tıklayın (ya da tarayıcıya sürükleyin). Sunucu, ağ, paket gerekmez.
- Güncel bir Chromium tabanlı tarayıcı ya da Firefox önerilir (CSS `linear()` eğrisi, `color-mix()`, `backdrop-filter`, `:has()` kullanılıyor).
- Klavye kısayolları için tarayıcıyı tam ekran yapın (F11); böylece tarayıcının kendi kısayollarıyla çakışma azalır.
- Belirteçleri değiştirdiyseniz: `node tokens/build.mjs` → `prototype/tokens.generated.js` yeniden üretilir. Üretilmiş dosya depoda durur; Node olmadan da açılır.

## Super tuşu

Tarayıcı Super (Meta) tuşunu güvenilir iletmez; GNOME altında Super zaten masaüstüne gider. Bu yüzden **Alt, Super yerine geçer**.

- Super / Alt **tek basış** (başka tuşa basmadan bırakma): Spotlight.
- 01-kesif.md tablosundaki "Super + Alt + …" eylemleri için: Meta+Alt ya da **Ctrl+Alt**.
- GNOME altında Alt+Tab, Alt+Space gibi bazı birleşimler tarayıcıya hiç ulaşmaz. Her eylem fareyle de yapılabilir: pencerenin üst kenarına gelince (ya da sağ tıkla) çıkan pencere çubuğu, bar, kontrol paneli, genel bakış, ayarlar.

## Kısayollar

Tam liste prototip içinde: `?` ya da Super+/. "öneri" etiketliler 01-kesif.md tablosunda tuşu belirlenmemiş eylemler için önerilerdir.

| Kısayol | İşlev |
|---|---|
| Super (tek basış) | Spotlight araması |
| Super+D | Genel bakış |
| Super+Enter / Super+E | Kitty / Dolphin |
| Super+Q, Super+F, Super+Space | Kapat, tam ekran, yüzen ↔ döşeme |
| Super+Shift+I | Bölme yönünü değiştir |
| Super+1–9, Super+←/→ | Alana geç, önceki/sonraki |
| Super+Shift+1–9 / Super+Alt+1–9 | Pencereyi taşı ve git / sessizce taşı |
| Super+↑/↓ | Parlaklık |
| Super+L | Kilitle |
| Super+Alt+D | Monitör profili menüsü |
| Super+N *(öneri)* | Kontrol paneli + bildirim geçmişi |
| Super+A *(öneri)* | AI paneli (MY-DOT) |
| Super+I *(öneri)* | Ayarlar |
| Super+J / Super+K *(öneri)* | Odak: sonraki / önceki pencere |
| Super+Shift+F *(öneri)* | İmlecin altındaki pencereyi odakla + tam ekran |
| Super+Shift+Space *(öneri)* | Klavye düzeni TR ↔ US |
| Super+Shift+↑/↓ *(öneri)* | Ses |
| Super+Shift+B *(öneri)* | Barı üst ↔ sol taşı |
| Super+G / Super+Shift+G *(öneri)* | Oyun modu / performans göstergesi |
| Super+Shift+E *(öneri)* | Güç menüsü |
| ? | Kısayol yardımı |
| Esc | En üstteki katmanı kapat |
| F9 | Tasarım laboratuvarı (prototipe özgü) |

Fareyle: dokunmatik yüzeyde yatay kaydırma alan değiştirir (üç parmak jestinin yaklaşığı); bardaki alan göstergesinde tekerlek de çalışır; bardaki ses simgesinde tekerlek sesi değiştirir. Yüzen pencereyi pencere çubuğundaki adından ya da Alt basılıyken herhangi bir yerinden sürükleyin; sağ alt köşeden boyutlandırın.

## Tasarım laboratuvarı

Sağ kenardaki sarı **LAB** sekmesi ya da F9. Masaüstü tasarımının parçası değildir (bilerek gri, teknik yazılı, kesikli çizgili). Doygunluk, sekme dozu, köşe, boşluk, cam yoğunluğu, genel bakış ve widget düzeni, palet, mod, profil, oyun modu ve tetikleyiciler buradadır. **"Kararları kopyala"** seçili değerleri JSON olarak panoya verir; pano erişimi yoksa metin kutusunda gösterir.

## Dosyalar

```
prototype/
  index.html               sahne iskeleti ve betik sırası
  tokens.generated.js      ÜRETİLİR (node tokens/build.mjs) — tek renk/ölçü kaynağı
  styles/
    base.css               sıfırlama, ikonlar, ortak kontroller, kabuk içe çekmeleri
    wm.css                 pencereler, cam, odak halkası, pencere çubuğu
    apps.css               sahte uygulama içerikleri (Kitty, Zed, Zen, Dolphin, MY-DOT, oyun)
    shell.css              bar, kontrol paneli, bildirimler, OSD, Spotlight, AI paneli, güç, kilit, ayarlar, yardım, performans
    overview.css           genel bakış (A/B) ve widget'lar
    lab.css                tasarım laboratuvarı
  scripts/
    core.js                durum, olaylar, belirteç → CSS değişkeni, yay eğrisi üretimi, katman yığını, profil/efekt hesabı
    icons.js               elle çizilmiş iki tonlu ikon seti
    wallpaper.js           prosedürel duvar kâğıtları (Canvas 2D), hareketli mod
    apps.js                sahte uygulamalar
    wm.js                  dwindle döşeme, çalışma alanları, odak, FLIP geçişleri
    bar.js                 bar
    panels.js              kontrol paneli, bildirimler, OSD, güç menüsü, kilit, monitör menüsü, yardım, performans
    spotlight.js           arama (hesap makinesi dahil)
    widgets.js             widget'lar ve masaüstü yerleşimi
    overview.js            genel bakış
    ai.js                  MY-DOT sohbet arayüzü ve AI paneli
    game.js                oyun modu
    settings.js            ayar ekranı
    keys.js                kısayollar
    lab.js                 tasarım laboratuvarı
    main.js                açılış ve durum → sahne bağlantıları
```

CSS ve JS içinde sabit renk ya da piksel değeri yoktur; hepsi `tokens/*.json` → `tokens.generated.js` → CSS değişkenleri yoluyla gelir (duvar kâğıdı çizimindeki renkler de paletten okunur). Yalnız oranlar (%, fr, birimsiz çarpanlar) ve hareket fonksiyonlarındaki matematik sabitleri yazılıdır.

## Bilinen sınırlar

- **Tarayıcı ≠ Hyprland.** Bulanıklık, kare zamanlaması ve yay hissi gerçek cihazda farklı olacak; prototip karakteri ve yerleşimi onaylatmak içindir (03-yol-haritasi.md, Aşama 3 riskleri).
- **Konum geçişleri FLIP ile yapılır:** yeniden boyutlanan pencerenin içeriği geçiş sırasında kısa süre ölçeklenir. Hyprland pencereyi gerçekten yeniden boyutlandırır.
- **60 Hz anahtarı** yay eğrilerini 60 Hz basamaklarıyla oynatır; ekranın gerçek yenileme hızı değişmez. Bar içindeki CSS döngü animasyonları (ekolayzer, parıltı) bu anahtardan etkilenmez.
- **Çift ekran** tek tarayıcı penceresinde benzetilir: iki ekranın alan setleri ayrı tutulur ve barda iki grup görünür, ama aynı anda tek ekran gösterilir (bardan ya da genel bakıştan geçilir). Çözünürlük ve ölçek farkı benzetilmez.
- **Performans göstergesi, sistem widget'ı, pil, hava durumu ve medya sahtedir.**
- **Kilit ekranı güvenlik değildir:** Enter ile açılır.
- **Duvar kâğıtları prosedüreldir;** gerçek seçki (01-kesif.md §6) gelince yerine konacak. Hareketli mod, sahneyi katmanlara bir kez çizip katmanları çok yavaş kaydırır (video değil).
- Pano geçmişi ve ekran görüntüsü arayüzü bu prototipte yok.
- Doğrulama yerel bir HTTP sunucusu üzerinden yapıldı; `file://` ile çift tıklayarak açılış bu oturumda tarayıcıda denenmedi (klasik `<script>` ve göreli yollar kullanıldığı için çalışması beklenir).

## Kilit ekranı prototipi

`kilit.html` kilit ekranının tasarım denemesidir (ana prototipten bağımsız bir sayfa).

- Üç durum: müzik yok, Cider çalıyor, telefon (KDE Connect) çalıyor. Gerçek masaüstünde öncelik Cider'dadır.
- Sol altta "Prototip" denetimleri: müzik durumu, palet, doygunluk ve "kilitle → 5 sn → ekran kapanır → tuşla uyanır" akışı.
- Bildirimler sağda kaydırılabilir bir sütundadır; "Prototip" kutusundan içerik gösterilebilir, gizlenebilir ya da sütun kapatılabilir, deneme bildirimi gönderilebilir.
- Kilit açılışı iki aşamalıdır: parola alanı onay işaretine dönüşür ve halka yayılır; ardından içerik savrulur, örtü parola alanından büyüyen bir halkayla açılır ve alttaki (temsilî) masaüstü yerine oturur.
- Parola klavyeden doğrudan yazılır. Deneme parolası `mini`; başka her şey "yanlış parola" sayılır.
- Şarkılar, sanatçılar ve hava verisi uydurmadır; albüm kapakları sayfada çizilir.
- Pencere küçükse sahne 1728×1080 kurulup sığacak kadar küçültülür; düzen gerçek ekrandakiyle aynı kalır.
- Adres çubuğundan durum seçilebilir: `kilit.html?media=none|cider|phone&notifs=show|hidden|none&palette=seher|ayaz|kivrim|sedef&track=0..3`

## İlerleme animasyonu seçenekleri

`dalga.html`: müzik ilerleme çizgisi için beş tasarım (A Dalga, B Akış, C Çift dalga, D Nabız, E Kurdele). Her biri üst bar, müzik kartı ve kilit ekranı boyutunda gösterilir. Seçilen tasarım `shell/ui/Wave.qml` içine taşınır; üç yer de aynı bileşeni kullanır.
