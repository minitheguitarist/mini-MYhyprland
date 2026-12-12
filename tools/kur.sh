#!/usr/bin/env bash
# Morning Bliss kurulumu: eksik paketler, sistem yazı tipi düzeni, Qt/Dolphin teması, hava durumu konumu.
#
#   tools/kur.sh                 bütün adımlar
#   tools/kur.sh konum           ana konumu yeniden seç
#   tools/kur.sh konumekle       ikinci (en çok dördüncü) bir konum ekle
#   tools/kur.sh konumsil        ek konumları sil, yalnız ana konum kalsın
#   tools/kur.sh yazi qt         yalnız seçilen adımlar
#
# Adımlar: paket  yazi  qt  dolphin  uygulama (Kitty, Zed)  mangohud  konum
#
# Yalnız "paket" adımı yönetici yetkisi ister (sudo dnf install); dnf neyi kuracağını gösterip onay sorar.
# Diğer her şey kullanıcı dizininde kalır. Değiştirilen her dosya ve ayar önce yedeklenir:
#   ~/.local/state/morningbliss/yedek/<zaman>/      geri alma: tools/geri-al.sh
set -euo pipefail

kok="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
ayar="${XDG_CONFIG_HOME:-$HOME/.config}"
yedek="$HOME/.local/state/morningbliss/yedek/$(date +%Y%m%d-%H%M%S)"

PAKETLER=(
  rsms-inter-fonts          # Inter ve Inter Display
  jetbrains-mono-fonts      # kod ve uçbirim yazı tipi
  dolphin                   # dosya yöneticisi (Super + E)
  ark                       # Dolphin'de arşiv açma ve sıkıştırma
  ffmpegthumbs              # video küçük resimleri
  kdegraphics-thumbnailers  # PDF ve görsel küçük resimleri
  breeze-icon-theme         # Dolphin'in ikon seti
  qt6ct                     # Qt uygulamalarına renk ve yazı tipi
  mangohud                  # oyunlarda kare hızı göstergesi
)

baslik() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }
bilgi() { printf '  %s\n' "$1"; }

kaydet() { mkdir -p "$yedek"; printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$yedek/kayit.tsv"; }

# Var olanı yedeğe taşır; yedekteki yolu (ya da "(yeni)") yazdırır.
kaldir() {
  local hedef="$1"
  if [ -e "$hedef" ] || [ -L "$hedef" ]; then
    mkdir -p "$yedek"
    local yer="$yedek/$(echo "${hedef#"$HOME"/}" | tr '/' '_')"
    mv "$hedef" "$yer"
    echo "$yer"
  else
    echo "(yeni)"
  fi
}

# hedef → kaynak sembolik bağı. Zaten doğruysa dokunmaz.
bagla() {
  local hedef="$1" kaynak="$2"
  if [ "$(readlink -f "$hedef" 2>/dev/null)" = "$(readlink -f "$kaynak")" ]; then bilgi "Zaten bağlı: $hedef"; return; fi
  mkdir -p "$(dirname "$hedef")"
  kaydet "$hedef" "$(kaldir "$hedef")" bag
  ln -s "$kaynak" "$hedef"
  bilgi "Bağlandı: $hedef"
}

# İçeriği standart girdiden okuyup hedefe yazar. İçerik aynıysa dokunmaz.
yaz() {
  local hedef="$1" icerik; icerik="$(cat)"
  if [ -f "$hedef" ] && [ "$(cat "$hedef")" = "$icerik" ]; then bilgi "Zaten güncel: $hedef"; return; fi
  mkdir -p "$(dirname "$hedef")"
  kaydet "$hedef" "$(kaldir "$hedef")" dosya
  printf '%s\n' "$icerik" > "$hedef"
  bilgi "Yazıldı: $hedef"
}

gayar() {
  local anahtar="$1" deger="$2" eski
  command -v gsettings >/dev/null || return 0
  eski="$(gsettings get org.gnome.desktop.interface "$anahtar" 2>/dev/null)" || return 0
  [ "$eski" = "'$deger'" ] && return 0
  mkdir -p "$yedek"; printf 'gsettings\t%s\t%s\n' "$anahtar" "$eski" >> "$yedek/ayar.tsv"
  gsettings set org.gnome.desktop.interface "$anahtar" "$deger"
  bilgi "$anahtar: $eski → '$deger'"
}

uret() { (cd "$kok" && node tokens/build.mjs > /dev/null); }

adim_paket() {
  baslik "Paketler"
  local eksik=() p
  for p in "${PAKETLER[@]}"; do rpm -q "$p" >/dev/null 2>&1 || eksik+=("$p"); done
  if [ ${#eksik[@]} -eq 0 ]; then bilgi "Hepsi kurulu."; return; fi
  bilgi "Kurulacak: ${eksik[*]}"
  sudo dnf install "${eksik[@]}"
}

adim_yazi() {
  baslik "Yazı tipi"
  [ -n "$(fc-list 'Inter' family)" ] || bilgi "UYARI: Inter kurulu görünmüyor (önce: tools/kur.sh paket)."
  bagla "$ayar/fontconfig/conf.d/50-morningbliss.conf" "$kok/system/fontconfig/50-morningbliss.conf"
  fc-cache -f
  # GTK uygulamaları ve GNOME bu ayarı okur.
  gayar font-name 'Inter 11'
  gayar document-font-name 'Inter 11'
  gayar monospace-font-name 'JetBrains Mono 11'
  gayar font-antialiasing 'grayscale'
  gayar font-hinting 'slight'
  bilgi "sans-serif → $(fc-match sans-serif family)   monospace → $(fc-match monospace family)"
}

adim_qt() {
  baslik "Qt uygulamaları (qt6ct)"
  uret
  local ikon=breeze-dark
  grep -q '"mode": "light"' "$kok/generated/active.json" 2>/dev/null && ikon=breeze
  bagla "$ayar/qt6ct/colors/MorningBliss.conf" "$kok/generated/qt6ct-colors.conf"
  bagla "$ayar/qt5ct/colors/MorningBliss.conf" "$kok/generated/qt6ct-colors.conf"
  yaz "$ayar/qt6ct/qt6ct.conf" <<EOF
[Appearance]
color_scheme_path=$ayar/qt6ct/colors/MorningBliss.conf
custom_palette=true
icon_theme=$ikon
standard_dialogs=default
style=Fusion

[Fonts]
fixed="JetBrains Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="Inter,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"

[Interface]
activate_item_on_single_click=0
dialog_buttons_have_icons=1
menus_have_icons=true
show_shortcuts_in_context_menus=true
toolbutton_style=4
underline_shortcut=1
wheel_scroll_lines=3
EOF
  yaz "$ayar/qt5ct/qt5ct.conf" <<EOF
[Appearance]
color_scheme_path=$ayar/qt5ct/colors/MorningBliss.conf
custom_palette=true
icon_theme=$ikon
standard_dialogs=default
style=Fusion

[Fonts]
fixed="JetBrains Mono,11,-1,5,50,0,0,0,0,0"
general="Inter,11,-1,5,50,0,0,0,0,0"
EOF
  bagla "$ayar/kdeglobals" "$kok/generated/kdeglobals"
}

adim_dolphin() {
  baslik "Dolphin"
  if [ ! -e /usr/share/applications/org.kde.dolphin.desktop ]; then bilgi "Dolphin kurulu değil; atlandı (önce: tools/kur.sh paket)."; return; fi
  [ -e "$ayar/dolphinrc" ] || yaz "$ayar/dolphinrc" <<'EOF'
[General]
BrowseThroughArchives=true
RememberOpenedTabs=false
ShowFullPath=true
ShowZoomSlider=false
EOF
  local eski; eski="$(xdg-mime query default inode/directory 2>/dev/null || true)"
  if [ "$eski" != "org.kde.dolphin.desktop" ]; then
    mkdir -p "$yedek"; printf 'mime\tinode/directory\t%s\n' "$eski" >> "$yedek/ayar.tsv"
    xdg-mime default org.kde.dolphin.desktop inode/directory
    bilgi "Klasörler artık Dolphin ile açılır (önceki: ${eski:-yok})."
  fi
}

adim_uygulama() {
  baslik "Kitty ve Zed temaları"
  uret
  bagla "$ayar/kitty/kitty.conf" "$kok/system/kitty/kitty.conf"
  bagla "$ayar/kitty/morningbliss.conf" "$kok/generated/kitty-theme.conf"
  if command -v zed >/dev/null || command -v zeditor >/dev/null || [ -d "$ayar/zed" ]; then
    bagla "$ayar/zed/themes/morningbliss.json" "$kok/generated/zed-theme.json"
    # Zed ayarı kullanıcının dosyasıdır: yalnız tema adları ve kod/uçbirim yazı tipi değiştirilir, gerisi aynen kalır.
    local zs="$ayar/zed/settings.json"
    if [ -f "$zs" ]; then
      node -e '
        let s = require("fs").readFileSync(process.argv[1], "utf8");
        s = s.replace(/("theme"\s*:\s*\{)([^}]*)(\})/, (m, a, b, c) => a + b
          .replace(/("mode"\s*:\s*)"[^"]*"/, "$1\"system\"")
          .replace(/("light"\s*:\s*)"[^"]*"/, "$1\"Morning Bliss Light\"")
          .replace(/("dark"\s*:\s*)"[^"]*"/, "$1\"Morning Bliss Dark\"") + c);
        s = s.replace(/("buffer_font_family"\s*:\s*)"[^"]*"/, "$1\"JetBrains Mono\"");
        s = s.replace(/("terminal"\s*:\s*\{[^}]*"font_family"\s*:\s*)"[^"]*"/, "$1\"JetBrains Mono\"");
        process.stdout.write(s.replace(/\n$/, ""));
      ' "$zs" | yaz "$zs"
    else
      yaz "$zs" <<'JSON'
{
  "ui_font_family": "Inter",
  "buffer_font_family": "JetBrains Mono",
  "terminal": { "font_family": "JetBrains Mono" },
  "theme": { "mode": "system", "light": "Morning Bliss Light", "dark": "Morning Bliss Dark" }
}
JSON
    fi
  else
    bilgi "Zed kurulu değil; atlandı."
  fi
  "$kok/tools/tema-uygula.sh"
}

adim_mangohud() {
  baslik "MangoHud"
  bagla "$ayar/MangoHud/MangoHud.conf" "$kok/system/mangohud/MangoHud.conf"
  bilgi "Steam'de oyunun başlatma seçeneği: mangohud %command%   (göster/gizle: Sağ Shift + F12)"
}

# $1: "degistir" ana konumu yeniden seçer (ek konumlar kalır); "ekle" listeye bir konum daha ekler (en çok 4).
konum_sec() {
  local kip="$1" dosya="$ayar/morningbliss/konum.json"
  [ -f "$dosya" ] && bilgi "Şu anki: $(node -e '
    const j = JSON.parse(require("fs").readFileSync(process.argv[1]));
    console.log((Array.isArray(j) ? j : [j]).map((x) => x.name).join("  ·  "));' "$dosya" 2>/dev/null || echo '?')"
  if [ ! -t 0 ]; then bilgi "Etkileşimli uçbirim yok; atlandı."; return; fi
  if [ "$kip" = ekle ] && [ ! -f "$dosya" ]; then kip=degistir; fi
  bilgi "Yazdığınız ad arama için open-meteo.com'a gönderilir; seçtiğiniz konum yalnız bu bilgisayarda,"
  bilgi "$dosya dosyasında durur (depoya girmez). Hava durumu isterken koordinat yaklaşık 1 km'ye yuvarlanır."
  local ad; read -r -p "  Şehir ya da ilçe (boş bırakırsanız atlanır): " ad
  [ -n "$ad" ] || { bilgi "Atlandı."; return; }
  local cevap; cevap="$(curl -sf --max-time 15 -G 'https://geocoding-api.open-meteo.com/v1/search' \
    --data-urlencode "name=$ad" -d count=6 -d language=tr -d format=json)" || { bilgi "Arama yapılamadı (ağ?)."; return; }
  local liste; liste="$(node -e '
    const r = (JSON.parse(process.argv[1]).results || []);
    r.forEach((x, i) => console.log(`${i + 1}) ${[x.name, x.admin2, x.admin1, x.country].filter((v, j, a) => v && a.indexOf(v) === j).join(", ")}`));
  ' "$cevap")"
  [ -n "$liste" ] || { bilgi "Sonuç yok: $ad"; return; }
  printf '%s\n' "$liste" | sed 's/^/    /'
  local sec; read -r -p "  Numara [1]: " sec; sec="${sec:-1}"
  local json; json="$(node -e '
    const fs = require("fs");
    const [cevap, sec, kip, dosya] = process.argv.slice(1);
    const x = (JSON.parse(cevap).results || [])[Number(sec) - 1];
    if (!x) process.exit(1);
    const name = [x.name, x.admin1].filter((v, j, a) => v && a.indexOf(v) === j).join(", ");
    const yeni = { name, lat: Number(x.latitude.toFixed(2)), lon: Number(x.longitude.toFixed(2)) };
    let eski = [];
    try { const j = JSON.parse(fs.readFileSync(dosya)); eski = Array.isArray(j) ? j : [j]; } catch {}
    eski = eski.filter((l) => l.name !== yeni.name);
    const hepsi = (kip === "ekle" ? [...eski, yeni] : [yeni, ...eski.slice(1)]).slice(0, 4);
    console.log(JSON.stringify(hepsi, null, 2));
  ' "$cevap" "$sec" "$kip" "$dosya")" || { bilgi "Geçersiz seçim."; return; }
  mkdir -p "$(dirname "$dosya")"
  printf '%s\n' "$json" > "$dosya"
  bilgi "Kaydedildi. Kabuk kendiliğinden günceller; kapatmak için Ayarlar → Hava durumu."
}

adim_konum() { baslik "Hava durumu konumu"; konum_sec degistir; }
adim_konumekle() { baslik "Hava durumu: konum ekle"; konum_sec ekle; }
adim_konumsil() {
  baslik "Hava durumu: ek konumları sil"
  local dosya="$ayar/morningbliss/konum.json"
  [ -f "$dosya" ] || { bilgi "Konum yok."; return; }
  node -e '
    const fs = require("fs"); const j = JSON.parse(fs.readFileSync(process.argv[1]));
    fs.writeFileSync(process.argv[1], JSON.stringify((Array.isArray(j) ? j : [j]).slice(0, 1), null, 2) + "\n");' "$dosya"
  bilgi "Yalnız ana konum bırakıldı."
}

adimlar=("$@")
[ ${#adimlar[@]} -gt 0 ] || adimlar=(paket yazi qt dolphin uygulama mangohud konum)
for a in "${adimlar[@]}"; do
  case "$a" in
    paket|yazi|qt|dolphin|uygulama|mangohud|konum|konumekle|konumsil) "adim_$a" ;;
    *) echo "Bilinmeyen adım: $a (paket yazi qt dolphin uygulama mangohud konum konumekle konumsil)" >&2; exit 1 ;;
  esac
done

baslik "Bitti"
[ -d "$yedek" ] && bilgi "Yedek: $yedek   (geri alma: tools/geri-al.sh)"
bilgi "Açık uygulamalar yeni yazı tipini yeniden açılınca alır; en temizi oturumu kapatıp açmak."
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null 2>&1 || true
