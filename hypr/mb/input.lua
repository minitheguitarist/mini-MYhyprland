-- Girdi: klavye, dokunmatik yüzey, hareketler.
hl.config({
    input = {
        kb_layout = "tr,us", -- Super+Shift+Space ile değişir
        kb_options = "",
        follow_mouse = 1,     -- odak imleci izler (karar: 2026-12-12)
        mouse_refocus = true,
        -- Fare: GNOME'daki ayarla aynı (ivmesiz, hız -0.35). İvmeli varsayılan farede "kayıyor" hissi verir.
        accel_profile = "flat",
        sensitivity = -0.35,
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
if os.getenv("MB_NO_AUTOSTART") ~= "1" then
    hl.config({ cursor = { no_hardware_cursors = 0 } })
end

hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Üç parmak: yatay kaydırma çalışma alanı değiştirir.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
