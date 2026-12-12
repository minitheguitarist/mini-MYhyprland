-- Makine profili. Kurulum, hosts/ altından eşleşen dosyayı hypr/host.lua olarak bağlar
-- (tools/kur.sh makine). Dosya yoksa ya da bozuksa genel varsayılanlarla açılır.
local here = debug.getinfo(1, "S").source:match("^@(.*)/mb/[^/]*$") or "."

local defaults = {
    name = "Genel", kb_layout = "us",
    internal = { "eDP-1" }, internal_mode = nil,
    monitors = {}, external = { "HDMI-A-1", "DP-1", "DP-2" },
    mouse = nil, hw_cursor = nil, cursor_theme = nil, binds = {},
}

local ok, host = pcall(dofile, here .. "/host.lua")
if not ok or type(host) ~= "table" then host = {} end
for k, v in pairs(defaults) do
    if host[k] == nil then host[k] = v end
end

--- Bir çıkış adı dahili ekran mı?
function host.is_internal(name)
    if name == nil then return false end
    for _, n in ipairs(host.internal) do if n == name then return true end end
    return name:match("^eDP") ~= nil
end

return host
