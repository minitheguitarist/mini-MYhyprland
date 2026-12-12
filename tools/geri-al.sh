#!/usr/bin/env bash
# Depo bağlarını kaldırır ve en son yedeği yerine koyar. Yalnız kullanıcı dizininde çalışır.
set -euo pipefail
yedekler="$HOME/.local/state/morningbliss/yedek"
son="$(ls -d "$yedekler"/*/ 2>/dev/null | sort | tail -n1)"
[ -n "$son" ] || { echo "Yedek bulunamadı: $yedekler" >&2; exit 1; }
while IFS=$'\t' read -r hedef kaynak; do
  [ -L "$hedef" ] && { unlink "$hedef"; echo "Bağ kaldırıldı: $hedef"; }
  if [ "$kaynak" != "(yeni)" ] && [ -e "$kaynak" ] && [ ! -e "$hedef" ]; then
    mv "$kaynak" "$hedef"; echo "Geri konuldu: $hedef"
  fi
done < "${son}kayit.tsv"
