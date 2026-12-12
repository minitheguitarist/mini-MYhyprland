# 07 — Kabuk (Aşama 4.2–4.5, ilk tur)

Durum (2026-12-12): prototipteki bileşenlerin tamamı gerçek kabuğa (Quickshell) ve Hyprland yapılandırmasına taşındı. Hepsi **pencere içinde çalışan deneme oturumunda** sınandı; gerçek oturumda, gerçek donanımda henüz denenmedi.

## 1. Bileşenler

| Bileşen | Dosya | Açılışı |
|---|---|---|
| Bar (alanlar, müzik ilerlemesi, saat, klavye, ağ, ses, pil) | `shell/Bar.qml` | Her zaman; tam ekranda ve oyun modunda gizlenir. Super + Shift + B üst ↔ sol |
| Kontrol paneli (Wi-Fi, Bluetooth, rahatsız etme, gece ışığı, ses, parlaklık, güç profili, müzik, bildirim geçmişi) | `shell/ControlPanel.qml` | Bar'ın sağ ucu ya da Super + N |
| Bildirimler | `shell/Notifs.qml`, `NotificationPopups.qml` | Sağ üstten kayar; en fazla üç kart |
| OSD (ses, parlaklık) | `shell/Osd.qml` | Değer değişince |
| Spotlight (uygulama, kabuk eylemi, hesap, web) | `shell/Spotlight.qml` | Super'e tek basış |
| Genel bakış (saat, takvim, sistem, müzik, 3×3 alan, uygulamalar) | `shell/Overview.qml` | Super + D |
| Masaüstü saati | `shell/Widgets.qml` | Ayarlardan açılıp kapanır |
| Güç menüsü | `shell/PowerMenu.qml` | Super + Shift + E |
| Ayarlar (görünüm, duvar kâğıdı, profiller, oyun, kısayollar) | `shell/Settings.qml` | Super + I |
| Performans göstergesi | `shell/PerfOverlay.qml` | Super + Shift + G |
| Duvar kâğıdı (dört sahne; hareketli / elle / güne göre) | `shell/Wallpaper.qml`, `WallpaperPaint.js` | Her zaman |
| Kilit ekranı | `shell/kilit.qml`, `shell/lock/`, `hypr/bin/kilit.sh`; yedeği `hypr/hyprlock.conf` | Super + L; 5 dakika boşta kalınca (bkz. 11-kilit-ekrani.md) |
| AI paneli (MY-DOT) | `hypr/mb/binds.lua`, `rules.lua` | Super + A |
| Oyun modu | `hypr/mb/game.lua`, `shell/Logic.qml` | Super + G; oyun açılınca kendiliğinden |
| Profiller (mobil, prizde, masa, çift ekran) | `hypr/mb/profile.lua`, `shell/Logic.qml` | Kendiliğinden; Super + Alt + D ayarı açar |

Ortak parçalar: `shell/Tokens.qml` (belirteçler), `Store.qml` (ayarlar ve arayüz durumu), `Sys.qml` (ses, pil, parlaklık, klavye, CPU/bellek/GPU, güç profili), `Media.qml`, `ui/` (ikon, etiket, anahtar, kaydırıcı, bölmeli seçim, karo, katman tabanı).

## 2. Deneme oturumunda doğrulananlar

- Her yüzey açılıyor ve QML hatası vermiyor; koyu ve açık mod, canlı doygunluk, bar üstte ve solda görüldü.
- Kontrol paneli gerçek veriyi gösteriyor (Wi-Fi, Bluetooth, ses, pil, güç profili, GPU modu).
- Genel bakışta pencereler doğru alanda, gerçek konum ve oranlarıyla görünüyor.
- Oyun modu: boşluk 0, animasyon kapalı, bar gizli; kapatınca değerler geri geliyor.
- Profil uygulayıcı: cam hafifletme ve geri alma çalışıyor.
- Palet, mod ve doygunluk değişimi oturum yeniden başlamadan uygulanıyor.
- Kilit ekranı açılıyor ve tasarlandığı gibi görünüyor.

## 3. Doğrulanamayanlar

Deneme oturumunda görülemedi; gerçek oturumda bakılmalı:

- **Kilidi açma.** Parola girmek gerektiği için denenmedi. Kilit, `hyprlock`'un kendi PAM akışını kullanıyor.
- **Gerçek bildirimler.** Deneme oturumunda bildirim sunucusu GNOME'da kalıyor; kartlar yalnız kabuğun kendi deneme bildirimiyle görüldü.
- **Kısayolların tuşla tetiklenmesi.** Aynı komutlar doğrudan çağrılarak sınandı; tuş bağlamaları yapılandırma denetiminden geçti ama basılmadı. Super'e tek basış özellikle denenmeli.
- **Profil geçişleri.** Pil/priz, kapak, harici ekran, 60 Hz'e inme: yalnız mantık ve Hyprland çağrısı sınandı.
- **Oyun algılama ve MY-DOT sorusu.** Oyun açılmadı; MY-DOT çalıştırılmadı.
- **AI paneli.** MY-DOT penceresinin sınıf adı tahmine dayalı (`my-dot`, `MY-DOT`, `dev.mydot.assistant`).
- **Hareketli duvar kâğıdının ve odak dışı camın maliyeti**, 120/200 Hz'de animasyon hissi.
- **Gece ışığı, parlaklık tuşları, medya tuşları, ekran görüntüsü, boşta kalma.**

## 4. Prototipten bilinçli sapmalar

- **Hava durumu** sonradan eklendi; konum kullanıcı seçince çalışır (bkz. 08-kurulum-ve-yazi.md §4).
- **Kilit ekranı kabuğun değil `hyprlock`'un.** Kabuk kilidi çökerse oturum kilitli kalır; denenmeden bu riske girilmedi. Görünüm belirteçlerden üretiliyor.
- **Genel bakışta canlı pencere görüntüsü yok;** uygulama ikonu ve başlık gösteriliyor (daha ucuz, daha sağlam).
- **Performans göstergesinde kare hızı yok;** MangoHud kurulu değil.
- **Hareketli duvar kâğıdı** çizimi yeniden hesaplamaz; aynı çizim yavaşça kayar ve nefes alır.
- **Spotlight dosya aramıyor.**
- **Yalnız yerleşim A** (genel bakış ve widget) taşındı.
- **Tasarım laboratuvarı** taşınmadı; karşılığı ayar ekranı.
- **Kitty, Zed ve Dolphin temaları** sonradan eklendi (bkz. 08-kurulum-ve-yazi.md).

## 5. Eklenenler

Prototipte olmayan, masaüstünde gerekli olanlar: pano geçmişi kaydı (`cliphist`), ekran görüntüsü (Super + Shift + S bölge, Print tüm ekran; panoya), boşta kalma (`hypridle`: 5 dk kilit, 6 dk ekran kapanır; uyku tetiklenmez), acil çıkış (Super + Ctrl + Shift + E).

## 5b. Ekran ayarları (sonradan)

Ayarlar → Ekranlar: her ekran için yenileme hızı, harici ekran için dahili ekrana göre konum (solda, sağda, üstte, altta). Tercihler ekranın tanımına göre saklanır ve ekran takıldığında, yapılandırma yenilendiğinde yeniden uygulanır (`mb.profile`). Pilde 60 Hz profili dahili ekrandaki seçimin önündedir. Gerçek donanımda 1080p harici ekranla (DP) 60 ↔ 120 Hz ve sağ ↔ sol geçişi doğrulandı. Monitörün EDID'inde bulunup sistemin listeye almadığı kipler (`edid-decode` ile okunur) elle tanımlı kip olarak sunulur: bir çevirici üzerinden bağlanan 144 Hz monitörde 144 Hz böyle seçilebildi.

## 5c. Sistem tepsisi (sonradan)

Bar'da hava durumunun solunda, arka planda çalışan uygulamaların simgeleri (`Quickshell.Services.SystemTray`). Sol tık uygulamayı öne getirir, sağ tık uygulamanın kendi menüsünü kabuğun görünümüyle açar (`shell/TrayMenu.qml`, alt menüler satırın altında açılır), orta tık ikincil eylem, tekerlek uygulamaya iletilir. Kabuk tepsi sunucusunu kendisi kaydeder; kabuktan önce açılmış bazı uygulamalar simgelerini ancak yeniden başlatılınca gösterir.

## 6. Sistemde değişenler

- `~/.config/hypr` ve `~/.config/quickshell/morningbliss` depoya bağlı (bkz. 06-iskelet.md §5).
- Kabuk ayarlarını `~/.local/state/quickshell/` altında kendi dosyasında tutar.
- Paket kurulmadı, sistem servisi değişmedi, root kullanılmadı.
