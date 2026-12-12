-- Kısayollar. Temel tablo docs/01-kesif.md §3.3; atananlar docs/04-tasarim-kararlari.md §3.
local ws = require("mb.workspaces")

local mod = "SUPER"
local terminal = "kitty"
local files = "dolphin"

local function key(combo) return mod .. " + " .. combo end

--- Kabuk henüz bu eylemi karşılamıyorsa kullanıcıya söyle (4.2'de kabuğa bağlanacak).
local function soon(what)
    return function() hl.notification.create({ text = what .. ": kabukla birlikte gelecek (4.2)", timeout = 2500 }) end
end

-- Uygulamalar ve pencere
hl.bind(key("Return"), hl.dsp.exec_cmd(terminal), { description = "Terminal" })
hl.bind(key("E"), hl.dsp.exec_cmd(files), { description = "Dosya yöneticisi" })
hl.bind(key("Q"), hl.dsp.window.close(), { description = "Pencereyi kapat" })
hl.bind(key("F"), hl.dsp.window.fullscreen(), { description = "Tam ekran" })
hl.bind(key("Space"), hl.dsp.window.float({ action = "toggle" }), { description = "Yüzen / döşeme" })
hl.bind(key("SHIFT + I"), hl.dsp.layout("togglesplit"), { description = "Bölme yönünü değiştir" })
hl.bind(key("J"), hl.dsp.window.cycle_next(), { description = "Sonraki pencere" })
hl.bind(key("K"), hl.dsp.window.cycle_next({ next = false }), { description = "Önceki pencere" })

-- İmlecin altındaki pencereyi odakla ve tam ekran yap. Odak zaten imleci izler; tam ekran yeter.
hl.bind(key("SHIFT + F"), hl.dsp.window.fullscreen(), { description = "İmleç altını tam ekran" })

-- Çalışma alanları (odaktaki ekranın setinde)
for n = 1, 9 do
    hl.bind(key(tostring(n)), function() hl.dispatch(hl.dsp.focus({ workspace = ws.id(n) })) end,
        { description = "Alan " .. n })
    hl.bind(key("SHIFT + " .. n), function() hl.dispatch(hl.dsp.window.move({ workspace = ws.id(n) })) end,
        { description = "Pencereyi alan " .. n .. "'e taşı ve git" })
    hl.bind(key("ALT + " .. n), function() hl.dispatch(hl.dsp.window.move({ workspace = ws.id(n), follow = false })) end,
        { description = "Pencereyi alan " .. n .. "'e sessizce taşı" })
end
hl.bind(key("left"), function() hl.dispatch(hl.dsp.focus({ workspace = ws.relative(-1) })) end, { description = "Önceki alan" })
hl.bind(key("right"), function() hl.dispatch(hl.dsp.focus({ workspace = ws.relative(1) })) end, { description = "Sonraki alan" })

-- Fare: Super + sol sürükle taşır, Super + sağ sürükle boyutlandırır
hl.bind(key("mouse:272"), hl.dsp.window.drag(), { mouse = true })
hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- Parlaklık ve ses
local function media(combo, cmd, desc)
    hl.bind(combo, hl.dsp.exec_cmd(cmd), { locked = true, repeating = true, description = desc })
end
media(key("up"), "brightnessctl -e4 -n2 set 5%+", "Parlaklık artır")
media(key("down"), "brightnessctl -e4 -n2 set 5%-", "Parlaklık azalt")
media(key("SHIFT + up"), "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", "Ses artır")
media(key("SHIFT + down"), "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "Ses azalt")
media("XF86MonBrightnessUp", "brightnessctl -e4 -n2 set 5%+", "Parlaklık artır")
media("XF86MonBrightnessDown", "brightnessctl -e4 -n2 set 5%-", "Parlaklık azalt")
media("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", "Ses artır")
media("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "Ses azalt")
media("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "Sesi kapat")
media("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "Mikrofonu kapat")
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Oturum
hl.bind(key("L"), hl.dsp.exec_cmd("hyprlock"), { description = "Kilitle" }) -- kabuğun kilit ekranı gelene kadar
hl.bind(key("SHIFT + Space"), hl.dsp.exec_cmd("hyprctl switchxkblayout current next"), { description = "Klavye düzeni" })
hl.bind(key("SHIFT + R"), hl.dsp.reload_config(), { description = "Yapılandırmayı yeniden yükle" })

-- Kabuk eylemleri (4.2'de gerçek karşılıklarına bağlanacak)
hl.bind(key("D"), soon("Genel bakış"), { description = "Genel bakış" })
hl.bind(key("N"), soon("Kontrol paneli"), { description = "Kontrol paneli ve bildirimler" })
hl.bind(key("A"), soon("AI paneli"), { description = "AI paneli" })
hl.bind(key("I"), soon("Ayarlar"), { description = "Ayarlar" })
hl.bind(key("G"), soon("Oyun modu"), { description = "Oyun modu" })
hl.bind(key("SHIFT + G"), soon("Performans göstergesi"), { description = "Performans göstergesi" })
hl.bind(key("SHIFT + B"), soon("Bar konumu"), { description = "Barı üst / sol taşı" })
-- Güç menüsü kabukla gelene kadar: oturumu kapatır (giriş ekranına döner).
hl.bind(key("SHIFT + E"), hl.dsp.exec_cmd("uwsm stop || hyprctl dispatch 'hl.dsp.exit()'"), { description = "Oturumu kapat" })
hl.bind(key("ALT + D"), soon("Monitör profili"), { description = "Monitör profili menüsü" })
hl.bind(key("slash"), soon("Kısayol yardımı"), { description = "Kısayol yardımı" })
-- Super'e tek basıp bırakma: Spotlight
hl.bind(mod .. " + Super_L", soon("Spotlight"), { release = true, description = "Spotlight" })
