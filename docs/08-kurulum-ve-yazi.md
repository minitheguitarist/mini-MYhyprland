# 08 — Kurulum betiği, yazı tipi düzeni, hava durumu

Durum (2026-12-12): betik ve yapılandırma yazıldı. Betik **sahte bir ev dizininde** (kurulum ve geri alma), kabuk tarafı **deneme oturumunda** sınandı. Gerçek sistemde henüz çalıştırılmadı; paket kurulumu yönetici yetkisi istediği için kullanıcı çalıştırır.

## 1. Tek betik

```bash
tools/kur.sh
```

| Adım | Ne yapar | Yetki |
|---|---|---|
| `paket` | Eksik paketleri kurar: `dolphin`, `ark`, `ffmpegthumbs`, `kdegraphics-thumbnailers`, `breeze-icon-theme`, `mangohud`, `qt6ct`, `rsms-inter-fonts`, `jetbrains-mono-fonts`. dnf listeyi gösterip onay sorar | sudo |
| `yazi` | Fontconfig düzenini bağlar; GTK/GNOME yazı tipi ayarlarını Inter ve JetBrains Mono yapar | kullanıcı |
| `qt` | qt6ct/qt5ct renk ve yazı tipi; `kdeglobals` (KDE uygulamalarının renkleri) | kullanıcı |
| `dolphin` | İlk açılış ayarları; klasörleri Dolphin ile açar | kullanıcı |
| `uygulama` | Kitty ve Zed temaları (belirteçlerden üretilir); Zed ayarında yalnız tema adları ve kod/uçbirim yazı tipi değişir | kullanıcı |
| `mangohud` | Gösterge görünümü (Inter, palet renkleri) | kullanıcı |
| `konum` | Hava durumu için şehir seçimi | kullanıcı |

Tek adım: `tools/kur.sh konum`. Betik yeniden çalıştırılabilir; doğru olan şeye dokunmaz.

Değişen her dosya önce `~/.local/state/morningbliss/yedek/<zaman>/` altına taşınır, değişen her ayarın eski değeri kaydedilir. `tools/geri-al.sh` hepsini geri alır (paketler hariç).

**Mevcut kurulumda değişecekler:** `~/.config/qt6ct/qt6ct.conf` (Catppuccin + Kvantum + Inter 14 → Morning Bliss + Fusion + Inter 11), GNOME'un eş aralıklı yazı tipi (`Inter 11` → `JetBrains Mono 11`), varsayılan dosya yöneticisi (Nautilus → Dolphin). Bunlar GNOME oturumunu da etkiler.

## 2. Yazı tipi rolleri

| Rol | Yazı tipi | Nerede |
|---|---|---|
| Arayüz ve gövde | **Inter** | 20 px'in altındaki her metin; sistemde `sans-serif` ve `system-ui` |
| Başlık | **Inter Display** | 20 px ve üstü: saatler, ayar başlıkları, hava sıcaklığı, kilit ekranı saati |
| Kod ve uçbirim | **JetBrains Mono** | `monospace`; performans göstergesi, Kitty |

Kabukta rol kendiliğinden seçilir (`shell/ui/Label.qml`); bileşenler yalnız boyut adını verir.

- **Harf arası boyuta göre:** 12 px altı hafif açık, 15 px üstü hafif sıkı, başlık kesiminde daha sıkı. Değerler `tokens/base.json` içinde (`font.tracking.*`).
- **Sayılar** (`numeric`): eş genişlikli rakam (`tnum`); saat ve yüzde değişirken metin oynamaz. İki nokta rakam hizasına çıkar (`case`).
- **Büyük harfli etiketler** (`caps`): noktalama büyük harfe göre hizalı, harf arası açık.
- Fontconfig: `-apple-system`, `Segoe UI`, `SF Pro`, `Cantarell`, `Adwaita Sans` isteyen uygulama ve sayfalar Inter alır. Helvetica ve Arial'a dokunulmaz (belge ölçüleri değişmesin).
- Çizim: gri tonlu yumuşatma, alt piksel renklendirme kapalı (OLED), Inter'de ipucu kapalı.

Uçbirim ve kod düzenleyici Inter'e çevrilmedi: Inter eş aralıklı değil, sütunlar kayar. Kitty ve Zed'in kod alanı JetBrains Mono, Zed'in arayüzü Inter kullanır.

Palet, mod ya da doygunluk değişince `tools/tema-uygula.sh` çalışır: sistemin koyu/açık tercihini günceller (GTK uygulamaları ve Zed bunu izler), Kitty'ye ayarını yeniden okutur, Hyprland'i yeniler.

## 3. Qt ve Dolphin

`node tokens/build.mjs` artık iki dosya daha üretir: `generated/qt6ct-colors.conf` ve `generated/kdeglobals`. Betik bunları `~/.config` altına bağlar; palet ya da mod değişince dosyalar yenilenir, uygulama yeniden açılınca yeni rengi alır. Hyprland oturumunda `QT_QPA_PLATFORMTHEME=qt5ct` ayarlanır (`hypr/mb/look.lua`).

Sınırlar:
- Dolphin'in görünümü gerçek oturumda doğrulandı. KDE uygulamaları şemayı `kdeglobals` içindeki `[UiSettings] ColorScheme` anahtarından ve `~/.local/share/color-schemes/MorningBliss.colors` dosyasından alır; bunlar yoksa açık renkli Breeze'e düşer ve yazılar okunmaz olur.
- Stil Fusion; Breeze stili kurulu değil. Kvantum bırakıldı (Catppuccin teması palete uymuyordu).
- `kdeglobals` üretilen bir dosyaya bağlı; KDE uygulamalarının oraya yazdığı ayarlar palet değişince silinir.
- qt6ct ikon teması kurulum anındaki moda göre yazılır (`breeze-dark` / `breeze`); açık moda geçince `tools/kur.sh qt` yeniden çalıştırılmalı.

## 4. Hava durumu

`shell/Weather.qml`, Open-Meteo'dan (hesap ve anahtar gerektirmez) yarım saatte bir veri alır. Genel bakışta kart, masaüstü saatinin altında tek satır.

- Konum `~/.config/morningbliss/konum.json` dosyasında durur; **depoda değildir.**
- Dosya yoksa ya da Ayarlar → Hava durumu kapalıysa hiçbir istek yapılmaz.
- Servise giden: seçim sırasında yazılan yer adı; sonrasında iki ondalığa yuvarlanmış koordinat (yaklaşık 1 km).

Birden çok konum: `tools/kur.sh konumekle` listeye bir konum daha ekler (en çok dört), `tools/kur.sh konumsil` yalnız ana konumu bırakır. İlk konum ana konumdur (saatlik tahmin ve masaüstü satırı); diğerleri genel bakıştaki kartın altında kısa satır olarak görünür. Hepsi tek istekte alınır.

Deneme oturumunda örnek konumlarla sınandı.
