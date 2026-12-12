# 03 — Yol haritası

Durum: **öneri, onay bekliyor.**

Dayanak: [01-kesif.md](01-kesif.md), [02-mimari.md](02-mimari.md).

## Genel kurallar

- Her aşama, bir öncekinin kabul kriterleri karşılanıp kullanıcı onayı alınmadan başlamaz.
- Aşama 4 başlayana kadar çalışan sisteme dokunulmaz: paket kurulmaz, `~/.config` değişmez, servis değişmez, kök yetkisi kullanılmaz.
- Açık yetki olmadan commit ve push yapılmaz.
- Her aşama, tek başına işe yarayan bir teslimat üretir.

## Özet

| Aşama | Ad | Çıktı | Sisteme dokunur mu |
|---|---|---|---|
| 1 | Keşif | `01-kesif.md` | Hayır — **tamamlandı** |
| 2 | Plan | Bu üç belge | Hayır — **onay bekliyor** |
| 3 | HTML prototipi | Etkileşimli tarayıcı prototipi, onaylı belirteçler | Hayır |
| 4.0 | Temel ölçüm ve doğrulama | Ölçüm raporu, doğrulanmış donanım varsayımları | Yalnız okuma |
| 4.1 | İskelet | Hyprland + kabuk iskeleti, belirteç üretici | Evet (ayrı yetkiyle) |
| 4.2 | Günlük kabuk | Bar, kontrol paneli, bildirimler, başlatıcı | Evet |
| 4.3 | Profiller ve güç | Dört ekran profili, mobil ayarları | Evet |
| 4.4 | Genel bakış, widget'lar, kilit | Tam ekran genel bakış, kilit, güç menüsü | Evet |
| 4.5 | Oyun | Oyun modu, performans göstergesi | Evet |
| 4.6 | Uygulama temaları ve açık mod | Kitty, Zed, açık paletler | Evet |
| 5 | Kurulum otomasyonu ve kalite | Kurulum betiği, test raporu | Evet (temiz kurulumda) |

---

## Aşama 3 — HTML prototipi

**Hedef.** Tasarımı gerçek kod yazmadan, tarayıcıda deneyimleyerek onaylamak.

**Kapsam.**

- Tam ekran bir masaüstü sahnesi: duvar kâğıdı, yüzen bar, döşenmiş pencereler.
- Etkileşimli bileşenler: bar (üst ve sol konum), kontrol paneli, bildirimler, Spotlight araması, tam ekran genel bakış, widget'lar, AI paneli, kilit ekranı, güç menüsü, OSD, ayar ekranı.
- Davranışlar: pencere açma/kapama, çalışma alanı geçişi, odak değişiminde buzlu cam, klavye kısayolları (tarayıcının izin verdiği ölçüde).
- Durum anahtarları: ekran profili, pil/priz, oyun modu, koyu/açık, duvar kâğıdı ve paleti.
- Karşılaştırma araçları: doygunluk (yumuşak / canlı), sekme dozu, köşe ve boşluk değerleri canlı değiştirilebilir.

**Bağımlılıklar.** Bu planın onayı. Duvar kâğıdı seçkisinin ilk hâli (kullanıcıdan ya da lisansı uygun kaynaklardan).

**Teslimatlar.**

- `prototype/` altında, sunucu gerektirmeden açılan prototip.
- `tokens/` altında belirteç ve en az üç duvar kâğıdı paleti.
- `docs/04-tasarim-kararlari.md`: prototipte onaylanan değerlerin kaydı.

**Riskler.**

| Risk | Önlem |
|---|---|
| Tarayıcı animasyonu, 120/200 Hz'deki Hyprland hissini birebir vermez | Prototip karakteri ve yerleşimi onaylatır; son ayar Aşama 4.1'de gerçek cihazda yapılır |
| Tarayıcıdaki bulanıklık, Hyprland'in bulanıklığından farklı görünür | Cam kararı "var/yok ve nerede" düzeyinde verilir; yoğunluk cihazda ayarlanır |
| Prototipte kolay, gerçekte pahalı efektler | Her efekt `02-mimari.md` bütçesine göre işaretlenir |
| Yineleme uzar | Her turda değişiklik listesi; açık konular kapandığında aşama biter |

**Kabul kriterleri.**

- `01-kesif.md` içindeki "prototipte karara bağlanacaklar" listesinin her maddesi için kayıtlı bir karar var.
- Kullanıcı prototipi dahili OLED'de ve harici monitörde incelemiş ve onaylamış.
- Koyu modda bütün bileşenler onaylı; açık modda en az bar, kontrol paneli ve bir pencere görülmüş.
- Belirteç dosyası, prototipin okuduğu tek renk ve ölçü kaynağı.

---

## Aşama 4 — Gerçek masaüstü

Ayrıca yetkilendirilecek. Alt aşamalara bölünmüştür; her biri sonunda kullanılabilir bir masaüstü bırakır.

**Ortak kural.** Geliştirme, mevcut `~/.config` içeriğine dokunmadan yapılır: mevcut dosyalar önce yedeklenir; yapılandırma depodan bağlanır. Her alt aşama sonunda geri dönüş yolu denenir.

### 4.0 — Temel ölçüm ve doğrulama

**Hedef.** Varsayımları gerçek cihazda sınamak ve karşılaştırma için sayı toplamak.

**Kapsam.**

- Mevcut GNOME oturumunda boşta güç tüketimi, bellek ve açılış süresi ölçümü.
- iGPU ve dGPU modlarının her birinde hangi ekran çıkışlarının çalıştığı (özellikle iGPU modunda HDMI).
- GPU modunun kabuktan nasıl algılanacağı.
- `tuned` ve `asusctl`'in hangi ayarların sahibi olacağı.
- Kurulu Hyprland ve Quickshell sürümlerinin yetenekleri (oturum kilidi, jestler, Lua API).

**Teslimat.** `docs/05-temel-olcum.md`; `02-mimari.md` performans bütçesinin gerçek sayılarla güncellenmesi.

**Kabul kriterleri.** `01-kesif.md` açık konularındaki donanım soruları cevaplanmış; bütçe tablosunda "belirlenecek" yazan satır kalmamış.

### 4.1 — İskelet

**Hedef.** Boş ama doğru bir masaüstü: pencere yönetimi, kısayollar, animasyonlar ve belirteç akışı çalışıyor.

**Kapsam.** Hyprland Lua yapılandırması (düzen, kısayollar, jestler, animasyon eğrileri, pencere kuralları, ekran başına çalışma alanları, US/TR düzeni); oturum başlatma; belirteç üretici; duvar kâğıdı (sabit mod); kabuğun boş iskeleti.

**Bağımlılıklar.** Aşama 3 onayı, 4.0 sonuçları.

**Riskler.** Lua yapılandırma API'sindeki belirsizlikler; NVIDIA'da ilk açılış sorunları.

**Kabul kriterleri.**

- Giriş ekranından oturum açılıyor; her iki ekranda doğru çözünürlük, yenileme hızı ve ölçek; bulanık pencere yok.
- `01-kesif.md` kısayol tablosunun tamamı çalışıyor.
- Üç parmak jestiyle çalışma alanı geçişi çalışıyor.
- Belirteçte bir renk değişince Hyprland kenarlıkları yeniden başlatmadan güncelleniyor.
- GNOME oturumu bozulmamış; geri dönüş denenmiş.

### 4.2 — Günlük kabuk

**Hedef.** GNOME'a dönmeden bir iş günü geçirilebilir.

**Kapsam.** Bar (üst/sol, müzik ilerlemesi, düzen göstergesi), kontrol paneli (Wi-Fi, Bluetooth, ses, parlaklık), bildirimler (sağ üst, geçmiş, sessize alma), Spotlight araması, OSD, pano geçmişi, ekran görüntüsü, yetki istemi, ekran paylaşımı.

**Riskler.** Ağ ve Bluetooth arayüzlerinin kapsamı büyür; başlatıcıda dosya araması için dizinleme maliyeti.

**Kabul kriterleri.**

- Wi-Fi ağına bağlanma, Bluetooth cihazı eşleme, ses çıkışı değiştirme terminal açmadan yapılabiliyor.
- Bildirimler geliyor, geçmişte duruyor, sessize alınabiliyor.
- Arama kutusu uygulama açıyor, dosya buluyor, hesap yapıyor, web araması başlatıyor.
- Tarayıcıdan ekran paylaşımı çalışıyor.
- Kabuk boşta CPU bütçesinin içinde; 8 saatlik kullanımda bellek artışı sınırlı.
- Kullanıcı bir tam günü bu oturumda geçirmiş.

### 4.3 — Profiller ve güç

**Hedef.** İki birincil profil özenli, iki ikincil profil sorunsuz.

**Kapsam.** Profil servisi; ekran tak-çıkar ve kapak davranışı; mobil profil anahtarları ve ayar ekranı; güç profili entegrasyonu; GPU modu göstergesi; boşta kalma ve uyku; hareketli ve güne göre otomatik duvar kâğıdı modları.

**Riskler.** NVIDIA ile uykudan dönüş; kapak kapalıyken harici ekranla uyku davranışı; GPU modunun yeniden başlatma istemesi.

**Kabul kriterleri.**

- HDMI takılıp kapak kapatılınca masa profili, çıkarılınca mobil profil kendiliğinden geliyor; pencereler kaybolmuyor.
- Mobil profil anahtarlarının her biri ayar ekranından tek tek açılıp kapanıyor ve yeniden başlatmada korunuyor.
- Masaüstü iGPU ve dGPU modlarının ikisinde de elle ayar olmadan açılıyor; kontrol paneli etkin modu doğru gösteriyor.
- iGPU modunda, mobil profilde boşta güç tüketimi 4.0'daki GNOME ölçümünden kötü değil.
- Her dört profilde uyku ve uyanma art arda 10 kez sorunsuz.
- Duvar kâğıdı modları arasında geçiş çalışıyor; palet her seferinde bütün bileşenlerde güncelleniyor.

### 4.4 — Genel bakış, widget'lar, kilit

**Kapsam.** Tam ekran genel bakış; masaüstü widget'ları; kilit ekranı; güç menüsü; AI paneli (MY-DOT penceresi için açılır alan).

**Riskler.** Genel bakışta canlı pencere önizlemelerinin maliyeti; kilit ekranının güvenliği.

**Kabul kriterleri.**

- Genel bakış, bütçedeki kare süresi içinde açılıyor; pencere seçme ve alanlar arası taşıma çalışıyor.
- Kilit ekranı: kabuk süreci öldürüldüğünde oturum açılmıyor; yanlış parolada açılmıyor; uykudan dönüşte kilitli geliyor.
- AI paneli kısayolla açılıp kapanıyor; kapatınca MY-DOT süreci ve durumu korunuyor.

### 4.5 — Oyun

**Kapsam.** Oyun modu (otomatik ve elle), performans göstergesi, bildirim özeti, model belleği sorusu, tam ekranda bar gizleme, dahili ekranda HDR değerlendirmesi.

**Riskler.** Oyun algılamada yanlış tetikleme; anti-cheat; 200 Hz'de değişken yenileme hızı davranışı.

**Kabul kriterleri.**

- Bir Proton oyunu, CS2 ve bir emülatör her iki ekranda açılıyor; oyun modu kendiliğinden devreye giriyor ve çıkışta eski durum geri geliyor.
- MY-DOT modeli çalışırken oyun açılınca bildirim soruyor; onayda model duruyor, rette dokunulmuyor.
- Oyun modunda kabuğun kare hızına etkisi ölçüm gürültüsü içinde (açık/kapalı karşılaştırması kayıtlı).
- Harici ekranda 200 Hz, dahili ekranda 120 Hz doğrulanmış.
- Oyun sürecine müdahale eden hiçbir özel bileşen yok; kullanılan araçlar listelenmiş.

### 4.6 — Uygulama temaları ve açık mod

**Kapsam.** Kitty ve Zed temaları (belirteçten üretim); açık paletler; koyu/açık geçişi.

**Kabul kriterleri.**

- Duvar kâğıdı değişince Kitty, Zed ve Dolphin renkleri de değişiyor.
- Açık moda geçiş tek eylemle bütün bileşenleri değiştiriyor; okunamayan metin yok.

---

## Aşama 5 — Kurulum otomasyonu ve kalite

**Hedef.** Temiz bir Fedora kurulumunda tek komutla, elle ayar gerektirmeden aynı masaüstü.

**Kapsam.** `plan`, `install`, `update`, `rollback`, `doctor` komutları; paket ve depo listeleri; yedek kaydı; kullanım belgesi.

**Bağımlılıklar.** Aşama 4'ün tamamı. Test için sanal makine ve gerçek cihazda en az bir temiz kurulum.

**Riskler.**

| Risk | Önlem |
|---|---|
| Sanal makinede NVIDIA, GPU modları ve pil sınanamaz | Donanıma bağlı maddeler gerçek cihazda, kullanıcının bir sonraki formatında sınanır |
| COPR depolarının kaybolması ya da bozulması | Sürüm sabitleme; `plan` içinde depo erişim denetimi; kaynaktan derleme yedek yol olarak belgelenir |
| Fedora sürüm yükseltmesi | Desteklenen sürüm betikte denetlenir; başka sürümde açıkça durur |

**Kabul kriterleri.**

- Temiz Fedora'da `install` sonrası, yeniden başlatmanın ardından masaüstü **hiçbir elle ayar olmadan** kullanılabilir: ölçekler, kısayollar, klavye düzeni ve profiller doğru.
- `plan` hiçbir şeyi değiştirmiyor; çıktısı `install`'ın yaptıklarıyla birebir örtüşüyor.
- `install` ikinci kez çalıştırıldığında hiçbir değişiklik yapmıyor.
- `rollback` sonrası önceki yapılandırma dosyaları bayt düzeyinde aynı.
- Betik önyükleyiciye, disk bölümlerine ve Windows'a dokunmuyor (kod incelemesi ve test ile doğrulanmış).
- Depoda kişisel bilgi, anahtar ya da gizli ayar yok (tarama ile doğrulanmış).
- Bir hafta günlük kullanımda kabuk çökmesi yok; görülen sorunlar kayıtlı.
- `02-mimari.md` performans bütçesinin her satırı ölçülmüş ve kayıtlı.

---

## Onay noktaları

| Nokta | Onaylanan |
|---|---|
| Plan onayı (şimdi) | Bu üç belge; özellikle kabuk teknolojisi önerisi ve aşama sırası |
| Prototip onayı | Tasarım; Aşama 4 için ayrı yetki |
| Her 4.x sonu | Kabul kriterleri; bir sonraki alt aşama |
| Kurulum betiğinin ilk gerçek çalıştırılması | `plan` çıktısı |
| Her commit ve push | Ayrı ayrı |
