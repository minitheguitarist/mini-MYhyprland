#!/usr/bin/env bash
# Morning Bliss kurucusu (Fedora + Hyprland).
#
#   tools/kur.sh                 bütün adımlar, sırayla
#   tools/kur.sh --kuru          hiçbir şeyi değiştirmeden ne yapılacağını göster
#   tools/kur.sh dogrula         yalnız denetle: kurulum sağlam mı?
#   tools/kur.sh yazi qt         yalnız seçilen adımlar
#   tools/kur.sh konum           hava durumu için ana konumu seç (konumekle / konumsil)
#
# Adımlar:
#   depo      gereken COPR depolarını etkinleştirir                      (sudo)
#   paket     eksik paketleri kurar; dnf listeyi gösterip onay sorar     (sudo)
#   bag       ~/.config/hypr ve kabuğu depoya bağlar, belirteçleri üretir
#   makine    bu bilgisayara uyan makine profilini seçer (hosts/)
#   yazi      Inter / JetBrains Mono yazı tipi düzeni
#   qt        Qt uygulamalarının rengi ve yazı tipi (qt6ct, kdeglobals)
#   dolphin   dosya yöneticisi ayarı, klasörleri Dolphin ile açma
#   uygulama  Kitty ve Zed temaları
#   mangohud  oyun göstergesinin görünümü
#   servis    kabukla çakışan bildirim servisini (swaync) kullanıcı düzeyinde maskeler
#   konum     hava durumu konumu (sorar; boş bırakılırsa atlanır)
#   dogrula   kurulumu denetler
#
# Yönetici yetkisi yalnız "depo" ve "paket" adımlarında istenir. Diğer her şey kullanıcı dizininde kalır.
# Değiştirilen her dosya ve ayar önce yedeklenir:
#   ~/.local/state/morningbliss/yedek/<zaman>/      geri alma: tools/geri-al.sh
#
# Makineye özgü olanlar (ekran kipleri, fare, özel tuşlar) hosts/ altındadır; ASUS araçları (asusctl)
# ve NVIDIA sürücüsü bu kurucunun kapsamı dışındadır.
set -euo pipefail

kok="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
ayar="${XDG_CONFIG_HOME:-$HOME/.config}"
yedek="$HOME/.local/state/morningbliss/yedek/$(date +%Y%m%d-%H%M%S)"

KURU=0
DEPOLAR=(
  sdegler/hyprland             # Hyprland, hyprlock, hypridle, hyprsunset, hyprpolkitagent, uwsm
  errornointernet/quickshell   # Quickshell (kabuk)
  piixini/skwd-wall-v2         # skwd-wall (duvar kâğıdı)
)
PAKETLER=(
  hyprland                     # pencere yöneticisi
  hyprlock hypridle            # kilit ekranı, boşta kalma
  hyprsunset hyprpicker        # gece ışığı, renk seçici
  hyprpolkitagent              # yetki istemi
  xdg-desktop-portal-hyprland  # ekran paylaşımı, dosya seçici
  uwsm                         # oturum yöneticisi
  quickshell                   # kabuk: bar, paneller, bildirimler
  kitty                        # uçbirim (Super + Enter)
  nodejs                       # belirteç üreticisi (tokens/build.mjs)
  brightnessctl ddcutil        # parlaklık: dahili ve harici ekran
  v4l-utils                    # edid-decode: monitörün sistemce atlanan kiplerini bulur (Ayarlar → Ekranlar)
  playerctl                    # medya tuşları
  grim slurp wl-clipboard      # ekran görüntüsü, pano
  cliphist                     # pano geçmişi
  curl                         # hava durumu
  qt6-qtdeclarative-devel      # duvar kâğıdı üretimi (tools/duvar-uret.sh)
  skwd-wall-v2 skwd-lens       # duvar kâğıdı seçici ve canlı duvar kâğıdı
  qt5ct                        # Qt5 uygulamalarına renk ve yazı tipi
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
  if [ "$KURU" = 1 ]; then bilgi "Bağlanacak: $hedef → $kaynak$([ -e "$hedef" ] && echo '   (var olan yedeklenir)')"; return; fi
  mkdir -p "$(dirname "$hedef")"
  kaydet "$hedef" "$(kaldir "$hedef")" bag
  ln -s "$kaynak" "$hedef"
  bilgi "Bağlandı: $hedef"
}

# İçeriği standart girdiden okuyup hedefe yazar. İçerik aynıysa dokunmaz.
yaz() {
  local hedef="$1" icerik; icerik="$(cat)"
  if [ -f "$hedef" ] && [ "$(cat "$hedef")" = "$icerik" ]; then bilgi "Zaten güncel: $hedef"; return; fi
  if [ "$KURU" = 1 ]; then bilgi "Yazılacak: $hedef$([ -e "$hedef" ] && echo '   (var olan yedeklenir)')"; return; fi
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
  if [ "$KURU" = 1 ]; then bilgi "Ayarlanacak: $anahtar: $eski → '$deger'"; return 0; fi
  mkdir -p "$yedek"; printf 'gsettings\t%s\t%s\n' "$anahtar" "$eski" >> "$yedek/ayar.tsv"
  gsettings set org.gnome.desktop.interface "$anahtar" "$deger"
  bilgi "$anahtar: $eski → '$deger'"
}

uret() { (cd "$kok" && node tokens/build.mjs > /dev/null); }

adim_depo() {
  baslik "Depolar"
  command -v dnf >/dev/null || { bilgi "dnf yok: bu kurucu Fedora içindir. Paketleri kendiniz kurup diğer adımları çalıştırabilirsiniz."; return; }
  local acik eksik=() d
  acik="$(dnf repolist --enabled 2>/dev/null || true)"
  for d in "${DEPOLAR[@]}"; do
    grep -q "copr:copr.fedorainfracloud.org:${d/\//:}" <<<"$acik" || eksik+=("$d")
  done
  if [ ${#eksik[@]} -eq 0 ]; then bilgi "Hepsi etkin."; return; fi
  bilgi "Etkinleştirilecek COPR depoları: ${eksik[*]}"
  bilgi "COPR, Fedora'nın resmî deposu değildir; paketleri gönüllüler derler."
  [ "$KURU" = 1 ] && return
  for d in "${eksik[@]}"; do sudo dnf copr enable "$d"; done
}

adim_paket() {
  baslik "Paketler"
  command -v rpm >/dev/null || { bilgi "rpm yok; atlandı."; return; }
  local eksik=() p
  for p in "${PAKETLER[@]}"; do rpm -q "$p" >/dev/null 2>&1 || eksik+=("$p"); done
  if [ ${#eksik[@]} -eq 0 ]; then bilgi "Hepsi kurulu."; return; fi
  bilgi "Kurulacak: ${eksik[*]}"
  [ "$KURU" = 1 ] && return
  sudo dnf install "${eksik[@]}"
}

adim_bag() {
  baslik "Yapılandırma bağları"
  command -v node >/dev/null || { bilgi "HATA: node yok (önce: tools/kur.sh paket)."; return 1; }
  [ "$KURU" = 1 ] || uret
  bagla "$ayar/hypr" "$kok/hypr"
  bagla "$ayar/quickshell/morningbliss" "$kok/shell"
}

adim_makine() {
  baslik "Makine profili"
  local hedef="$kok/hypr/host.lua" urun sec="" f es
  if [ -e "$hedef" ] && [ ! -L "$hedef" ]; then bilgi "hypr/host.lua elle yazılmış; dokunulmadı."; return; fi
  urun="$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)"
  if [ -n "${MB_MAKINE:-}" ]; then sec="$kok/hosts/$MB_MAKINE.lua"; [ -f "$sec" ] || { bilgi "HATA: hosts/$MB_MAKINE.lua yok."; return 1; }
  else
    for f in "$kok"/hosts/*.lua; do
      es="$(sed -n 's/^ *match *= *"\(.*\)".*/\1/p' "$f" | head -n1)"
      if [ -n "$es" ] && [[ "$urun" == *"$es"* ]]; then sec="$f"; break; fi
    done
    [ -n "$sec" ] || sec="$kok/hosts/genel.lua"
  fi
  bilgi "Bilgisayar: ${urun:-bilinmiyor}"
  bilgi "Profil: hosts/$(basename "$sec")"
  [ "$(basename "$sec")" = genel.lua ] && bilgi "Bu makine için özel profil yok. Ekran kipi, ölçek ve klavye düzeni için hosts/genel.lua'yı kopyalayıp düzenleyin."
  if [ "$(readlink -f "$hedef" 2>/dev/null)" = "$(readlink -f "$sec")" ]; then bilgi "Zaten seçili."; return; fi
  [ "$KURU" = 1 ] && return
  ln -sfn "../hosts/$(basename "$sec")" "$hedef"
  bilgi "Seçildi."
}

adim_servis() {
  baslik "Servisler"
  command -v systemctl >/dev/null || { bilgi "systemctl yok; atlandı."; return; }
  # swaync, bildirim adını D-Bus üzerinden kendiliğinden alır ve kabukla çakışır: her girişte çöker ve yeniden dener.
  if systemctl --user cat swaync.service >/dev/null 2>&1; then
    if [ "$(systemctl --user is-enabled swaync.service 2>/dev/null)" = masked ]; then bilgi "swaync zaten maskeli."
    elif [ "$KURU" = 1 ]; then bilgi "Maskelenecek: swaync.service (kullanıcı düzeyinde; geri alma: systemctl --user unmask swaync.service)"
    else
      mkdir -p "$yedek"; printf 'mask\tswaync.service\t\n' >> "$yedek/ayar.tsv"
      systemctl --user mask swaync.service >/dev/null 2>&1 && systemctl --user reset-failed swaync.service 2>/dev/null
      bilgi "swaync maskelendi (bildirimleri kabuk gösterir)."
    fi
  else bilgi "Çakışan bildirim servisi yok."; fi
  local b
  for b in dunst mako; do command -v "$b" >/dev/null && bilgi "UYARI: $b kurulu. Oturumda çalışırsa bildirimleri kabuk yerine o gösterir."; done
  return 0
}

# Denetim: hiçbir şeyi değiştirmez. Kritik bir eksik varsa 1 döner.
adim_dogrula() {
  baslik "Denetim"
  local kotu=0 c
  iyi() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
  uyar() { printf '  \033[33m!\033[0m %s\n' "$1"; }
  hata() { printf '  \033[31m✗\033[0m %s\n' "$1"; kotu=1; }
  for c in Hyprland qs node kitty hyprlock hypridle; do command -v "$c" >/dev/null && iyi "$c kurulu" || hata "$c yok (tools/kur.sh paket)"; done
  for c in skwd-wall-v2 dolphin brightnessctl playerctl grim wl-copy cliphist hyprsunset curl; do command -v "$c" >/dev/null || uyar "$c yok: ilgili özellik çalışmaz"; done
  [ "$(readlink -f "$ayar/hypr" 2>/dev/null)" = "$kok/hypr" ] && iyi "~/.config/hypr depoya bağlı" || hata "~/.config/hypr depoya bağlı değil (tools/kur.sh bag)"
  [ "$(readlink -f "$ayar/quickshell/morningbliss" 2>/dev/null)" = "$kok/shell" ] && iyi "kabuk depoya bağlı" || hata "kabuk depoya bağlı değil (tools/kur.sh bag)"
  [ -f "$kok/shell/generated/tokens.json" ] && [ -f "$kok/hypr/generated/tokens.lua" ] && iyi "belirteçler üretilmiş" || hata "belirteçler üretilmemiş (node tokens/build.mjs)"
  if [ -e "$kok/hypr/host.lua" ]; then iyi "makine profili: $(sed -n 's/^ *name *= *"\(.*\)".*/\1/p' "$kok/hypr/host.lua" | head -n1)"; else uyar "makine profili seçilmemiş; genel varsayılanlar kullanılır (tools/kur.sh makine)"; fi
  if command -v Hyprland >/dev/null; then
    c="$(Hyprland --verify-config -c "$kok/hypr/hyprland.lua" 2>&1 | tail -n1)"
    [ "$c" = "config ok" ] && iyi "Hyprland yapılandırması hatasız" || hata "Hyprland yapılandırması: $c"
  fi
  ls /usr/share/wayland-sessions/hyprland*.desktop >/dev/null 2>&1 && iyi "giriş ekranında Hyprland oturumu var" || uyar "giriş ekranı için Hyprland oturum dosyası bulunamadı"
  [ "$(fc-match sans-serif family 2>/dev/null)" = Inter ] && iyi "arayüz yazı tipi Inter" || uyar "sans-serif Inter değil (tools/kur.sh yazi)"
  [ "$(fc-match monospace family 2>/dev/null)" = "JetBrains Mono" ] && iyi "eş aralıklı yazı tipi JetBrains Mono" || uyar "monospace JetBrains Mono değil (tools/kur.sh yazi)"
  if systemctl --user cat swaync.service >/dev/null 2>&1 && [ "$(systemctl --user is-enabled swaync.service 2>/dev/null)" != masked ]; then
    uyar "swaync maskeli değil: girişte bildirim hataları verir (tools/kur.sh servis)"; fi
  # Varsayılan tarayıcı kaydı var olmayan bir programa bakıyorsa bağlantılar yanlış uygulamada açılır.
  local tar ex
  tar="$(sed -n 's/^x-scheme-handler\/https=\([^;]*\).*/\1/p' "$ayar/mimeapps.list" 2>/dev/null | head -n1)"
  if [ -n "$tar" ]; then
    for c in "$HOME/.local/share/applications/$tar" "/usr/share/applications/$tar"; do
      [ -f "$c" ] && { ex="$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "$c" | head -n1)"; break; }
    done
    if [ -n "${ex:-}" ] && ! command -v "$ex" >/dev/null; then uyar "varsayılan tarayıcı kaydı ($tar) var olmayan bir programa bakıyor: $ex   (düzeltme: xdg-settings set default-web-browser <ad>.desktop)"; fi
  fi
  [ -f "$ayar/morningbliss/konum.json" ] || uyar "hava durumu konumu seçilmemiş (tools/kur.sh konum)"
  [ "$kotu" = 0 ] && bilgi "Kritik eksik yok." || bilgi "Kritik eksik var; yukarıdaki ✗ satırlarına bakın."
  return "$kotu"
}

adim_yazi() {
  baslik "Yazı tipi"
  [ -n "$(fc-list 'Inter' family)" ] || bilgi "UYARI: Inter kurulu görünmüyor (önce: tools/kur.sh paket)."
  bagla "$ayar/fontconfig/conf.d/50-morningbliss.conf" "$kok/system/fontconfig/50-morningbliss.conf"
  [ "$KURU" = 1 ] || fc-cache -f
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
  [ "$KURU" = 1 ] || uret
  local ikon=breeze-dark
  grep -q '"mode": "light"' "$kok/generated/active.json" 2>/dev/null && ikon=breeze
  bagla "$ayar/qt6ct/colors/MorningBliss.conf" "$kok/generated/qt6ct-colors.conf"
  bagla "$ayar/qt5ct/colors/MorningBliss.conf" "$kok/generated/qt5ct-colors.conf"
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
  # KDE uygulamaları şemayı adıyla arar; bulamazsa açık renkli varsayılana döner.
  bagla "${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/MorningBliss.colors" "$kok/generated/MorningBliss.colors"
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
  if [ "$eski" != "org.kde.dolphin.desktop" ] && [ "$KURU" = 1 ]; then bilgi "Klasörler Dolphin ile açılacak (şimdiki: ${eski:-yok})."
  elif [ "$eski" != "org.kde.dolphin.desktop" ]; then
    mkdir -p "$yedek"; printf 'mime\tinode/directory\t%s\n' "$eski" >> "$yedek/ayar.tsv"
    xdg-mime default org.kde.dolphin.desktop inode/directory
    bilgi "Klasörler artık Dolphin ile açılır (önceki: ${eski:-yok})."
  fi
}

adim_uygulama() {
  baslik "Kitty ve Zed temaları"
  [ "$KURU" = 1 ] || uret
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
  [ "$KURU" = 1 ] || "$kok/tools/tema-uygula.sh"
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
  if [ "$KURU" = 1 ]; then bilgi "Konum sorulacak (kuru çalıştırmada atlanır)."; return; fi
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

adimlar=()
for a in "$@"; do
  case "$a" in
    --kuru) KURU=1 ;;
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    *) adimlar+=("$a") ;;
  esac
done
HEPSI=(depo paket bag makine yazi qt dolphin uygulama mangohud servis konum dogrula)
[ ${#adimlar[@]} -gt 0 ] || adimlar=("${HEPSI[@]}")
[ "$KURU" = 1 ] && printf '\033[1mKuru çalıştırma: hiçbir şey değiştirilmeyecek.\033[0m\n'
sonuc=0
for a in "${adimlar[@]}"; do
  case "$a" in
    depo|paket|bag|makine|yazi|qt|dolphin|uygulama|mangohud|servis|konum|konumekle|konumsil) "adim_$a" ;;
    dogrula) adim_dogrula || sonuc=1 ;;
    *) echo "Bilinmeyen adım: $a (${HEPSI[*]} konumekle konumsil)" >&2; exit 1 ;;
  esac
done

baslik "Bitti"
[ -d "$yedek" ] && bilgi "Yedek: $yedek   (geri alma: tools/geri-al.sh)"
if [ "$KURU" != 1 ]; then
  bilgi "Giriş ekranında \"Hyprland\" oturumunu seçin. Açık uygulamalar yeni görünümü yeniden açılınca alır."
  [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null 2>&1 || true
fi
exit "$sonuc"
