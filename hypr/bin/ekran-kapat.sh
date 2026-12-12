#!/bin/sh
# Boşta kalınca ekranı kapatır (hypridle çağırır).
# Kilit ekranında "Ekranı açık tut" seçiliyse ve kilit gerçekten duruyorsa kapatmaz.
r="${XDG_RUNTIME_DIR:-/tmp}"
if [ -e "$r/morningbliss-ekran-acik" ] && [ -f "$r/morningbliss-kilit.pid" ] && kill -0 "$(cat "$r/morningbliss-kilit.pid" 2>/dev/null)" 2>/dev/null; then
    exit 0
fi
exec hyprctl dispatch 'hl.dsp.dpms({ action = "off" })'
