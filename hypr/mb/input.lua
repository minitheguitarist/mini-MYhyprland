-- Girdi: klavye, dokunmatik yüzey, hareketler.
hl.config({
    input = {
        kb_layout = "tr,us", -- Super+Shift+Space ile değişir
        kb_options = "",
        follow_mouse = 1,     -- odak imleci izler (karar: 2026-12-12)
        mouse_refocus = true,
        sensitivity = 0,
        touchpad = {
            natural_scroll = false, -- GNOME'daki alışkanlıkla aynı
            tap_to_click = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
        },
    },
})

hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Üç parmak: yatay kaydırma çalışma alanı değiştirir.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
