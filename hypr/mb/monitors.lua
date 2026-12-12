-- Ekranlar. Makineye özgü kipler makine profilinden gelir (hosts/, bkz. mb/host.lua).
local host = require("mb.host")

-- Dahili ekran: profil bir kip verdiyse yüksek yenileme hızıyla açılır.
if host.internal_mode then
    for _, name in ipairs(host.internal) do
        hl.monitor({ output = name, mode = host.internal_mode.hz_high, position = "0x0", scale = host.internal_mode.scale or 1 })
    end
end

-- Profilde tanımlı sabit ekranlar (örneğin harici monitör).
for _, m in ipairs(host.monitors) do hl.monitor(m) end

-- Tanınmayan her ekran: kendi tercih ettiği kip, ölçeksiz.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    xwayland = { force_zero_scaling = true }, -- XWayland pencereleri kesirli ölçekte bulanıklaşmasın
    misc = { vrr = 2 },                        -- VRR yalnız tam ekranda (oyun)
})
