-- Genel makine profili: tanınmayan her bilgisayar bununla açılır.
-- Kendi makineniz için bu dosyayı kopyalayın (hosts/benim-makinem.lua), "match" alanına
-- /sys/class/dmi/id/product_name içindeki addan bir parça yazın ve değerleri düzenleyin.
-- Kurulum (tools/kur.sh makine) eşleşen profili hypr/host.lua olarak bağlar.
return {
    name = "Genel",
    match = nil,               -- nil: yalnız başka profil eşleşmezse kullanılır

    kb_layout = "us",          -- "tr,us" gibi birden çok düzen yazılabilir (Super + Shift + Space değiştirir)

    -- Dahili ekranın çıkış adları. Profil geçişleri (kapak, pilde 60 Hz) bunlara uygulanır.
    internal = { "eDP-1" },
    internal_mode = nil,       -- { hz_high = "1920x1080@144", hz_low = "1920x1080@60", scale = 1 }; nil: ekranın tercihi

    -- Sabit ekran kuralları. Boşsa her ekran kendi tercih ettiği kipte açılır.
    monitors = {},
    -- İkinci alan setini (11–19) kullanacak harici çıkışlar.
    external = { "HDMI-A-1", "DP-1", "DP-2" },

    mouse = nil,               -- { accel_profile = "flat", sensitivity = 0 }; nil: libinput varsayılanı
    hw_cursor = nil,           -- true: donanım imlecini zorla (NVIDIA'da önerilir); nil: Hyprland karar verir
    cursor_theme = nil,        -- kurulu bir imleç temasının adı; nil: sistemin varsayılanı

    -- Makineye özgü tuşlar: { tuş, komut, açıklama }
    binds = {},
}
