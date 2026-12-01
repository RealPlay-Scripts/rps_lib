--[[
    integrations/drugs/none/client.lua
    Fallback used when no drugs integration is detected/configured. All
    calls return empty/false rather than erroring.
]]

lib = lib or {}
lib.drugs = lib.drugs or {}
lib.drugs.none = lib.drugs.none or {}

local impl = lib.drugs.none

function impl.StartMinigame(name) return false end
function impl.StartMinigameAsync(name, callback) if callback then callback(false) end end
function impl.IsMinigameActive(name) return false end
function impl.CancelMinigame(name) return false end
