--[[
    integrations/key/none/client.lua
    Fallback used when no vehicle-key integration is detected/configured. All
    calls return empty/false rather than erroring.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.none = lib.keys.none or {}

local impl = lib.keys.none

function impl.HasKeys(plateOrNetId) return false end
function impl.GetKeys() return {} end
