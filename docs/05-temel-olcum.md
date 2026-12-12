# 05 — Temel ölçüm ve doğrulama (Aşama 4.0)

Ölçüm tarihi: 2026-12-12. Her şey salt okunur olarak okundu; hiçbir ayar, paket ya da servis değiştirilmedi.

Ölçüm anındaki durum: GNOME/Wayland oturumu, laptop **prizde**, pil dolu, **dGPU modu**, yalnız dahili ekran bağlı, güç profili "Quiet". Arka planda tarayıcı ve birkaç uygulama açıktı; sayılar "boş sistem" değil "günlük kullanım" koşulunu gösterir.

## 1. Özet

| Soru | Durum | Sonuç |
|---|---|---|
| GNOME oturumunun belleği | Ölçüldü | `gnome-shell` 504 MB; oturum süreçleri toplamı yaklaşık 980 MB |
| Açılış süresi | Ölçüldü | Toplam 41,2 s; kullanıcı alanı 12,9 s |
| Girişten kullanılabilir masaüstüne | **Ölçülmedi** | Oturumu kapatıp açmak gerekir; 4.1'de ölçülecek |
| Boşta güç (pilde) | **Ölçülmedi** | Laptop prizdeydi; `tools/olcum-guc.sh` hazır, kullanıcı çalıştıracak |
| dGPU modunda ekran çıkışları | Doğrulandı | Dahili ekran ve HDMI NVIDIA kartında |
| iGPU modunda HDMI | **Doğrulanmadı** | Mod değişimi yeniden başlatma ister; kullanıcı yapacak |
| GPU modunun algılanması | Çözüldü | `asus-nb-wmi` dosyalarından okunur (§4) |
| `tuned` / `asusctl` sahipliği | Çözüldü | Güç profilinin tek sahibi `asusd` (§5) |
| Hyprland ve Quickshell yetenekleri | Doğrulandı | İhtiyaçların hepsi kurulu sürümlerde var (§6, §7) |
| MY-DOT modelini dışarıdan durdurma | Çözüldü | Desteklenen bir yol yok; MY-DOT tarafında küçük bir iş gerekir (§8) |

## 2. Bellek ve açılış

**Bellek (RSS).** Toplam 15,3 GB; ölçüm anında 9,4 GB kullanımda.

| Süreç grubu | RSS |
|---|---|
| `gnome-shell` | 504 MB |
| GNOME oturum servisleri (`gsd-*`, `ibus-*`, `evolution-*`, `localsearch`, `Xwayland`, …) | yaklaşık 470 MB |
| **Toplam** | **yaklaşık 980 MB** |

RSS paylaşılan sayfaları her süreçte yeniden sayar; gerçek toplam bundan düşüktür. Karşılaştırma aynı yöntemle yapıldığı sürece geçerlidir.

**Açılış** (`systemd-analyze`):

| Evre | Süre |
|---|---|
| Firmware | 10,7 s |
| Önyükleyici (GRUB menüsü dahil) | 8,6 s |
| Çekirdek | 0,9 s |
| initrd | 8,1 s |
| Kullanıcı alanı | 12,9 s |
| **Toplam** | **41,2 s** |

Firmware, önyükleyici ve initrd bu projenin kapsamı dışında (önyükleyiciye dokunulmuyor). Masaüstünün etkileyebileceği tek evre girişten sonrası.

## 3. Ekran çıkışları

dGPU modunda okunan durum:

| Kart | Sürücü | Çıkışlar |
|---|---|---|
| `card1` AMD | `amdgpu` | `eDP-1`, `DP-1…8` — hepsi bağlı değil |
| `card2` NVIDIA (birincil) | `nvidia` 620.73.04 | `eDP-2` **bağlı ve etkin**, `HDMI-A-1`, `DP-9` |

- Dahili ekran dGPU modunda `eDP-2`, iGPU modunda büyük olasılıkla `eDP-1` adını alır. **Monitör kuralları çıkış adına değil ekranın tanımına (`SDC ATNA40CU05-0`) bağlanmalı.**
- HDMI yuvası NVIDIA kartına bağlı. iGPU modunda dGPU kapalıysa (`dgpu_disable=1`) HDMI çalışmayabilir; bu, "Masa" ve "Çift ekran" profillerinin iGPU modunda kullanılıp kullanılamayacağını belirler. **Kullanıcının iGPU modunda HDMI'yi takıp denemesi gerekiyor.**
- NVIDIA çekirdek parametreleri yerinde: `nvidia-drm.modeset=1`, `nvidia_drm.fbdev=1`. Boşta dGPU 13 W çekiyor ve 1,7 GB VRAM dolu (GNOME oturumu).

## 4. GPU modunun algılanması

`supergfxctl` yok; gerek de yok. Kabuk iki dosyayı okur (root gerekmez):

| Dosya | Değer | Anlam |
|---|---|---|
| `/sys/devices/platform/asus-nb-wmi/gpu_mux_mode` | `0` | Dahili ekran doğrudan dGPU'da (şu anki durum) |
| | `1` | Dahili ekran iGPU'da |
| `/sys/devices/platform/asus-nb-wmi/dgpu_disable` | `0` / `1` | dGPU açık / kapalı |

Kabuğun göstereceği mod: `gpu_mux_mode=0` → **dGPU**; `gpu_mux_mode=1` ve `dgpu_disable=1` → **iGPU**; `gpu_mux_mode=1` ve `dgpu_disable=0` → hibrit (kullanılmıyor ama doğru gösterilir). Yedek yöntem: dahili ekranın hangi DRM kartında "connected" olduğuna bakmak. iGPU modundaki değerler kullanıcı o moda geçtiğinde doğrulanacak.

## 5. Güç yönetiminin sahibi

| Bileşen | Durum |
|---|---|
| `asusd` | Etkin |
| `tuned`, `tuned-ppd` | **Maskelenmiş** (kullanıcı kapatmış) |
| `power-profiles-daemon` | Kurulu değil |
| CPU sürücüsü | `amd-pstate-epp`, yönetici `powersave`, EPP `power` |
| Platform profili | `quiet` / `balanced` / `performance`; şu an `quiet` (prizde ve pilde) |

**Karar önerisi:** güç profilinin tek sahibi `asusd` olur. Kabuk profili `asusctl profile get/set` ile okur ve değiştirir; `tuned` devreye alınmaz. Bu, kullanıcı oturumundan root olmadan çalışır ve sistem servisi değiştirmez. Şarj sınırı (`charge_mode`) ve klavye ışığı da aynı araçtan gelir.

Not: prizde de "Quiet" seçili. Yurt profilinin "performans öncelikli" olması isteniyorsa prizde profilin `performance` ya da `balanced` olması gerekir; bunu kabuk profil geçişinde `asusctl` ile yapar (4.3).

## 6. Hyprland 0.57.2

Yapılandırma Lua; `/usr/share/hypr/stubs/hl.meta.lua` tam API'yi veriyor. İhtiyaç duyulan her şey var:

| İhtiyaç | Karşılığı |
|---|---|
| Sekme (yay) animasyonu | `hl.curve(ad, { type = "spring", mass, stiffness, damping })` — prototipteki yay parametreleri doğrudan taşınır |
| Üç parmak hareketleri | `hl.gesture({ fingers = 3, direction, action })`; `action` bir Lua fonksiyonu da olabilir |
| Odak imleci izler | `input.follow_mouse = 1` (varsayılan) |
| Monitör, alan, pencere, katman kuralları | `hl.monitor`, `hl.workspace_rule`, `hl.window_rule`, `hl.layer_rule` |
| Olaylara tepki (monitör takıldı/çıktı, alan değişti) | `hl.on("monitor.added", …)` ve benzerleri — profil geçişinin temeli |
| Odak dışı buzlu cam | `decoration.blur.*`; ayrıca `blur.variant` ile `glass`, `acrylic` gibi hazır türler var |
| VRR, doğrudan tarama (oyun) | `misc.vrr`, `render.direct_scanout` |
| Uygulama izinleri | `hl.permission` |

`blur.variant` altındaki `glass` türü (kırılma, pürüz, boyut ayarlı) Liquid Glass ikincil dili için hazır bir araç; maliyeti 4.1'de ölçülmeli, varsayılan sade bulanıklık kalır.

## 7. Quickshell 0.3.2

Kurulu modüller kabuğun bütün parçalarını karşılıyor:

| Bileşen | Modül |
|---|---|
| Bar, paneller, OSD, genel bakış | `Quickshell.Wayland` (katman kabuğu), `Quickshell.Hyprland` (alanlar, pencereler, IPC, genel kısayollar, odak yakalama) |
| Kilit ekranı | `WlSessionLock` + `Quickshell.Services.Pam` — ayrı `hyprlock` gerekmeyebilir |
| Bildirimler | `Quickshell.Services.Notifications` |
| Müzik ve ilerleme | `Quickshell.Services.Mpris` |
| Ses | `Quickshell.Services.Pipewire` |
| Pil | `Quickshell.Services.UPower` |
| Wi-Fi, Bluetooth | `Quickshell.Networking`, `Quickshell.Bluetooth` |
| Sistem tepsisi | `Quickshell.Services.SystemTray` |
| Genel bakışta pencere önizlemesi | `Quickshell.Wayland` ekran kopyalama |
| Boşta kalma | Boşta bildirimi ve engelleyici modülleri |
| Yetki istemi | `Quickshell.Services.Polkit` |

Mimari önerisi (tek kabuk, Quickshell) geçerliliğini koruyor.

**Kurulu olmayan paketler** (4.1 ve sonrası için; kurulum ayrı izin ister): `matugen`, `dolphin`, `mangohud`. `matugen` elle hazırlanan paletler nedeniyle gerekmeyebilir.

## 8. MY-DOT: modeli durdurma

Kaynak salt okunur incelendi (`assistant/model_service.py`, `assistant/desktop_api.py`).

- **Durum okunabilir.** Model sunucusu `127.0.0.1:8080` üzerinde; `/health` cevabı çalışıp çalışmadığını söyler. Oyun modu bunu kullanır.
- **Dışarıdan durdurma yolu yok.** MY-DOT'un kendi API'si rastgele bir portta ve her çalıştırmada değişen bir anahtarla korunuyor; masaüstü ona ulaşamaz. Bu doğru bir güvenlik tercihi, delinmemeli.
- Süreci doğrudan sonlandırmak teknik olarak çalışır ama MY-DOT bunu beklenmedik çıkış sayabilir; önerilmez.

**Öneri:** MY-DOT'a küçük bir komut eklenir (örneğin `my-dot model stop`), içeride mevcut `ModelService.stop()` çağrılır. Masaüstü yalnız bu komutu çalıştırır. Bu iş MY-DOT deposunda, ayrı bir görev olarak yapılır; o zamana kadar oyun modu bildirimi modeli durdurmak yerine MY-DOT penceresini öne getirir.

## 9. Bütçeye etkisi

| Ölçüt | Temel (GNOME) | Hedef |
|---|---|---|
| Kabuk belleği | `gnome-shell` 504 MB | Quickshell kabuğu 300 MB'ın altında |
| Oturum toplamı (bileşik + kabuk + servisler) | yaklaşık 980 MB | 600 MB'ın altında |
| Girişten kullanılabilir masaüstüne | Ölçülmedi | 3 s'nin altında; 4.1'de GNOME ile aynı yöntemle ölçülür |
| Boşta güç, pilde | Ölçülmedi | GNOME'un ölçülen değerinden kötü değil |

## 10. Kullanıcıdan beklenen ölçümler

1. **Boşta güç, GNOME, iGPU modu:** fişi çekip `tools/olcum-guc.sh` çalıştırmak (5 dakika, bilgisayara dokunmadan).
2. **iGPU modunda HDMI:** harici ekranı takıp görüntü gelip gelmediğine bakmak; o sırada `gpu_mux_mode` ve `dgpu_disable` değerlerini okumak.
3. İsteğe bağlı: aynı güç ölçümü dGPU modunda.

Bunlar 4.1'e başlamayı engellemez; 4.3 (profiller ve güç) başlamadan gerekir.
