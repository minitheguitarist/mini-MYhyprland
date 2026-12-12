#!/usr/bin/env bash
# Boşta güç tüketimini ölçer. Yalnız okur; hiçbir ayarı değiştirmez, root gerekmez.
# Kullanım: tools/olcum-guc.sh [saniye]   (varsayılan 300; laptop pilde olmalı)
set -euo pipefail
sure="${1:-300}"
bat="$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1)"
[ -n "$bat" ] || { echo "Pil bulunamadı." >&2; exit 1; }
[ "$(cat "$bat/status")" = "Discharging" ] || { echo "Laptop prizde: ölçüm için fişi çekin." >&2; exit 1; }

mux=/sys/devices/platform/asus-nb-wmi/gpu_mux_mode
dgpu=/sys/devices/platform/asus-nb-wmi/dgpu_disable
echo "Oturum: ${XDG_CURRENT_DESKTOP:-?} · gpu_mux_mode=$(cat $mux 2>/dev/null || echo ?) · dgpu_disable=$(cat $dgpu 2>/dev/null || echo ?) · profil=$(cat /sys/firmware/acpi/platform_profile 2>/dev/null || echo ?)"
echo "$sure saniye ölçülüyor; bu sürede bilgisayara dokunmayın."

toplam=0; n=0
for _ in $(seq "$sure"); do
  if [ -r "$bat/power_now" ]; then
    uw="$(cat "$bat/power_now")"
  else
    uw=$(( $(cat "$bat/current_now") / 1000 * $(cat "$bat/voltage_now") / 1000 ))
  fi
  toplam=$(( toplam + uw )); n=$(( n + 1 ))
  sleep 1
done
awk -v t="$toplam" -v n="$n" 'BEGIN { printf "Ortalama: %.2f W (%d örnek)\n", t / n / 1e6, n }'
