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
            -- Pilde 60 Hz profili her şeyin önündedir; değilse kullanıcının ayarlardan seçtiği kip, o da yoksa profilin yüksek kipi.
            local mode = o.hz60 and MODE.hz_low or o.internal_mode or MODE.hz_high
            hl.monitor({ output = name, mode = mode, position = "0x0", scale = MODE.scale or 1 })
        elseif o.internal_mode then
            hl.monitor({ output = name, mode = o.internal_mode, position = "0x0", scale = 1 })
        else
            hl.monitor({ output = name, mode = "preferred", position = "0x0", scale = 1 })
        end
    end
    -- Harici ekranlar: ayarlardan seçilen kip ve dahili ekrana göre konum.
    local side = { right = "auto-right", left = "auto-left", above = "auto-up", below = "auto-down" }
    for _, e in ipairs(o.externals or {}) do
        local scale = 1
        for _, m in ipairs(host.monitors) do if m.output == e.output and m.scale then scale = m.scale end end
        hl.monitor({ output = e.output, mode = e.mode or "preferred", position = side[e.side] or "auto-right", scale = scale })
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
