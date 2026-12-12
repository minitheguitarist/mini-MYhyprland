#!/usr/bin/env bash
# Kurulumun kullanıcı dizininde yaptığı her şeyi geri alır: bağları ve yazılan dosyaları kaldırır,
# yedekteki özgün dosyaları yerine koyar, değiştirilen ayarları eski değerine döndürür.
# Yedekler en yeniden en eskiye işlenir. Kurulan paketlere dokunmaz (kaldırmak için: sudo dnf remove ...).
set -euo pipefail
yedekler="$HOME/.local/state/morningbliss/yedek"
mapfile -t dizinler < <(ls -d "$yedekler"/*/ 2>/dev/null | sort -r)
[ ${#dizinler[@]} -gt 0 ] || { echo "Yedek bulunamadı: $yedekler" >&2; exit 1; }

for d in "${dizinler[@]}"; do
  if [ -f "${d}kayit.tsv" ]; then
    # Aynı çalıştırmadaki kayıtlar da tersten geri alınır.
    tac "${d}kayit.tsv" | while IFS=$'\t' read -r hedef kaynak tur; do
      if [ -L "$hedef" ]; then unlink "$hedef"; echo "Bağ kaldırıldı: $hedef"
      elif [ "${tur:-bag}" = "dosya" ] && [ -f "$hedef" ]; then rm -f "$hedef"; echo "Silindi: $hedef"; fi
      if [ "$kaynak" != "(yeni)" ] && { [ -e "$kaynak" ] || [ -L "$kaynak" ]; } && [ ! -e "$hedef" ]; then
        mv "$kaynak" "$hedef"; echo "Geri konuldu: $hedef"
      fi
    done
    mv "${d}kayit.tsv" "${d}kayit.geri-alindi.tsv"
  fi
  if [ -f "${d}ayar.tsv" ]; then
    tac "${d}ayar.tsv" | while IFS=$'\t' read -r tur anahtar eski; do
      case "$tur" in
        gsettings) gsettings set org.gnome.desktop.interface "$anahtar" "$eski" && echo "Ayar geri alındı: $anahtar = $eski" ;;
        mime) [ -n "$eski" ] && xdg-mime default "$eski" "$anahtar" && echo "Varsayılan geri alındı: $anahtar → $eski" ;;
        mask) systemctl --user unmask "$anahtar" >/dev/null 2>&1 && echo "Maske kaldırıldı: $anahtar" ;;
      esac
    done
    mv "${d}ayar.tsv" "${d}ayar.geri-alindi.tsv"
  fi
done
command -v fc-cache >/dev/null && fc-cache -f
echo "Tamam. Hava durumu konumu (~/.config/morningbliss/konum.json) yerinde bırakıldı; istemiyorsanız silin."
