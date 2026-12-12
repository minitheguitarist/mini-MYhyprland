#!/usr/bin/env bash
# Paletlerin sahnelerini (4 palet × yumuşak/canlı) PNG olarak üretir ve skwd-wall kitaplığına koyar.
#
#   tools/duvar-uret.sh                          ~/Pictures/Wallpapers/Morning Bliss, 2880×1800
#   tools/duvar-uret.sh <dizin> [genişlik yükseklik]
#
# Yalnız kendi dosyalarını yazar; dizindeki başka görsellere dokunmaz. Ekran açmaz (görünmez çizer).
set -euo pipefail
kok="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
hedef="${1:-$HOME/Pictures/Wallpapers/Morning Bliss}"
gen="${2:-2880}"; yuk="${3:-1800}"
qml="$(command -v qml6 || command -v qml || echo /usr/lib64/qt6/bin/qml)"
[ -x "$qml" ] || { echo "Qt'nin qml aracı bulunamadı (paket: qt6-qtdeclarative-devel)." >&2; exit 1; }

(cd "$kok" && node tokens/build.mjs > /dev/null)
mkdir -p "$hedef"
QT_QPA_PLATFORM=offscreen QML_XHR_ALLOW_FILE_READ=1 QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES="qt.qml.xhr=false" \
  timeout 180 "$qml" "$kok/tools/duvar-uret.qml" -- "$kok/generated/wallpapers.json" "$hedef" "$gen" "$yuk" 2>&1 | sed -n "s/^qml: \(Yaz\|YAZ\)/\1/p"

# skwd-wall kuruluysa kitaplığı yenile.
command -v skwd-wall-scan >/dev/null && skwd-wall-scan >/dev/null 2>&1 || true
echo "Tamam: $hedef"
