# 09 — Duvar kâğıdı: skwd-wall v2

Durum (2026-12-12): bağlantı yazıldı. Kabuk tarafı deneme oturumunda sınandı; **skwd-wall'ın Hyprland oturumunda çizdiği görüntü henüz görülmedi** (servis şu an GNOME oturumuna bağlı, iç içe oturuma çizmiyor).

## 1. Kim ne yapıyor

| İş | Sahibi |
|---|---|
| Arka planı çizmek (görsel, video, Wallpaper Engine sahnesi), geçişler, kitaplık, seçici | skwd-wall v2 (`skwd-walld` servisi, `skwd-paper`, `skwd-wall-v2` seçicisi) |
| Bar, paneller, pencere kenarlıkları, uygulama renkleri | Morning Bliss paleti (belirteçler) |
| Masaüstü saati | Kabuk; skwd-wall'da görsel bilinmediği için açık metin ve yumuşak gölge kullanır |

Palet görselden **bağımsızdır**: duvar kâğıdını değiştirmek kabuğun rengini değiştirmez. skwd-wall'ın kendi renk üretimine dokunulmadı; uygulamalara renk yazdırma (Settings → Colours) açılırsa bizim Qt/Dolphin renklerimizle çakışır.

## 2. Bağlantı noktaları

- **Kaynak ayarı:** Ayarlar → Duvar kâğıdı → Kaynak: `skwd-wall` (varsayılan) ya da `Yerleşik`. skwd-wall kurulu değilse kabuk kendiliğinden yerleşik sahneye döner.
- **Seçici:** Super + W, Spotlight'ta "Duvar kâğıdı", ayarlarda "Seçiciyi aç" ve "Rastgele".
- **Servis:** `skwd-walld.service` zaten etkin; oturum açılışında bir kez daha başlatma isteği gönderilir (zararsız).
- **Dondurma:** oyun modunda ve (Profiller → pilde sabit duvar kâğıdı açıksa) pilde `skwd-helm pause`, çıkınca `resume`. Tam ekranda duraklatmayı skwd-wall kendi yapar.
- `skwd-walld` komutları: `skwd-helm apply <dosya>`, `random`, `next`, `current --json`, `pause`, `resume`.

## 3. Paletlerin sahneleri

```bash
tools/duvar-uret.sh
```

Dört paletin sahnesini iki doygunlukta (8 PNG, 2880×1800) `~/Pictures/Wallpapers/Morning Bliss/` altına yazar ve kitaplığı yeniler. Çizim, kabuğun kullandığı aynı koddan (`shell/WallpaperPaint.js`) gelir. Başka boyut: `tools/duvar-uret.sh <dizin> 3840 2160`.

## 4. Bilinen sınırlar

- skwd-wall v2 beta; belgeleri seyrek. Buradaki bilgiler araçların kendi yardım çıktılarından alındı.
- Seçicinin katman adı bilinmiyor; ona özel bulanıklık ya da animasyon kuralı yazılmadı.
- "Güne göre" palet seçimi yalnız yerleşik kaynakta çalışır.
- skwd-wall'ın ayar dosyası (`~/.config/skwd-wall-v2/config.json`) hesap adları içerir; depoya alınmaz.
