-- ASUS ROG Zephyrus G14 (GA403UV): 2880×1800 120 Hz OLED, RTX 4060, harici 1080p 200 Hz HDMI.
return {
    name = "ROG Zephyrus G14 GA403UV",
    match = "GA403UV",

    kb_layout = "tr,us",

    -- Dahili panel GPU moduna göre eDP-1 (iGPU) ya da eDP-2 (dGPU) adını alır; ikisi aynı paneldir.
    internal = { "eDP-1", "eDP-2" },
    -- Ölçek 5/3: GNOME'da kullanılan değerle aynı (2880×1800 → 1728×1080 mantıksal), kesirli ama tam bölünür.
    internal_mode = { hz_high = "2880x1800@120", hz_low = "2880x1800@60", scale = 1.666667 },

    monitors = {
        -- Harici ekran: 1920×1080, 200 Hz, ölçeksiz. Dahili ekranın sağına yerleşir.
        { output = "HDMI-A-1", mode = "1920x1080@200", position = "auto-right", scale = 1 },
    },
    external = { "HDMI-A-1" },

    -- GNOME'daki fare ayarıyla aynı: ivmesiz, hız -0.35.
    mouse = { accel_profile = "flat", sensitivity = -0.35 },
    -- Hyprland NVIDIA'da yazılım imlecine düşer; her fare hareketi ekranı yeniden çizdirir ve takılma hissi verir.
    hw_cursor = true,
    cursor_theme = "Bibata-Modern-Ice",

    binds = {
        -- ROG tuşu (M4). Uygulama arka planda çalışıyorsa penceresini öne getirir.
        { "XF86Launch1", "rog-control-center", "ROG Control Center (M4)" },
    },
}
