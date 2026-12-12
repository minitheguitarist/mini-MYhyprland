-- Girdi: klavye, fare, dokunmatik yüzey, hareketler. Makineye özgü değerler makine profilinden gelir.
local host = require("mb.host")
hl.config({
    input = {
        kb_layout = host.kb_layout, -- birden çok düzen varsa Super+Shift+Space değiştirir
        kb_options = "",
        follow_mouse = 1,     -- odak imleci izler (karar: 2026-12-12)
        mouse_refocus = true,
        -- Fare ivmesi ve hızı makine profilinden; profil vermediyse libinput varsayılanı.
        accel_profile = host.mouse and host.mouse.accel_profile or "adaptive",
        sensitivity = host.mouse and host.mouse.sensitivity or 0,
        touchpad = {
            natural_scroll = false, -- GNOME'daki alışkanlıkla aynı
            tap_to_click = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
        },
    },
})

-- Dokunmatik yüzey ivmeli ve varsayılan hızda kalır (GNOME'daki gibi); ivmesiz ayar yalnız fareler için.
pcall(function()
    for _, d in ipairs(hl.get_devices() or {}) do
        local name = tostring(d.name or "")
        if name:find("touchpad", 1, true) then
            hl.device({ name = name, accel_profile = "adaptive", sensitivity = 0 })
        end
    end
end)

-- İmleç ekran kartının kendi katmanında çizilir. Hyprland NVIDIA'da varsayılan olarak yazılım imlecine düşer;
-- o zaman her fare hareketi bütün ekranı yeniden çizdirir ve imleç takılıyor gibi hissettirir.
-- Pencere içi deneme oturumunda donanım imleci yoktur ve zorlamak Hyprland'i çökertir; orada varsayılan kalır.
if host.hw_cursor and os.getenv("MB_NO_AUTOSTART") ~= "1" then
    hl.config({ cursor = { no_hardware_cursors = 0 } })
end

-- İmleç teması yalnız kuruluysa ayarlanır; değilse sistemin varsayılanı kalır.
local function theme_installed(name)
    local home = os.getenv("HOME") or ""
    for _, dir in ipairs({ home .. "/.local/share/icons/", home .. "/.icons/", "/usr/share/icons/" }) do
        local f = io.open(dir .. name .. "/index.theme", "r")
        if f then f:close(); return true end
    end
    return false
end
if host.cursor_theme and theme_installed(host.cursor_theme) then
    hl.env("XCURSOR_THEME", host.cursor_theme)
end
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Üç parmak: yatay kaydırma çalışma alanı değiştirir.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
