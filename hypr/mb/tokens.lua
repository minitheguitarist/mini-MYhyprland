-- Üretilmiş belirteçlere erişim. Üretilmiş dosya yoksa masaüstü yine açılsın diye
-- küçük bir yedek set kullanılır ve kullanıcı uyarılır.
local ok, data = pcall(require, "generated.tokens")

local M = { missing = not ok }

if not ok then
    data = {
        active = { palette = "yedek", mode = "dark", saturation = "soft" },
        base = {
            ["gap.inner"] = 8, ["gap.outer"] = 10, ["radius.window"] = 13, ["size.windowBorder"] = 2,
            ["blur.glass"] = 26, ["glass.windowOpacity"] = 0.88, ["shadow.window.blur"] = 44,
            ["motion.spring.bouncy.stiffness"] = 260, ["motion.spring.bouncy.dampingRatio"] = 0.6,
            ["motion.spring.bouncy.mass"] = 1, ["motion.spring.small.stiffness"] = 520,
        },
        color = {
            ["accent.primary"] = "#F2B6CC", ["accent.secondary"] = "#C9BDF0", ["accent.tertiary"] = "#A9CBEE",
            ["border.subtle"] = "#FFFFFF14", ["shadow.color"] = "#000000B3", ["surface.shell"] = "#000000",
        },
        wallpaper = {},
    }
end

M.active = data.active

--- Temel (renk dışı) belirteç.
function M.base(key)
    local v = data.base[key]
    if v == nil then error("belirteç yok: " .. key) end
    return v
end

--- Renk belirteci, Hyprland biçiminde: "rgba(RRGGBBAA)".
function M.color(key, alpha)
    local hex = data.color[key] or data.wallpaper[key]
    if not hex then error("renk yok: " .. key) end
    hex = hex:gsub("^#", "")
    if #hex == 6 then hex = hex .. (alpha or "FF") end
    return "rgba(" .. hex:lower() .. ")"
end

return M
