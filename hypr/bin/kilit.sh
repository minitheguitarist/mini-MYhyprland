#!/bin/sh
# Ekranı kilitler (Super + L, boşta kalma, güç menüsü hep bunu çağırır).
#
# Önce kabuğun kilit ekranı denenir (shell/kilit.qml, ayrı bir süreç). O başlayamazsa, çökerse ya da
# kullanıcı F9 ile vazgeçerse `hyprlock` devralır: ekran hiçbir durumda kilitsiz kalmaz.
# Hyprland'de misc.allow_session_lock_restore açık olmalıdır (hypr/mb/look.lua); yoksa çöken bir kilidin
# yerine yenisi geçemez.
#
# Kabuğun kilidini hiç kullanmamak için:  touch ~/.config/morningbliss/kilit-hyprlock
# Zaten kilitliyse ikinci bir kilit açma. Bu betiğin süreç numarası kilit boyunca yaşar (hyprlock'a geçince de
# aynı numara kalır), o yüzden bir numara dosyası yeterlidir.
pidf="${XDG_RUNTIME_DIR:-/tmp}/morningbliss-kilit.pid"
if [ -f "$pidf" ] && kill -0 "$(cat "$pidf" 2>/dev/null)" 2>/dev/null; then exit 0; fi
if pidof hyprlock >/dev/null 2>&1; then exit 0; fi
echo $$ > "$pidf"

here="$(dirname "$(readlink -f "$0")")"
entry="$(readlink -f "$here/../../shell/kilit.qml" 2>/dev/null)"
qs="$(command -v qs || command -v quickshell)"

# Kabuk kilidi parola doğrulanınca bu işareti yazar. Çıkış koduna güvenilmez: süreç çökse ya da kullanıcı
# F9 ile vazgeçse de "başarılı" kodla kapanabilir.
mark="${XDG_RUNTIME_DIR:-/tmp}/morningbliss-kilit-acildi"
if [ -n "$qs" ] && [ -f "$entry" ] && [ ! -e "${XDG_CONFIG_HOME:-$HOME/.config}/morningbliss/kilit-hyprlock" ]; then
    rm -f "$mark"
    "$qs" -p "$entry"
    if [ -e "$mark" ]; then rm -f "$mark" "$pidf"; exit 0; fi     # parola doğrulandı, kilit açıldı
fi
exec hyprlock
