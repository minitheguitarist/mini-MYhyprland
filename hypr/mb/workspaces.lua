-- Ekran başına çalışma alanı seti: her ekranın kendi 1–9'u vardır.
-- Dahili ekran 1–9, harici ekran 11–19 numaralarını kullanır; kabuk ikisini de "1–9" olarak gösterir.
local host = require("mb.host")
local M = {}

local function is_internal(monitor)
    return monitor ~= nil and host.is_internal(monitor.name)
end

--- Bir ekranın setinin başlangıç numarası (0 ya da 10).
function M.offset(monitor)
    if monitor == nil or is_internal(monitor) then return 0 end
    -- Harici ekran tek başınaysa (kapak kapalı) birinci seti o kullanır.
    for _, m in ipairs(hl.get_monitors()) do
        if is_internal(m) then return 10 end
    end
    return 0
end

--- Odaktaki ekranda n. alanın gerçek numarası.
function M.id(n)
    return M.offset(hl.get_active_monitor()) + n
end

--- Odaktaki ekranda bir önceki / sonraki alan (1–9 içinde döner).
function M.relative(step)
    local monitor = hl.get_active_monitor()
    local offset = M.offset(monitor)
    local current = monitor and monitor.active_workspace and monitor.active_workspace.id or (offset + 1)
    local n = current - offset
    if n < 1 or n > 9 then n = 1 end
    return offset + ((n - 1 + step) % 9) + 1
end

for _, name in ipairs(host.internal) do
    for n = 1, 9 do
        hl.workspace_rule({ workspace = tostring(n), monitor = name, default = (n == 1) })
    end
end
for _, name in ipairs(host.external) do
    for n = 1, 9 do
        hl.workspace_rule({ workspace = tostring(10 + n), monitor = name, default = (n == 1) })
    end
end

-- Kurallarda adı geçmeyen bir ekran (başka yuvadan bağlanan harici ekran, deneme oturumu) kendi setinin
-- dışında bir alanla açılırsa setinin ilk alanına alınır.
local function settle(monitor)
    if monitor == nil then return end
    local offset = M.offset(monitor)
    local ws = monitor.active_workspace
    local id = ws and ws.id or 0
    if id < offset + 1 or id > offset + 9 then
        hl.dispatch(hl.dsp.focus({ monitor = monitor.name }))
        hl.dispatch(hl.dsp.focus({ workspace = offset + 1 }))
    end
end
hl.on("monitor.added", settle)
hl.on("hyprland.start", function()
    for _, m in ipairs(hl.get_monitors()) do settle(m) end
end)

return M
