-- Pencere ve katman kuralları.

-- Uygulamaların "büyüt" isteği döşemeyi bozmasın.
hl.window_rule({ name = "buyutme-istegini-yoksay", match = { class = ".*" }, suppress_event = "maximize" })

-- XWayland sürükleme hayaletleri odak almasın.
hl.window_rule({
    name = "xwayland-surukleme",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Kabuk katmanları opak siyah; bulanıklık gerekmez (cam yalnız odak dışı pencerelerde).
hl.layer_rule({ name = "kabuk-bulaniksiz", match = { namespace = "^morningbliss" }, blur = false })

-- AI paneli: MY-DOT penceresi "ai" özel alanında, sağda yüzen bir panel olarak durur (Super+A).
hl.window_rule({
    name = "ai-paneli",
    match = { class = "^(my-dot|MY-DOT|dev\\.mydot\\.assistant)$" },
    workspace = "special:ai",
    float = true,
    size = "460 88%",
    move = "100%-476 7%",
})
