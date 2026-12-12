# 02 — Mimari seçenekler ve öneri

Durum: **öneri, onay bekliyor.** Buradaki teknoloji seçimleri kesinleşmiş değildir; Aşama 3 prototipi onaylandıktan sonra, Aşama 4'ün başında son kez gözden geçirilir.

Dayanak: [01-kesif.md](01-kesif.md).

## 1. İlkeler

1. **Tek görsel kaynak.** Renk, köşe, boşluk, yazı ve hareket değerleri tek bir yerde tanımlanır; bütün bileşenler oradan okur.
2. **Tek kabuk.** Bar, paneller, bildirimler, başlatıcı ve genel bakış aynı araçla yazılır. Parça parça görünümün asıl nedeni farklı araçların farklı çizim motorlarıdır.
3. **Tek kişinin okuyabileceği kod.** Soyutlama katmanı, genel kullanıcıya yönelik seçenek ve eklenti sistemi yok.
4. **Profil merkezli.** Ekran, güç ve oyun durumları açık adlı profillerdir; her bileşen aktif profili tek bir yerden öğrenir.
5. **Geri alınabilir kurulum.** Betiğin yaptığı her değişiklik kayda geçer ve geri alınabilir.
6. **Performans, efektten önce gelir.** Her efektin ölçülmüş bir maliyeti ve bir kapatma anahtarı vardır.

## 2. Kabuk teknolojisi

Bar, kontrol paneli, bildirimler, başlatıcı, genel bakış, widget'lar, OSD ve ayar ekranını çizen katman.

| Seçenek | Artı | Eksi |
|---|---|---|
| **A. Quickshell (QML)** | Tek araçla bütün bileşenler; yay ve sekme animasyonları QML'de doğal; Hyprland, bildirim, MPRIS, UPower, ses entegrasyonları hazır; GPU hızlandırmalı; sistemde zaten kurulu | Güncel sürüm COPR'dan geliyor; 1.0 öncesi, API değişebilir; QML öğrenmek gerekir |
| B. AGS / Astal (GTK4 + TypeScript) | Olgun, geniş topluluk | GTK'da sekme/yay animasyonları ve serbest biçimler daha zahmetli; kaynak tüketimi genelde daha yüksek |
| C. Ayrı araçlar (Waybar + rofi + swaync + wlogout) | Her parça kararlı ve hafif | Kullanıcının bıraktığı düzen bu; tek kimlik ve ortak animasyon dili sağlanamaz; tam ekran genel bakış ve widget'lar için yine ayrı araç gerekir |
| D. Sıfırdan özel kabuk (Rust/C++ + layer-shell) | Tam kontrol | Bu projenin ölçeğini çok aşar |

**Öneri: A, Quickshell.** Keşifte istenen her şey (oyuncu sekme animasyonu, tam ekran genel bakış, müzik ilerleme animasyonu, taşınabilir bar, widget'lar, tek kimlik) tek bir kod tabanında yapılabilir. HTML prototipinden QML'e aktarım da kavramsal olarak yakındır: ikisi de bildirimsel, ikisi de bileşen temelli.

Riskin karşılığı: Quickshell sürümü kurulumda **sabitlenir**; güncelleme ayrı ve bilinçli bir adımdır.

## 3. Bileşen haritası

Öneri kabul edilirse hangi işi neyin yapacağı. "Kabuk" Quickshell'i ifade eder.

| İş | Öneri | Not |
|---|---|---|
| Pencere yöneticisi | Hyprland (Lua yapılandırma) | Dwindle düzeni, ekran başına çalışma alanı, jestler |
| Oturum başlatma | uwsm | Sistemde kurulu; servisleri systemd kullanıcı birimleri olarak yönetir |
| Bar, kontrol paneli, bildirimler, OSD | Kabuk | Bildirim sunucusu kabuğun içinde |
| Başlatıcı (Spotlight) | Kabuk | Uygulama, dosya, hesap, web; ayrı araç yok |
| Genel bakış ve widget'lar | Kabuk | Tam ekran katman |
| Ayar ekranı | Kabuk | Profil seçenekleri, duvar kâğıdı modu, bar konumu, mod |
| Kilit ekranı | Kabuk (oturum kilidi protokolü); yedek: hyprlock | Aşama 4'te karar; güvenlik açısından ayrıca test edilir |
| Boşta kalma | hypridle | Kilit, ekran kapatma, uyku |
| Duvar kâğıdı, sabit | awww ya da hyprpaper | Geçiş animasyonu isteğine göre seçilecek |
| Duvar kâğıdı, hareketli | mpvpaper (video) | Pilde ve oyun modunda durdurulur |
| Gece ışığı | hyprsunset | |
| Yetki istemi | hyprpolkitagent | |
| Ekran paylaşımı | xdg-desktop-portal-hyprland | |
| Pano geçmişi, ekran görüntüsü | Küçük CLI araçları + kabuk arayüzü | Araçlar Aşama 4'te seçilir |
| Güç profili | tuned (Fedora varsayılanı) + asusctl | İkisi aynı ayara yazmamalı; bkz. riskler |
| Oyun | gamemode, gamescope, MangoHud | |
| Terminal, editör | Kitty, Zed | Tema belirteçlerden üretilir |
| Tarayıcı, dosya yöneticisi | Zen Browser, Dolphin | Varsayılan uygulama kayıtları ve pencere kuralları |

## 4. Tasarım belirteçleri ve palet sistemi

Tek kaynak: depodaki bir belirteç dosyası (ör. `tokens/`).

```
tokens/
  base.json          köşe, boşluk, yazı, süre, yay eğrileri — moddan bağımsız
  palettes/
    <görsel-adı>.json   her duvar kâğıdı için: koyu ve açık renk setleri
```

Bir üretici betik bu dosyalardan hedef biçimleri yazar:

| Hedef | Çıktı |
|---|---|
| Kabuk | QML tekil nesnesi (canlı yeniden yüklenir) |
| Hyprland | Kenarlık, gölge, boşluk, animasyon eğrileri |
| Kitty | Renk şeması |
| Zed | Tema dosyası |
| Dolphin | KDE renk şeması |
| HTML prototipi | CSS değişkenleri |

Sonuç: duvar kâğıdı değişince palet değişir, bütün hedefler aynı anda güncellenir. Prototip ile gerçek masaüstü **aynı belirteç dosyasını** okuduğu için, prototipte onaylanan değerler elle aktarılmaz.

Palet neden elle? Kullanıcı arayüzün tamamen duvar kâğıdına uymasını, ama tek bir kimliğin korunmasını istedi. Otomatik çıkarım (ör. matugen) hızlıdır fakat doygunluğu ve kontrastı görselden görsele değiştirir. Uzlaşma: seçkideki her görsel için palet elle hazırlanır; otomatik araç yalnız **ilk taslağı** üretmek için kullanılabilir.

## 5. Profil sistemi

Üç bağımsız eksen vardır; aktif durum bunların birleşimidir.

| Eksen | Değerler | Nasıl belirlenir |
|---|---|---|
| Ekran | mobil · masa · çift · prizde-dahili | Bağlı çıkışlar ve kapak durumu |
| Güç | pilde · prizde | Güç kaynağı |
| Mod | normal · oyun | Oyun algılama ya da elle |

Tek bir küçük servis bu üç ekseni izler ve aktif profili yayınlar. Kabuk, Hyprland ayarları ve duvar kâğıdı bu yayına göre davranır.

Profilin ayarladıkları:

| Ayar | mobil (varsayılan) | masa | oyun modu |
|---|---|---|---|
| Yenileme hızı | 60 Hz | 200 Hz | Ekranın en yükseği |
| Ölçek | Dahili ekran için sabit değer | Harici için sabit değer | Değişmez |
| Odak dışı cam, gölge | Kapalı | Açık | Kapalı |
| Animasyon | Açık | Açık | Kapalı |
| Hareketli duvar kâğıdı | Durur | Oynar | Durur |
| Boşluk | Normal | Normal | Sıfır |
| Bildirim | Normal | Normal | Sessiz; sonunda özet |
| Güç profili | Tasarruf | Performans | Performans |

Mobil profildeki her satır ayar ekranında ayrı bir anahtardır. Ölçek değerleri depoda sabittir; "her formatta yeniden ayarlama" sorunu böyle çözülür.

### GPU modu

Kullanıcı kararı: laptop ya iGPU ya dGPU modunda kullanılır; hibrit mod kullanılmaz ve masaüstü ekran kartını uyutmaya çalışmaz.

- **Masaüstü GPU modunu değiştirmez.** Yalnız algılar ve kontrol panelinde gösterir.
- **Her iki mod birinci sınıf desteklenir.** Hyprland ortam değişkenleri ve kabuk, hangi kart etkinse ona göre kendiliğinden doğru çalışmalı; elle ayar gerekmemeli.
- **HDMI çıkışı NVIDIA kartına bağlı.** Masa profili dGPU modunu gerektirir. iGPU modunda HDMI takılırsa ne olduğu Aşama 4.0'da cihazda doğrulanır; ekran gelmiyorsa kabuk nedenini söyler.
- iGPU modunda efekt bütçesi daha dardır (odak dışı buzlu cam, hareketli duvar kâğıdı). Mobil profilin varsayılanları buna göre seçildi.

### MY-DOT ile ilişki

| Durum | Karar |
|---|---|
| Modeli başlatma ve durdurma | MY-DOT'un kendi arayüzünde; masaüstü karışmaz |
| Oyun modu açılırken model çalışıyor | Bildirim "kapatılsın mı?" diye sorar; onaylanırsa model durdurulur |
| Panel penceresi | Hyprland'de özel bir açılır alan (scratchpad) kuralı; MY-DOT'un koduna dokunulmaz |

Modelin çalışıp çalışmadığı, MY-DOT'un yerel sunucu adresi (`127.0.0.1:8080/health`) üzerinden anlaşılır. **4.0 bulgusu:** MY-DOT dışarıdan durdurma yolu sunmuyor (kendi API'si rastgele port ve çalıştırma başına anahtarla korunuyor). MY-DOT'a bir durdurma komutu eklenene kadar oyun modu bildirimi MY-DOT penceresini öne getirir; ayrıntı [05-temel-olcum.md](05-temel-olcum.md) §8.

## 6. Depo yapısı (öneri)

```
docs/            plan ve kararlar
tokens/          tasarım belirteçleri ve paletler
prototype/       Aşama 3 HTML prototipi
shell/           kabuk (QML)
hypr/            Hyprland Lua yapılandırması
apps/            kitty, zed tema şablonları
wallpapers/      seçki (lisansı uygun görseller)
profiles/        ekran ve güç profili tanımları
bin/             profil servisi, belirteç üretici, yardımcı betikler
install/         kurulum betiği ve paket listeleri
```

## 7. Kurulum mimarisi

Tek giriş noktası, alt komutlarla:

| Komut | İş |
|---|---|
| `plan` | Hiçbir şeyi değiştirmeden yapılacakları listeler: kurulacak paketler, eklenecek depolar, yazılacak dosyalar, etkinleşecek servisler |
| `install` | Planı uygular; önce yedek alır |
| `update` | Depodaki değişiklikleri uygular; yalnız farkı |
| `rollback` | Son (ya da seçilen) yedeğe döner |
| `doctor` | Kurulumu ve donanım varsayımlarını denetler |

Tasarım kararları:

- **Yapılandırma dosyaları depoya sembolik bağdır.** Depo güncellenince masaüstü güncellenir; geri alma bağı kaldırmaktan ibarettir.
- **Yedek:** üzerine yazılacak her yol, zaman damgalı bir dizine taşınır ve bir kayıt dosyasına işlenir. Geri alma bu kayıttan çalışır.
- **Yinelenebilirlik:** her adım önce mevcut durumu denetler; ikinci çalıştırma hiçbir şey değiştirmez.
- **Kök yetkisi:** yalnız paket kurulumu ve sistem servisleri için, tek bir açıkça gösterilen adımda istenir. Kullanıcı dizinindeki işler yetkisiz yapılır.
- **Üçüncü taraf depolar:** Hyprland Fedora'nın resmî deposunda yok. Gerekli COPR depoları `plan` çıktısında adlarıyla listelenir ve ayrıca onay istenir. Sürümler sabitlenir.
- **Kapsam dışı:** önyükleyici, disk bölümleri, EFI, Windows, çekirdek parametreleri. Betik bunlara dokunmaz.
- **NVIDIA sürücüsü:** betik sürücünün varlığını **denetler ve raporlar**; kurulumu ayrı, isteğe bağlı bir adımdır. Secure Boot kapalı kalacağı için modül imzalama kapsam dışıdır.
- **Gizlilik:** depoya kişisel bilgi, anahtar ya da makineye özgü gizli ayar girmez. Makineye özgü değerler depo dışında, yerel bir dosyada tutulur.

## 8. Performans bütçesi

Sayılar hedeftir. Temel ölçüm 2026-12-12'de alındı: bkz. [05-temel-olcum.md](05-temel-olcum.md). Pilde boşta güç henüz ölçülmedi.

| Ölçüt | Hedef |
|---|---|
| Kabuk, boştayken CPU | %1'in altı |
| Kabuk belleği | 300 MB'ın altında (GNOME'da `gnome-shell` 504 MB ölçüldü); oturum toplamı 600 MB'ın altında (GNOME'da yaklaşık 980 MB); sızıntı yok (8 saatlik kullanımda artış sınırlı) |
| Kare süresi | Dahili 120 Hz ve harici 200 Hz'de animasyon sırasında düşen kare gözle fark edilmez |
| Mobil profilde boşta güç tüketimi | Aynı koşulda GNOME'un ölçülen değerinden kötü değil |
| Oyun modunda kabuğun kare hızına etkisi | Ölçüm gürültüsü içinde |
| Giriş ekranından kullanılabilir masaüstüne | 3 s'nin altında. GNOME değeri 4.0'da ölçülemedi (oturumu kapatmak gerekir); 4.1'de aynı yöntemle ölçülür |

## 9. Riskler

| Risk | Etki | Önlem |
|---|---|---|
| Hyprland ve Quickshell COPR'dan geliyor | Güncelleme masaüstünü bozabilir | Sürüm sabitleme; `update` öncesi yedek; `doctor` ile sürüm denetimi |
| Hyprland'in Lua yapılandırması görece yeni | Belgeler ve örnekler az; API değişebilir | Yapılandırma küçük ve tek amaçlı dosyalara bölünür; kurulu sürümün örnek dosyası başvuru alınır |
| NVIDIA + Wayland + uyku | Uykudan dönüşte bozulma, titreme | Aşama 4'te ayrı test maddesi; bilinen çözümler `doctor` içinde denetlenir |
| İki GPU modu (iGPU / dGPU) | Bir modda çalışan ayar diğerinde bozulabilir | Her alt aşamanın kabulü iki modda da sınanır |
| iGPU modunda HDMI | Harici ekran gelmeyebilir | 4.0'da doğrulanır; kabuk nedenini bildirir |
| Dolphin (Qt) kabuktan farklı görünür | Bütünlük hissi zayıflar | Qt/KDE renk şeması belirteçlerden üretilir (onaylandı); biçim ve köşeler Dolphin'in kendi stilinde kalır |
| Odak dışı pencerelerde buzlu cam | 120/200 Hz'de kare düşmesi, pil tüketimi | Ölçülür; profil anahtarı; gerekirse bulanıklık kalitesi düşürülür |
| Oyuncu sekme animasyonu | Sık işlemlerde yorucu | Prototipte doz ayarı; belirteçte tek değer, kolay değişir |
| `tuned` ile `asusctl` aynı ayara yazar | Profiller birbirini ezer | Tek sahip belirlenir; Aşama 4'te cihazda doğrulanır |
| Anti-cheat (CS2 / VAC) | Hesap riski | Yalnız yaygın, bilinen araçlar (gamescope, MangoHud, gamemode); oyun sürecine müdahale eden hiçbir özel çözüm yok |
| Hareketli duvar kâğıdı | Sürekli GPU kullanımı | Pilde, oyun modunda ve tam ekranda durur |
| OLED ekran izi | Barın sürekli aynı yerde durması | Bar tam siyah; parlak öğeler az; istenirse piksel kaydırma |
| Kilit ekranı kabukta | Kabuk çökerse kilit davranışı | Oturum kilidi protokolü çökmede ekranı kilitli tutar; yine de ayrıca test edilir; yedek hyprlock |
| Açık mod | İki kat palet ve test | Açık mod ikincil; her aşamada koyu moddan sonra ele alınır |
| Tek kişi, uzun proje | Yarım kalma | Her aşama kendi başına kullanılabilir bir teslimat üretir |
