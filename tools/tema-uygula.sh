#!/usr/bin/env bash
# Üretilen temayı çalışan uygulamalara duyurur. Kabuk palet/mod değişince, kurulum da sonunda çağırır.
set -u
kok="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
mod=dark; grep -q '"mode": "light"' "$kok/generated/active.json" 2>/dev/null && mod=light

# GTK uygulamaları ve Zed koyu/açık tercihini buradan okur.
if command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface color-scheme "$([ "$mod" = light ] && echo prefer-light || echo prefer-dark)" 2>/dev/null
fi
pkill -USR1 -x kitty 2>/dev/null          # Kitty ayarını yeniden okur
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null 2>&1
exit 0
