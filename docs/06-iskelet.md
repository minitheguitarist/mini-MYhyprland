# 06 — İskelet (Aşama 4.1)

Durum (2026-12-12): depo tarafı yazıldı ve **pencere içinde çalışan bir deneme oturumunda** sınandı. Ardından gerçek oturuma bağlandı (§5). Kabuğun devamı: [07-kabuk.md](07-kabuk.md).

## 1. Ne var

| Yol | İş |
|---|---|
| `tokens/build.mjs` | Prototip çıktısına ek olarak Hyprland (`hypr/generated/tokens.lua`) ve kabuk (`shell/generated/tokens.json`) çıktısı üretir. Etkin palet, mod ve doygunluk argümanla seçilir; son seçim `generated/active.json` içinde kalır. Üretilen dosyalar depoya girmez |
| `hypr/hyprland.lua` | Giriş noktası; `mb/` altındaki modülleri yükler |
| `hypr/mb/monitors.lua` | Dahili 2880×1800@120 ölçek 5/3 (GNOME'daki değer), harici 1920×1080@200 ölçeksiz, XWayland bulanıklık önlemi, VRR yalnız tam ekranda |
| `hypr/mb/look.lua` | Boşluk, köşe, kenarlık, gölge, odak dışı buzlu cam, "sekme" yayı ve animasyonlar — hepsi belirteçten |
| `hypr/mb/input.lua` | `tr,us` düzeni, odak imleci izler, dokunmatik yüzey, üç parmakla alan geçişi |
| `hypr/mb/workspaces.lua` | Ekran başına alan seti: dahili 1–9, harici 11–19 |
| `hypr/mb/binds.lua` | Kısayol tablosunun tamamı. Kabuğa ait eylemler (Spotlight, genel bakış, paneller) şimdilik "4.2'de gelecek" bildirimi gösterir |
| `hypr/mb/rules.lua`, `autostart.lua` | Pencere/katman kuralları; kabuğun ve yetki aracının başlatılması |
| `shell/` | Quickshell iskeleti: belirteç okuyucu (dosya değişince kendiliğinden yenilenir), gradyan duvar kâğıdı, yüzen siyah bar (alanlar, saat) |
| `tools/deneme-oturumu.sh` | Yapılandırmayı mevcut masaüstünde bir pencere olarak açar; `~/.config`'e dokunmaz |

Palet değiştirmek:

```bash
node tokens/build.mjs --palette sedef --saturation vivid
```

Kabuk kendiliğinden yenilenir; Hyprland için `hyprctl reload` (ya da Super+Shift+R) gerekir.

## 2. Deneme oturumunda doğrulananlar

- Yapılandırma hatasız yükleniyor (`--verify-config` ve çalışan oturumda `configerrors` boş); 67 kısayol kayıtlı.
- Duvar kâğıdı ve bar katmanları doğru yerde (bar 10 px yan, 6 px üst boşlukla yüzüyor).
- Üç pencere dwindle düzeninde döşendi; boşluk, köşe ve kenarlık gradyanı belirteç değerleriyle aynı.
- Alan değiştirme, pencereyi taşıyıp gitme, sessiz taşıma, tam ekran, yüzen/döşeme, pencere döngüsü ve klavye düzeni geçişi çalışıyor.
- **Canlı renk:** palet Sedef/canlıya çevrilince kenarlık `hyprctl reload` ile, bar kendiliğinden güncellendi; oturum yeniden başlamadı.

Bulunan ve düzeltilen hata: donanım imlecini zorlamak (`cursor.no_hardware_cursors = 0`) iç içe oturumda Hyprland'i çökertiyordu; ayar kaldırıldı, varsayılan (otomatik) kullanılıyor.

## 3. Deneme oturumunda doğrulanamayanlar

Bunlar yalnız gerçek oturumda görülebilir:

- Gerçek ekranlarda çözünürlük, 120/200 Hz, ölçek ve keskinlik; NVIDIA'da ilk açılış.
- Üç parmak hareketi, Super'e tek basış, parlaklık ve ses tuşları, kilit.
- Animasyonların hissi ve odak dışı buzlu camın maliyeti.
- Ekran başına alan setleri (deneme oturumunda tek sanal ekran var; orada ilk alan 10 numara oluyor ve barda etkin alan işaretlenmiyor).
- Girişten masaüstüne geçen süre.

## 4. Bilinen sınırlar

- Harici ekran kuralları `HDMI-A-1` adına yazılı; başka bir yuvadan bağlanan ekran genel kurala düşer.
- Odak dışı cam, Hyprland'de pencerenin tamamını saydamlaştırır (`glass.windowOpacity` 0.88); prototipteki gibi yalnız zemini değil. Okunabilirlik gerçek ekranda değerlendirilmeli.
- Kilit geçici olarak `hyprlock` (kendi varsayılan görünümüyle); kabuğun kilit ekranı 4.4'te.
- Duvar kâğıdı şimdilik düz gradyan; prototipteki sahneler sonraki alt aşamada taşınacak.
- Kitty kendi temasını kullanıyor; uygulama temaları 4.6'da.
- `dolphin` kurulu değil; Super+E o kurulana kadar bir şey açmaz.

## 5. Gerçek oturuma bağlama (yapıldı, 2026-12-12)

Kullanıcı izniyle yapıldı; tamamı kullanıcı dizininde, root ve paket kurulumu olmadan. Yedek: `~/.local/state/morningbliss/yedek/`. Geri alma: `tools/geri-al.sh`.

1. `~/.config/hypr` (içinde eski kurulumdan kalan tek dosya `hyprland.lua` var) zaman damgalı bir yedek dizinine **taşınır**.
2. `~/.config/hypr` → depodaki `hypr/` dizinine sembolik bağ.
3. `~/.config/quickshell/morningbliss` → depodaki `shell/` dizinine sembolik bağ (şu an böyle bir yol yok).

Dokunulmayanlar: GNOME oturumu ve ayarları, GDM, `~/.config/kitty`, `~/.config/rofi`, eski yedek dizinleri, sistem servisleri, önyükleyici.

Oturum, giriş ekranında zaten bulunan "Hyprland (uwsm-managed)" seçeneğiyle açılır. Geri dönüş: iki bağı silip yedeği yerine taşımak; GNOME her durumda giriş ekranında seçilebilir kalır.
