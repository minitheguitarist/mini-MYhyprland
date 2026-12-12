# 10 — Kurucu (Aşama 5)

Durum (2026-12-12): `tools/kur.sh` tam kurucu haline geldi. **Temiz bir Fedora kurulumunda baştan sona denenmedi.**

## 1. Sınananlar

| Sınama | Sonuç |
|---|---|
| Kurulu sistemde kuru çalıştırma (`--kuru`) | Her adım "zaten doğru" diyor; hiçbir şey değişmiyor |
| Boş ev dizininde kurulum (depo, paket, servis hariç) | 15 bağ/dosya oluştu; denetim kritik eksik bulmadı |
| Aynı dizinde ikinci çalıştırma | Değişiklik yok (yinelenebilir) |
| Geri alma | 15 öğe kaldırıldı, önceden var olan `~/.config/hypr` yerine kondu |
| Hyprland yapılandırması: laptop profili, genel profil, profilsiz | Üçü de hatasız |

## 2. Sınanmayanlar

- **`depo` ve `paket` adımları boş bir sistemde.** Bu makinede hepsi zaten kuruluydu; adımlar yalnız "hepsi etkin / hepsi kurulu" dalından geçti. Paket adlarının COPR'larda bulunduğu, kurulu paketlerin kaynaklarından okundu.
- **`servis` adımının maskeleme dalı.** `swaync` kullanıcı tarafından elle maskelendi; kurucu "zaten maskeli" dalından geçti.
- **Genel profille gerçek oturum.** Yalnız yapılandırma denetiminden geçti.
- **Başka Fedora sürümleri, başka ekran kartları.**

## 3. Tasarım kararları

- **Bağ, kopya değil.** `~/.config/hypr` ve kabuk depoya bağlanır; `git pull` güncellemedir. Depo taşınırsa `tools/kur.sh bag` yeniden çalıştırılır.
- **Makineye özgü olan ayrı.** `hosts/*.lua`; seçim DMI ürün adından. Seçilen profil `hypr/host.lua` bağıdır ve depoya girmez. Profil yoksa ya da bozuksa `mb/host.lua` genel varsayılanlarla açar.
- **Kapsam dışı:** NVIDIA sürücüsü, `asusctl`, önyükleyici, sistem servisleri, giriş ekranı. Kurucu yalnız iki adımda `sudo` ister.
- **Her değişiklik yedekli.** Dosyalar taşınır, ayarların eski değeri kaydedilir; `tools/geri-al.sh` en yeniden en eskiye geri alır.
- **`dogrula` yan etkisizdir** ve bu makinede yaşanan iki sorunu da arar: maskelenmemiş `swaync` ve var olmayan programa bakan varsayılan tarayıcı kaydı.

## 4. Bilinen eksikler

- `uwsm` ve `kitty` bu makinede COPR'dan geliyor; Fedora'nın kendi deposundaki sürümlerle denenmedi.
- İmleç teması (Bibata) paket olarak kurulmuyor; kurulu değilse sistemin varsayılanı kullanılır.
- Kurucu Türkçe konuşur; başka dil yok.
