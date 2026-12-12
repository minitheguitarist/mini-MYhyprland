# 04 — Tasarım kararları (prototip)

Durum: **taslak — prototipte inceleme bekliyor.** Bu belge Aşama 3 prototipinin (`prototype/`) dayandığı değerleri ve verilen ara kararları kaydeder. "Açık konular" bölümündeki maddeler kullanıcı prototipi inceleyip laboratuvar panelinden "Kararları kopyala" çıktısını paylaştıkça kapanacak.

Dayanak: [01-kesif.md](01-kesif.md), [02-mimari.md](02-mimari.md), [03-yol-haritasi.md](03-yol-haritasi.md).

## 1. Belirteç şeması

Tek kaynak `tokens/`. Prototip yalnız üretilmiş `prototype/tokens.generated.js` dosyasını okur; CSS ve JS içinde sabit renk ya da ölçü yoktur.

```
tokens/
  base.json            moddan bağımsız: yazı, köşe, boşluk, boyut, bulanıklık, gölge, hareket, katman sırası, laboratuvar renkleri
  palettes/<id>.json   duvar kâğıdı başına: sahne türü, otomatik saat aralığı, duvar kâğıdı renkleri, koyu/açık renk setleri
  build.mjs            bağımlılıksız Node 22: doğrular, birleştirir, kontrast raporu basar, tokens.generated.js yazar
```

**Anahtar biçimi.** Düz, noktalı, anlamsal anahtarlar (`radius.window`, `surface.base`, `motion.spring.bouncy.dampingRatio`). İç içe nesne yok; böylece QML, Hyprland Lua, Kitty, Zed ve KDE üreticileri aynı anahtarı doğrudan eşleyebilir. CSS adı: noktalar `-`, camelCase kebab olur (`surface.shellRaised` → `--surface-shell-raised`).

**Birimler.** `base.json` sayıları birimsizdir; birimi hedef üretici ekler. Prototipte: `font.size.*`, `radius.*`, `space.*`, `gap.*`, `bar.*`, `size.*`, `blur.*`, `shadow.*.{y,blur,spread}` → px; `motion.duration.*` → ms; geri kalanlar olduğu gibi.

**base.json grupları.**

| Grup | Örnek anahtarlar | Not |
|---|---|---|
| `font.*` | `font.family.sans`, `font.size.md` (13.5), `font.weight.*`, `font.tracking.*`, `font.leading.*` | Sistem yazı yığını: Inter → Adwaita Sans → Noto Sans |
| `radius.*` | `radius.window` 13, `radius.bar` 13, `radius.panel` 22, `radius.card` 16, `radius.control` 11, `radius.chip` 7, `radius.pill` | 12–14 px aralığının ortası |
| `space.1–9`, `gap.*` | `gap.inner` 8, `gap.outer` 10 | 8–10 px aralığı |
| `bar.*` | `bar.thickness` 34, `bar.offset` 6 | Bar kenardan 6 px kopuk |
| `size.*` | `size.panel.width`, `size.iconStroke` 1.6, `size.hairline`, `size.control` … | Bileşen ölçüleri |
| `blur.*`, `glass.*` | `blur.glass` 26, `glass.opacity` 0.6, `glass.saturate` 1.5, `glass.reducedFactor` 0.45 | Yalnız odak dışı pencereler |
| `shadow.*` | `shadow.window.{y,blur,spread}`, `shadow.panel.*` | Renk paletten (`shadow.color`) |
| `motion.*` | `motion.spring.bouncy.{stiffness,dampingRatio,mass}` 260/0.6/1, `motion.spring.small.stiffness` 520, `motion.bounce.*`, `motion.duration.*`, `motion.wallpaper.*`, `motion.refresh.mobileHz` | Bkz. §4 |
| `layer.*` | `layer.windows` 20, `layer.bar` 30 … `layer.lab` 100 | Katman sırası |
| `lab.*` | `lab.surface`, `lab.accent` … | Laboratuvar paneli; paletten bağımsız |
| `fixed.*` | `fixed.black`, `fixed.white`, `fixed.nightLight` | Moddan ve paletten bağımsız sabitler |

**Palet dosyası.**

```json
{
  "id": "seher", "name": "Seher", "description": "…", "scene": "satin",
  "autoHours": { "from": 6, "to": 11 },
  "wallpaper": { "soft": { …16 anahtar… }, "vivid": { …yalnız değişenler… } },
  "modes": {
    "dark":  { "soft": { …44 anahtar… }, "vivid": { …yalnız değişenler… } },
    "light": { "soft": { …44 anahtar… }, "vivid": { …yalnız değişenler… } }
  }
}
```

**Doygunluk kararı:** `soft` tam settir; `vivid` yalnız değişen anahtarları içeren bir **yamadır** (vurgular, cam parıltısı, odak halkası, duvar kâğıdı renkleri). `build.mjs` yamayı birleştirip her palet için dört tam set üretir (`sets.dark.soft`, `sets.dark.vivid`, `sets.light.soft`, `sets.light.vivid`); tüketiciler birleştirme mantığı bilmek zorunda değildir. Gerekçe: canlı/yumuşak karşılaştırması yüzeyleri ve metin kademelerini değiştirmemeli, yalnız rengin "sesini" değiştirmeli; yama bunu yapısal olarak garanti eder.

**Renk anahtarları (her set, 44 adet).**

| Grup | Anahtarlar |
|---|---|
| Yüzey | `surface.shell` (koyu modda `#000000`), `surface.shellRaised`, `surface.shellHover`, `surface.base` (pencere içi), `surface.raised`, `surface.overlay`, `surface.sunken` |
| Metin | `text.primary`, `text.secondary`, `text.tertiary`, `text.onAccent` |
| Vurgu | `accent.primary`, `accent.secondary`, `accent.tertiary`, `accent.warm` (pastel dolgular), `accent.ink` (yüzey üstünde vurgu rengi metin) |
| Kenar, cam | `border.subtle`, `border.strong`, `glass.tint`, `glass.edge` (kenar ışığı), `glass.sheen` |
| Durum | `state.success`, `state.warning`, `state.danger`, `state.info`, `focus.ring`, `shadow.color`, `wallpaper.scrim` |
| Terminal | `ansi.black` … `ansi.white`, `ansi.brightBlack` … `ansi.brightWhite` (16) — Kitty ve Zed sözdizimi bunlardan |

**Duvar kâğıdı anahtarları (16).** `wallpaper.sky.0–3` (zemin gradyanı), `wallpaper.ribbon.0–2` (saten şeritler), `wallpaper.highlight`, `wallpaper.shade`, `wallpaper.glass.tint`, `wallpaper.glass.edge`, `wallpaper.iris.0–2` (yanardöner cam), `wallpaper.ink`, `wallpaper.inkSoft` (duvar kâğıdının doğrudan üstündeki metin: kilit saati, masaüstü saati).

**Doğrulama.** `build.mjs` her çalışmada anahtar kümelerinin bütün paletlerde aynı olduğunu, renklerin `#RRGGBB`/`#RRGGBBAA` olduğunu, yamaların var olan anahtarlara işaret ettiğini denetler ve kontrast raporu basar. Şu anki değerlerde 16 setin hepsinde `text.primary/secondary/tertiary` ve `accent.ink`, `surface.shell/base/raised` üzerinde **≥ 4.5:1** (en düşük: `text.tertiary` / `surface.base` = 5.2:1); `text.onAccent` / `accent.primary` da ≥ 4.5:1.

## 2. Paletler

| id | Ad | Sahne | Güne göre | Karakter |
|---|---|---|---|---|
| `seher` | Seher | `satin` — çapraz akan üç saten şerit + ince cam iplik | 06–11 | Şeftali → pembe → lavanta → gök mavisi; ana vurgu pembe |
| `ayaz` | Ayaz | `ribbon` — sakin zemin, ortadan geçen geniş berrak cam şerit, sedefli yansıma | 11–16 | Lavanta-mavi; ana vurgu gök mavisi |
| `kivrim` | Kıvrım | `scurve` — dikey S kıvrımı, kenarında ince cam ışığı | 16–20 | Şeftali-lavanta-mavi; ana vurgu şeftali |
| `sedef` | Sedef | `liquid` — pembe-mor zeminde yanardöner sıvı cam dalga | 20–06 | Pembe-mor; ana vurgu orkide |

Duvar kâğıtları tamamen prosedüreldir (Canvas 2D, `prototype/scripts/wallpaper.js`); depoda görsel dosyası yoktur. devicePixelRatio'ya göre çizilir.

## 3. Kısayollar

01-kesif.md §3.3 tablosu olduğu gibi uygulandı. Tuşu belirlenmemiş eylemler için öneriler:

| Eylem | Öneri | Gerekçe |
|---|---|---|
| İmlecin altındaki pencereyi odakla + tam ekran | Super+Shift+F | Super+F'nin "imleç" varyantı |
| Klavye düzeni geçişi | Super+Shift+Space | GNOME'dan gelen alışkanlık Super+Space'tir ama o tuş yüzen/döşemeye ayrıldı; Shift varyantı en yakın |
| AI paneli | Super+A | "AI"; çakışma yok |
| Performans göstergesi | Super+Shift+G | Oyun modunun yanında |
| Oyun modu | Super+G | "Game" |
| Barı üst ↔ sol taşıma | Super+Shift+B | Seyrek eylem, Shift'li |
| Kontrol paneli + bildirimler | Super+N | "Notifications" |
| Ayarlar | Super+I | GNOME/Windows alışkanlığı; Super+Shift+I bölme yönü olarak kalır |
| Güç menüsü | Super+Shift+E | i3/sway "exit" alışkanlığı; Super+E dosya yöneticisi |
| Odak: sonraki / önceki pencere | Super+J / Super+K | Super+←/→ alan geçişine, Super+L kilide ayrılmış; H/J/K/L yön odağı L ile çakışacağı için J/K sıra odağı seçildi. Super+Tab de çalışır (GNOME altında yakalanır) |
| Ses | Super+Shift+↑/↓ | Parlaklığın Shift varyantı |
| Kısayol yardımı | ? ve Super+/ | |

Ek kararlar:

- **Super+Shift+1–9 taşır ve pencereyle birlikte gider; Super+Alt+1–9 sessizce taşır.** Tablo ikisini "taşı" ve "alternatif" olarak veriyordu; iki farklı davranış en yararlı ayrım.
- **Super tek basış → Spotlight:** yalnız Super'e başka tuş ya da tıklamaya karışmadan basılıp bırakıldığında.
- **Tarayıcıya özgü:** Alt da Super sayılır; "Super+Alt" eylemleri Ctrl+Alt ile. Hyprland'de bu takma adlar olmayacak.

## 4. Verilen tasarım kararları ve gerekçeleri

**Hareket — tek karakter, gerçek yay.** Kapalı biçimli sönümlü yay çözümünden CSS `linear()` eğrisi üretilir (`core.js › springCurve`); WAAPI ve CSS geçişleri aynı eğriyi kullanır. Karakter tek değerle belirlenir: sönüm oranı ζ. Varsayılan ζ = 0.6, sertlik 260 → yaklaşık **%9 taşma, ~610 ms** oturma. Küçük öğeler (anahtar, bar hapı, OSD) aynı ζ ile daha sert yay (520) kullanır: aynı karakter, daha kısa süre. "Sekme dozu" 0–1 arasında ζ'yı 0.95 (taşma yok) ile 0.36 (belirgin) arasında doğrusal eşler. Hyprland bezier eğrisi kullandığı için oradaki karşılık yaklaşık olacak; QML `SpringAnimation` doğrudan eşlenir.

**Kabuk yüzeyleri opak siyah, cam yalnız vurgu.** Bar, panel, bildirim, OSD, arama, ayarlar `surface.shell` (koyu modda `#000000`). Liquid Glass yalnız iki yerde: odak dışı pencerelerin buzlu camı ve kabuk yüzeylerinin üst kenarındaki 1 px ışık (`glass.edge`). Genel bakışın arka planı bulanık bir örtüdür; maliyet listesinde işaretli.

**Odak.** Odaktaki pencere opak (`surface.base`) ve paletin üç vurgusundan oluşan 2 px gradyan kenarla işaretlenir. Odak dışı pencere: `glass.tint` %60 + 26 px bulanıklık + doygunluk 1.5. Geçişte opak katman solar; bulanıklık solma bitince kalkar (kesik görünmesin diye).

**Odak imleci izler (karar, 2026-12-12).** İmleç hangi pencerenin üzerindeyse o etkindir; tıklama gerekmez (Hyprland `follow_mouse = 1`). Ayarlar › Görünüm'de kapatılabilir. Prototipte imleç hareketiyle tetiklenir; sürükleme sırasında tetiklenmez.

**Bildirimler.** Opak siyah, büyük köşeli (22 px) kartlar; sağ üstten yayla kayar, en fazla 3 kart yığılır, diğerleri yerine yayla kayar (FLIP). Geçmiş kontrol panelinin altında. Rahatsız etme açıkken gelenler yalnız geçmişe gider.

**Bar.** Üstte: solda genel bakış düğmesi + alanlar, ortada saat, sağda müzik (ekolayzer + gradyan ilerleme çizgisi + çizgi üzerinde gezinen parıltı), klavye düzeni, ağ/ses/pil, bildirim. Solda: aynı içerik dikey; müzik ilerlemesi dikey çizgi. Konum değişimi: bar solar, yeni kenardan yayla girer, pencereler yeni alana yayla yerleşir. Etkin alan hapı yalnız transform ile kayar.

**Açık mod.** Kabuk yüzeyleri açık ve opak; vurgu dolguları pastel kalır, vurgu rengindeki metin için ayrı koyu ton (`accent.ink`) kullanılır.

**Masaüstü widget'ları.** Yalnız etkin alan boşken görünür. Kartlar kabukla aynı opak siyah; büyük saat duvar kâğıdının doğrudan üstünde, paletin `wallpaper.ink` tonunda.

**Profiller (02-mimari.md §5).** Ekran ekseni ve güç ekseni ayrı tutuldu; yalnız-dahili ekranda pil ↔ priz geçişi Mobil ↔ Prizde profilini değiştirir. Profil değişince güç profili varsayılanı uygulanır (mobil: tasarruf, masa: performans, diğerleri: dengeli). Mobil profil anahtarları yalnız Mobil profilde uygulanır:
- *60 Hz:* yay eğrileri 60 Hz basamaklı üretilir (120 Hz ekranda bile 60 Hz hareket görünür).
- *Hareketli duvar kâğıdı durur:* pilde hareketli mod donar.
- *Cam ve gölge azalır:* bulanıklık ve saydamlık `glass.reducedFactor` ile azalır, gölgeler kalkar. Animasyonlar kalır.

Prototip, bütün efektler görünsün diye **Prizde, dahili** profiliyle açılır.

**Oyun modu.** Boşluklar 0, bar gizli, odak halkası ve cam kapalı, kabuk animasyonları 0 ms, hareketli duvar kâğıdı durur, bildirimler kuyruğa alınır ve çıkışta tek özet bildirimi gelir. MY-DOT modeli çalışıyorsa sessizliği delen tek bildirim "kapatılsın mı?" sorusudur. "Oyun (demo)" uygulaması açılınca oyun modu kendiliğinden açılır, kapanınca kapanır.

**GPU modu.** Yalnız gösterge (kontrol paneli, ayarlar, sistem widget'ı). Laboratuvardaki iGPU/dGPU seçimi yalnız benzetim içindir: iGPU'da MY-DOT modeli başlatılamaz, masa/çift profiline geçince "HDMI NVIDIA'ya bağlı" uyarısı çıkar.

**Hareketli duvar kâğıdı.** Sahne bir kez katmanlara çizilir (zemin, her saten şerit, cam + gren) ve katmanlar 70 saniyelik periyotla çok yavaş kayar/döner; her karede yeniden çizim yapılmaz. Gerekçe: test tarayıcısında 2880×1800 tam çizim kare başına ~170 ms sürdü; katman kaydırma yalnız birleştirici işidir.

**Prototipe özgü pencere çubuğu.** Hyprland pencerelerinde başlık yok. Fare erişimi için pencerenin üst kenarına gelince ya da sağ tıkla kapsül biçimli bir çubuk çıkar (yüzen, bölme yönü, tam ekran, taşı, kapat). Gerçek masaüstünde karşılığı ayrıca kararlaştırılmalı (sağ tık menüsü ya da eklenti).

## 5. Açık konular (01-kesif.md §6) ve laboratuvardaki yerleri

| Konu | Prototipte nereden denenir | Şu anki varsayılan |
|---|---|---|
| Pastel doygunluğu | **Karar verildi (2026-12-12):** iki set de kalır; Ayarlar › Görünüm › Doygunluk ile seçilir. Laboratuvardaki anahtar ve "basılı tut" karşılaştırması duruyor | Yumuşak (ilk açılış) |
| Sekme animasyonunun dozu | Laboratuvar › Hareket › Sekme dozu (ζ, taşma ve süre canlı yazılır) + "Önizle: pencereler / nokta" | 0.6 (ζ 0.6, %9 taşma) |
| Genel bakışın yerleşimi | Laboratuvar › Yerleşim › Genel bakış A (ızgara: solda widget, ortada 3×3 alan, sağda uygulamalar) / B (şerit: üstte 9 alan, altta büyük önizleme + karolar) | A |
| Widget'ların içeriği ve yeri | Laboratuvar › Yerleşim › Widget'lar A (sol alt: büyük saat + takvim, hava, medya) / B (sağ sütun: saat, takvim, hava, sistem, medya) + "boş alana git" | A |
| Tam siyah kabuk yüzeylerinin gerçek görünümü | Koyu mod varsayılan; Laboratuvar › Mod. Tarayıcı OLED'i benzetemez: **dahili OLED'de tam ekran (F11) incelenmeli** | Koyu |
| Duvar kâğıdı seçkisi (kullanıcıdan bekleniyor) | Prototip prosedürel sahneler kullanıyor; gerçek görseller gelince her biri için palet aynı şemayla elle hazırlanacak | — |

Laboratuvarda ayrıca köşe, iç/dış boşluk ve cam yoğunluğu kaydırıcıları, palet/mod/profil/oyun modu anahtarları ve etkin setin kontrast okuması vardır. **"Kararları kopyala (JSON)"** bütün bu seçimleri ve değişen belirteçleri (`belirtecDegisiklikleri`) tek JSON olarak verir; onaylanan değerler `tokens/*.json` dosyalarına işlenip bu tablo güncellenecek.

## 6. Bilinen sınırlar (tarayıcı ile gerçek Hyprland farkları)

- Super tuşu tarayıcıya güvenilir ulaşmaz; GNOME altında bazı Alt birleşimleri de (Alt+Tab, Alt+Space) masaüstüne gider.
- `backdrop-filter` bulanıklığı Hyprland'in çok geçişli bulanıklığından farklı görünür; cam kararı "var/yok ve nerede" düzeyinde verilmeli, yoğunluk cihazda ayarlanmalı.
- Pencere konum geçişleri FLIP ile (transform) yapılır; içerik geçiş sırasında kısa süre ölçeklenir.
- 60 Hz anahtarı yalnız yay eğrilerini basamaklar; gerçek yenileme hızı değişmez.
- Çift ekran aynı anda tek ekran gösterilerek benzetilir; çözünürlük/ölçek farkı yok.
- Üç parmak jesti, dokunmatik yüzeyde yatay kaydırmayla yaklaşık olarak benzetilir.
- Performans, sistem, pil, hava ve medya değerleri sahtedir; kilit ekranı güvenlik sağlamaz.
- Pano geçmişi ve ekran görüntüsü (01-kesif.md §4.6) bu prototipte yok.

## 7. Belgelerle farklar ve yorumlar

- **Mobil profilde cam:** 01-kesif.md "cam ve gölge azalır" der; 02-mimari.md §5 tablosu mobil için "Odak dışı cam, gölge: Kapalı" der. Prototip 01'i ve Aşama 3 brief'ini izledi: cam **azalır** (kapanmaz), gölge kalkar. Hangisinin geçerli olduğu kararlaştırılıp 02 güncellenmeli.
- **Hareketli duvar kâğıdı:** 02-mimari.md §3 gerçek masaüstü için mpvpaper (video) önerir. Prototipteki katmanlı prosedürel hareket bir tasarım taslağıdır; gerçek uygulama yolu Aşama 4'te seçilecek.
- **Palet sayısı:** 03-yol-haritasi.md "en az üç" der; dört hazırlandı.
- **Ekran profili ile güç ekseni:** 02-mimari.md üç bağımsız eksen tanımlar; "mobil" ve "prizde-dahili" profilleri tanım gereği güç durumunu içerdiği için prototipte yalnız-dahili ekranda iki eksen bağlandı (bkz. §4 Profiller).
