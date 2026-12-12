# 11 — Kilit ekranı

Durum (2026-12-12): kabuğun kendi kilit ekranı yazıldı ve Super + L'ye bağlandı. Pencere içi deneme oturumunda, **sahte doğrulama ayarlarıyla** sınandı. **Gerçek parolayla kilit açma ve klavyeden yazma henüz denenmedi**: parola yalnız kullanıcıda, deneme oturumuna tuş gönderen bir araç da yok.

Tasarımın kaynağı: `prototype/kilit.html`.

## 1. Parçalar

| Dosya | İş |
|---|---|
| `shell/kilit.qml` | Giriş noktası; **ayrı bir süreç** olarak çalışır. Oturum kilidi (`WlSessionLock`), PAM doğrulaması, boşta ekran kapatma, bildirim dosyasının okunması |
| `shell/lock/LockView.qml` | Bir ekrandaki görünüm: saat, tarih, takvim, hava, müzik, bildirimler, parola, açılış animasyonu |
| `hypr/bin/kilit.sh` | Başlatıcı. Super + L, boşta kalma, güç menüsü, Spotlight ve kontrol paneli hep bunu çağırır |
| `hypr/hyprlock.conf` | Yedek kilit ekranı (aynı palet) |

## 2. Güvenlik payı

Kilit ekranı asıl kabuktan ayrı bir süreçtir; kabuk yeniden yüklense ya da çökse kilit ayakta kalır.

- Kilit süreci **başlayamazsa, çökerse ya da kullanıcı F9'a basarsa** başlatıcı `hyprlock`'u çalıştırır. Hyprland'de `misc.allow_session_lock_restore` açıktır; yoksa çöken bir kilidin yerine yenisi geçemez.
- Başlatıcı çıkış koduna güvenmez: kilit süreci yalnız parola doğrulandığında bir işaret dosyası yazar. İşaret yoksa kilit açılmamış sayılır. (Denemede çıkış kodunun yanılttığı görüldü: F9 ile kapanış "başarılı" kod döndürüyordu.)
- Parola PAM'e doğrudan verilir (`/etc/pam.d/hyprlock`, yani `hyprlock`'un kullandığı ayar); bellekte tutulur, hiçbir yere yazılmaz.
- Kabuğun kilidini hiç kullanmamak için: `touch ~/.config/morningbliss/kilit-hyprlock`

**Takılırsa:** Ctrl + Alt + F3 ile metin ekranına geçin, giriş yapın, `pkill -f kilit.qml` çalıştırın, Ctrl + Alt + F1 (ya da F2) ile geri dönün; `hyprlock` ekranı gelmiş olur.

### Bilinen ödünleşim: kilit altında masaüstü

Açılış halkasının içinden masaüstünün görünmesi için Hyprland kilit altında da çizmeye devam eder (`misc.session_lock_xray`). Kilit ekranı kendi siyah zeminini çizdiği için normalde hiçbir şey görünmez. Ama kilit süreci çökerse, yedeği devralana kadar (denemede yarım saniyeden kısa) masaüstü görünür; iki kilit birden başarısız olursa görünür kalır (girdi yine kilitlidir). Ayarlar → Kilit ekranı → "Açılışta masaüstünü göster" kapatılırsa bu olmaz; açılış halkası o zaman siyah açılır.

## 3. Davranış

- **Müzik:** önce çalan Cider, yoksa çalan telefon (KDE Connect), yoksa çalan herhangi bir oynatıcı. Kilit sırasında çalıp duraklatılan şarkı ekranda kalır. Kapak, bulanıklaştırılıp arka plan olur.
- **Bildirimler:** asıl kabuk geçmişi oturumun geçici dizinine (`$XDG_RUNTIME_DIR/morningbliss-bildirimler.json`) yazar; kilit oradan okur. Yeni bildirim kapalı ekranı uyandırır. İçerik gizlenebilir ya da sütun kapatılabilir.
- **Ekran:** kilitledikten sonra 10 sn boşta kalınca kapanır (Ayarlar → Kilit ekranı). Bir tuş ya da fare uyandırır; uyandıran tuş parolaya yazılmaz.
- **Ekranı açık tut:** parola alanının altındaki düğme. Açıkken kilit ekranı ekranı kapatmaz, boşta kalma servisi de kapatmaz (`hypr/bin/ekran-kapat.sh` işarete bakar). Seçim hatırlanır.
- **Otomatik kilit:** 10 dakika kullanılmazsa `hypridle` kilitler.
- **Açılış:** parola alanı onay işaretine dönüşür ve halka yayılır; sonra içerik savrulur ve örtü parola alanından büyüyen bir halkayla açılır.

## 4. Deneme oturumunda doğrulananlar

| Sınama | Sonuç |
|---|---|
| Kilitleme ve görünüm (gerçek veriyle: Cider kapağı, hava, takvim, bildirimler) | Çalışıyor |
| Yazma, silme, yanlış parola (reddeden sahte PAM) | Noktalar, sallanma, "yanlış parola" ve F9 ipucu |
| Doğru parola (kabul eden sahte PAM) | Onay, halka, kilit açıldı; süreç temiz kapandı |
| 5 sn sonra ekran kapanması, girdiyle uyanma | Çalışıyor; gerçek ekranlar etkilenmedi |
| Başlatıcı: doğru parola | `hyprlock` başlamadı |
| Başlatıcı: F9 eşdeğeri | `hyprlock` devraldı |
| Başlatıcı: kilit süreci `kill -9` | `hyprlock` yarım saniyeden kısa sürede devraldı |

Girdi, deneme komutlarıyla verildi (`MB_LOCK_TEST=1` iken açılan `kilit` IPC hedefi); gerçek kilitte bu hedef kapalıdır.

## 5. Doğrulanmayanlar

- **Gerçek parolayla açma** ve PAM'in gerçek akışı (parmak izi varsa o da).
- **Klavyeden yazma:** tuşların kilit yüzeyine ulaştığı denenmedi.
- **İki ekran:** her ekrana ayrı yüzey çizilir; deneme oturumunda tek ekran vardı.
- **Açılışta gerçek masaüstünün görünmesi:** deneme oturumunun masaüstü boştu; halkanın açıldığı görüldü.
- **Boşta kalma (5 dk) ve uyku öncesi kilit:** `hypridle` yeni başlatıcıyı çağıracak şekilde ayarlandı, beklenmedi.
