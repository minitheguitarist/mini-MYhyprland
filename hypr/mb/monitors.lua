-- Ekranlar. Dahili panel GPU moduna göre eDP-1 (iGPU) ya da eDP-2 (dGPU) adını alır;
-- ikisi de aynı paneldir, o yüzden aynı kural iki ada da yazılır.
-- Ölçek 5/3: GNOME'da kullanılan değerle aynı (2880×1800 → 1728×1080 mantıksal), kesirli ama tam bölünür.

local internal = { mode = "2880x1800@120", position = "0x0", scale = 1.666667, vrr = 0 }
for _, name in ipairs({ "eDP-1", "eDP-2" }) do
    hl.monitor({ output = name, mode = internal.mode, position = internal.position, scale = internal.scale })
end

-- Harici ekran: 1920×1080, 200 Hz, ölçeksiz. Dahili ekranın sağına yerleşir.
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@200", position = "auto-right", scale = 1 })

-- Tanınmayan her ekran: kendi tercih ettiği kip, ölçeksiz.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    xwayland = { force_zero_scaling = true }, -- XWayland pencereleri kesirli ölçekte bulanıklaşmasın
    misc = { vrr = 2 },                        -- VRR yalnız tam ekranda (oyun)
})
