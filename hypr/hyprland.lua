-- Morning Bliss — Hyprland yapılandırması (giriş noktası).
-- Bu dizin ~/.config/hypr olarak bağlanır. Değerler tokens/ altından üretilir:
--   node tokens/build.mjs   →   hypr/generated/tokens.lua
-- Modüller mb/ altındadır; her biri tek bir işi yapar.

-- Modüller yeniden yüklemede (hyprctl reload) baştan okunsun.
for name in pairs(package.loaded) do
    if name:match("^mb%.") or name == "generated.tokens" then package.loaded[name] = nil end
end

local here = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
package.path = here .. "/?.lua;" .. package.path

require("mb.monitors")
require("mb.look")
require("mb.input")
require("mb.workspaces")
require("mb.binds")
require("mb.rules")
require("mb.game")
require("mb.profile")
require("mb.autostart")
