-- Kısayollar. Temel tablo docs/01-kesif.md §3.3; atananlar docs/04-tasarim-kararlari.md §3.
local ws = require("mb.workspaces")

local mod = "SUPER"
local terminal = "kitty"
local files = "dolphin"

local function key(combo) return mod .. " + " .. combo end

--- Kabuğa komut (shell/shell.qml içindeki IpcHandler "mb").
local shell_cmd = os.getenv("MB_SHELL") or "qs -c morningbliss"
local function shell(fn, arg)
    return hl.dsp.exec_cmd(shell_cmd .. " ipc call mb " .. fn .. (arg and (" " .. arg) or ""))
end

-- Uygulamalar ve pencere
hl.bind(key("Return"), hl.dsp.exec_cmd(terminal), { description = "Terminal" })
hl.bind(key("E"), hl.dsp.exec_cmd(files), { description = "Dosya yöneticisi" })
hl.bind(key("Q"), hl.dsp.window.close(), { description = "Pencereyi kapat" })
-- Zorla kapat: yanıt vermeyen uygulamanın sürecini doğrudan sonlandırır (kaydedilmemiş iş gider).
hl.bind(key("SHIFT + Q"), function()
    local w = hl.get_active_window()
    local pid = w and tonumber(w.pid)
    if pid and pid > 1 then hl.exec_cmd("kill -9 " .. pid) end
end, { description = "Pencereyi zorla kapat" })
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
-- Bir önceki çalışma alanına dön (iki alan arasında gidip gelir).
local function previous() hl.dispatch(hl.dsp.focus({ workspace = "previous" })) end
hl.bind(key("Tab"), previous, { description = "Son kullanılan alan" })
hl.bind("ALT + Tab", previous, { description = "Son kullanılan alan" })
-- Super basılıyken tekerlek: alanlar arasında gezin.
hl.bind(key("mouse_down"), function() hl.dispatch(hl.dsp.focus({ workspace = ws.relative(1) })) end, { description = "Sonraki alan (tekerlek)" })
hl.bind(key("mouse_up"), function() hl.dispatch(hl.dsp.focus({ workspace = ws.relative(-1) })) end, { description = "Önceki alan (tekerlek)" })
hl.bind(key("mouse:272"), hl.dsp.window.drag(), { mouse = true })
hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- Parlaklık ve ses (parlaklık kabuktan geçer ki OSD görünsün)
local function media(combo, dispatcher, desc)
    hl.bind(combo, dispatcher, { locked = true, repeating = true, description = desc })
end
media(key("up"), shell("brightness", "0.05"), "Parlaklık artır")
media(key("down"), shell("brightness", "-0.05"), "Parlaklık azalt")
media("XF86MonBrightnessUp", shell("brightness", "0.05"), "Parlaklık artır")
media("XF86MonBrightnessDown", shell("brightness", "-0.05"), "Parlaklık azalt")
media(key("SHIFT + up"), hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), "Ses artır")
media(key("SHIFT + down"), hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), "Ses azalt")
media("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), "Ses artır")
media("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), "Ses azalt")
media("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), "Sesi kapat")
media("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), "Mikrofonu kapat")
-- Makineye özgü tuşlar (makine profili: hosts/).
for _, b in ipairs(require("mb.host").binds) do
    hl.bind(b[1], hl.dsp.exec_cmd(b[2]), { description = b[3] })
end
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Oturum
-- Hyprland'in kendi kare göstergesi (sol üstte FPS ve kare süresi). Ekranda bir şey değişmiyorsa
-- Hyprland kare çizmez; sayı o zaman düşük görünür, bu takılma değildir.
local fps_on = false
hl.bind(key("CTRL + G"), function()
    fps_on = not fps_on
    hl.config({ debug = { overlay = fps_on } })
end, { description = "Kare hızı göstergesi (FPS)" })
-- Seçici, ekranı süren ekran kartında açılmalı; yoksa siyah görünür (bkz. hypr/bin/duvar-sec.sh).
local picker = (debug.getinfo(1, "S").source:match("^@(.*)/mb/[^/]*$") or ".") .. "/bin/duvar-sec.sh"
hl.bind(key("W"), hl.dsp.exec_cmd(picker), { description = "Duvar kâğıdı seçici (skwd-wall)" })
-- Kilit: kabuğun kilit ekranı, yedeği hyprlock (bkz. hypr/bin/kilit.sh).
local locker = (debug.getinfo(1, "S").source:match("^@(.*)/mb/[^/]*$") or ".") .. "/bin/kilit.sh"
hl.bind(key("L"), hl.dsp.exec_cmd(locker), { description = "Kilitle" })
hl.bind(key("SHIFT + Space"), hl.dsp.exec_cmd("hyprctl switchxkblayout current next"), { description = "Klavye düzeni" })
hl.bind(key("SHIFT + R"), hl.dsp.reload_config(), { description = "Yapılandırmayı yeniden yükle" })

-- Ekran görüntüsü: bölge seç, panoya kopyala. Print: tüm ekran.
hl.bind(key("SHIFT + S"), hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"), { description = "Ekran görüntüsü (bölge)" })
hl.bind("Print", hl.dsp.exec_cmd("grim - | wl-copy"), { description = "Ekran görüntüsü (tüm ekran)" })

-- Kabuk
hl.bind(key("D"), shell("toggle", "overview"), { description = "Genel bakış" })
-- Dokunmatik yüzey: dört parmak yukarı = genel bakış (Super + D ile aynı). Hareket sürerken
-- birden çok kez tetiklenirse tek sayılsın diye kısa bir bekleme var.
local last_swipe = 0
hl.gesture({ fingers = 4, direction = "up", action = function()
    local now = os.time()
    if now - last_swipe < 1 then return end
    last_swipe = now
    hl.exec_cmd(shell_cmd .. " ipc call mb toggle overview")
end })
hl.bind(key("N"), shell("toggle", "panel"), { description = "Kontrol paneli ve bildirimler" })
hl.bind(key("I"), shell("settings", "gorunum"), { description = "Ayarlar" })
hl.bind(key("ALT + D"), shell("settings", "profil"), { description = "Monitör profili" })
hl.bind(key("slash"), shell("settings", "kisayol"), { description = "Kısayol yardımı" })
hl.bind(key("G"), shell("game", "toggle"), { description = "Oyun modu" })
hl.bind(key("SHIFT + G"), shell("perf"), { description = "Performans göstergesi" })
hl.bind(key("SHIFT + B"), shell("bar"), { description = "Barı üst / sol taşı" })
hl.bind(key("SHIFT + E"), shell("toggle", "power"), { description = "Güç menüsü" })
-- Kabuk yanıt vermezse oturumdan çıkış yolu her zaman kalsın.
hl.bind(key("CTRL + SHIFT + E"), hl.dsp.exec_cmd("uwsm stop || hyprctl dispatch 'hl.dsp.exit()'"), { description = "Oturumu kapat (acil)" })
-- Super'e tek basıp bırakma: Spotlight
hl.bind(mod .. " + Super_L", shell("toggle", "spotlight"), { release = true, description = "Spotlight" })

-- AI paneli: MY-DOT penceresi özel bir alanda durur; kısayol onu gösterir / gizler. Çalışmıyorsa başlatır.
hl.bind(key("A"), function()
    local found = false
    for _, w in ipairs(hl.get_windows()) do
        local class = (w.class or ""):lower()
        if class:find("my-dot", 1, true) or class:find("mydot", 1, true) then found = true end
    end
    if not found then hl.exec_cmd("my-dot") end
    hl.dispatch(hl.dsp.workspace.toggle_special("ai"))
end, { description = "AI paneli (MY-DOT)" })
