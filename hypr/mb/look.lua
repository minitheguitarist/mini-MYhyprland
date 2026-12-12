-- Görünüm ve hareket: bütün sayılar ve renkler belirteçlerden gelir.
local t = require("mb.tokens")

-- Yazı tipi: Hyprland'in kendi çizdiği metinler (bildirim, grup çubuğu) arayüz kesimini kullanır.
local font = tostring(t.base("font.family.sans")):match('^"?([^",]+)') or "Inter"

-- Qt ve KDE uygulamaları (Dolphin) renk ve yazı tipini qt6ct üzerinden alır; "qt5ct" adı iki sürümde de geçerli.
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")

hl.config({
    general = {
        gaps_in = t.base("gap.inner") / 2, -- Hyprland iç boşluğu pencere başına uygular; iki pencere arası = gap.inner
        gaps_out = t.base("gap.outer"),
        border_size = t.base("size.windowBorder"),
        col = {
            active_border = {
                colors = { t.color("accent.primary"), t.color("accent.secondary"), t.color("accent.tertiary") },
                angle = 45,
            },
            inactive_border = t.color("border.subtle"),
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = t.base("radius.window"),
        rounding_power = 2.4,
        -- Liquid Glass ikincil: yalnız odak dışı pencereler buzlu cam. Odaktaki pencere opak.
        active_opacity = 1.0,
        inactive_opacity = t.base("glass.windowOpacity"),
        fullscreen_opacity = 1.0,
        shadow = {
            enabled = true,
            range = math.floor(t.base("shadow.window.blur") / 2),
            render_power = 3,
            color = t.color("shadow.color"),
        },
        blur = {
            enabled = true,
            size = math.floor(t.base("blur.glass") / 4),
            passes = 3,
            vibrancy = 0.2,
            noise = 0.02,
            new_optimizations = true,
        },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = t.color("surface.shell"),
        focus_on_activate = true,
        -- Kilit ekranı (shell/kilit.qml, yedeği hyprlock):
        allow_session_lock_restore = true, -- çöken kilidin yerine yedeği geçebilsin
        session_lock_xray = true,          -- kilit açılırken halkanın içinden masaüstü görünsün
        key_press_enables_dpms = true,     -- kilitliyken kapanan ekran bir tuşla uyansın
        mouse_move_enables_dpms = true,
        font_family = font,
    },
    group = { groupbar = { font_family = font } },
})

-- "Oyuncu sekme": prototipteki yay (docs/04-tasarim-kararlari.md). Sönüm katsayısı c = 2ζ√(k·m).
local function spring(name, stiffness, ratio, mass)
    hl.curve(name, { type = "spring", mass = mass, stiffness = stiffness, damping = 2 * ratio * math.sqrt(stiffness * mass) })
end
local ratio = t.base("motion.spring.bouncy.dampingRatio")
local mass = t.base("motion.spring.bouncy.mass")
spring("sekme", t.base("motion.spring.bouncy.stiffness"), ratio, mass)
spring("sekmeKucuk", t.base("motion.spring.small.stiffness"), math.min(1, ratio + 0.15), mass)
hl.curve("sakin", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.curve("dogrusal", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })

hl.animation({ leaf = "global",        enabled = true, speed = 8,   bezier = "sakin" })
hl.animation({ leaf = "windows",       enabled = true, speed = 5,   spring = "sekme" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 5,   spring = "sekme", style = "popin 82%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2,   bezier = "sakin", style = "popin 90%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 5,   spring = "sekme" })
hl.animation({ leaf = "layers",        enabled = true, speed = 4,   spring = "sekmeKucuk" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,   spring = "sekmeKucuk", style = "slide" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2,   bezier = "sakin", style = "fade" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,   bezier = "sakin" })
hl.animation({ leaf = "border",        enabled = true, speed = 4,   bezier = "sakin" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 5,   spring = "sekme", style = "slide" }) -- yatay kayma
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 5, spring = "sekme", style = "slidevert" })

if t.missing then
    hl.notification.create({ text = "Morning Bliss: belirteçler üretilmemiş. Çalıştırın: node tokens/build.mjs", timeout = 12000 })
end
