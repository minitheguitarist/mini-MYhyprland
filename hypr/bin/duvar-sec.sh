#!/bin/sh
# skwd-wall seçicisini, ekranı süren ekran kartında açar.
#
# İki ekran kartlı dizüstülerde seçici kendi başına tümleşik kartı seçebilir. Ekranı öbür kart sürüyorsa
# çizdiği görüntü kartlar arasında taşınamaz ve seçici simsiyah açılır. Burada dahili ekranın (yoksa bağlı
# ilk ekranın) hangi karta bağlı olduğuna bakılır ve seçiciye o kart tercih ettirilir.
pref=low
pick=""
for s in /sys/class/drm/card*-eDP-*/status /sys/class/drm/card*-*/status; do
    [ -r "$s" ] || continue
    [ "$(cat "$s")" = connected ] || continue
    pick="${s%/status}"; break
done
if [ -n "$pick" ]; then
    card="${pick%-*-*}"; card="/sys/class/drm/$(basename "$pick" | sed 's/-.*//')"
    drv="$(basename "$(readlink -f "$card/device/driver" 2>/dev/null)")"
    [ "$drv" = nvidia ] && pref=high
fi
exec env WGPU_POWER_PREF="$pref" skwd-wall-v2 "$@"
