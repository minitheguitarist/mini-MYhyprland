-- Profil uygulayıcı. Hangi profilin geçerli olduğuna kabuk karar verir (ekranlar, güç, kapak, ayarlar)
-- ve buraya yalnız sonucu yollar:  hyprctl eval 'require("mb.profile").apply({ hz60 = true, ... })'
local t = require("mb.tokens")
local M = {}

local host = require("mb.host")
local INTERNAL = host.internal
local MODE = host.internal_mode   -- nil: bu makinede kip profili yok, yenileme hızına dokunulmaz

function M.apply(o)
    -- Dahili ekran: yenileme hızı ve açık/kapalı
    for _, name in ipairs(INTERNAL) do
        if o.internal == false then
            hl.monitor({ output = name, disabled = true })
        elseif MODE then
            hl.monitor({ output = name, mode = o.hz60 and MODE.hz_low or MODE.hz_high, position = "0x0", scale = MODE.scale or 1 })
        else
            hl.monitor({ output = name, mode = "preferred", position = "0x0", scale = 1 })
        end
    end
    -- Cam ve gölge: mobil profilde hafifler (kapanmaz)
    if o.reduce_glass then
        hl.config({ decoration = {
            inactive_opacity = 1 - (1 - t.base("glass.windowOpacity")) * t.base("glass.reducedFactor"),
            blur = { passes = 1, size = 3 }, shadow = { enabled = false },
        } })
    else
        hl.config({ decoration = {
            inactive_opacity = t.base("glass.windowOpacity"),
            blur = { passes = 3, size = math.floor(t.base("blur.glass") / 4) }, shadow = { enabled = true },
        } })
    end
end

return M
