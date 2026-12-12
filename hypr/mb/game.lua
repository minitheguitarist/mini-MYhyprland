-- Oyun modu: efektler, animasyonlar ve boşluklar kapanır. Durumun sahibi kabuktur
-- (bildirimleri susturur, barı gizler); burası yalnız Hyprland tarafını uygular ve oyunları algılar.
local M = { on = false }

function M.set(on)
    if on == M.on then return end
    M.on = on
    if on then
        hl.config({
            animations = { enabled = false },
            general = { gaps_in = 0, gaps_out = 0, border_size = 0 },
            decoration = {
                rounding = 0, inactive_opacity = 1.0,
                blur = { enabled = false }, shadow = { enabled = false },
            },
        })
    else
        package.loaded["mb.look"] = nil
        require("mb.look")
        hl.config({ animations = { enabled = true }, decoration = { blur = { enabled = true }, shadow = { enabled = true } } })
    end
end

local function is_game(w)
    if w == nil then return false end
    local class = (w.class or ""):lower()
    return w.content_type == "game" or class:match("^steam_app_") ~= nil or class == "gamescope" or class == "cs2"
end

local shell_cmd = os.getenv("MB_SHELL") or "qs -c morningbliss"
local function tell(state) hl.exec_cmd(shell_cmd .. " ipc call mb gameauto " .. state) end

hl.on("window.open", function(w) if is_game(w) then tell("on") end end)
hl.on("window.close", function(w)
    if not is_game(w) then return end
    for _, other in ipairs(hl.get_windows()) do
        if other.address ~= w.address and is_game(other) then return end
    end
    tell("off")
end)

return M
