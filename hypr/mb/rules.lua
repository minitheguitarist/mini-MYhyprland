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
