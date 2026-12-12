#!/usr/bin/env bash
# Depodaki yapılandırmayı, mevcut masaüstünün içinde bir PENCERE olarak dener.
# ~/.config altına hiçbir şey yazmaz; çıkmak için pencereyi kapatın ya da Super+M yerine
# bu betiği çalıştırdığınız terminalde Ctrl+C yapın.
set -euo pipefail
kok="$(cd "$(dirname "$0")/.." && pwd)"
[ -n "${WAYLAND_DISPLAY:-}" ] || { echo "Bu betik bir Wayland oturumunun içinde çalışır." >&2; exit 1; }
node "$kok/tokens/build.mjs" >/dev/null
export MB_NO_AUTOSTART=1
Hyprland --config "$kok/hypr/hyprland.lua" &
hypr=$!
trap 'kill $hypr 2>/dev/null || true' EXIT
# İç içe oturumun soketini bekle, kabuğu onun içinde başlat.
for _ in $(seq 50); do
  imza="$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -n1 || true)"
  ekran="$(ls "$XDG_RUNTIME_DIR" | grep -E '^wayland-[0-9]+$' | sort -V | tail -n1)"
  [ -n "$imza" ] && [ -S "$XDG_RUNTIME_DIR/hypr/$imza/.socket.sock" ] && [ "$ekran" != "$WAYLAND_DISPLAY" ] && break
  sleep 0.2
done
HYPRLAND_INSTANCE_SIGNATURE="$imza" WAYLAND_DISPLAY="$ekran" quickshell --path "$kok/shell" &
wait $hypr
