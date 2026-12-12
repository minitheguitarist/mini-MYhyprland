#!/usr/bin/env bash
# Depodaki yapılandırmayı, mevcut masaüstünün içinde bir PENCERE olarak dener.
# ~/.config altına hiçbir şey yazmaz; çıkmak için pencereyi kapatın ya da bu betiği
# çalıştırdığınız terminalde Ctrl+C yapın.
set -euo pipefail
kok="$(cd "$(dirname "$0")/.." && pwd)"
[ -n "${WAYLAND_DISPLAY:-}" ] || { echo "Bu betik bir Wayland oturumunun içinde çalışır." >&2; exit 1; }
node "$kok/tokens/build.mjs" >/dev/null
once="$(ls "$XDG_RUNTIME_DIR/hypr" 2>/dev/null || true)"
MB_NO_AUTOSTART=1 MB_SHELL="quickshell --path $kok/shell" Hyprland --config "$kok/hypr/hyprland.lua" &
hypr=$!
trap 'kill $hypr 2>/dev/null || true' EXIT
# İç içe oturumun soketini bekle, kabuğu onun içinde başlat.
imza=""; ekran=""
for _ in $(seq 60); do
  imza="$(comm -13 <(echo "$once" | sort) <(ls "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | sort) | tail -n1)"
  if [ -n "$imza" ] && [ -S "$XDG_RUNTIME_DIR/hypr/$imza/.socket.sock" ]; then
    ekran="$(HYPRLAND_INSTANCE_SIGNATURE="$imza" hyprctl instances -j 2>/dev/null | sed -n "/$imza/,/}/s/.*\"wl_socket\": \"\(.*\)\".*/\1/p" | head -n1)"
    [ -n "$ekran" ] && break
  fi
  sleep 0.2
done
[ -n "$ekran" ] || { echo "İç içe oturum başlamadı." >&2; exit 1; }
echo "$imza" > "${MB_DENEME_IMZA:-/dev/null}"
HYPRLAND_INSTANCE_SIGNATURE="$imza" WAYLAND_DISPLAY="$ekran" quickshell --path "$kok/shell" &
wait $hypr
