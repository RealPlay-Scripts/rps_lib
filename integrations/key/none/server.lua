--[[
    integrations/key/none/server.lua
    Fallback used when no vehicle-key integration is detected/configured. All
    calls return empty/false rather than erroring.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.none = lib.keys.none or {}

local impl = lib.keys.none

function impl.GiveKeys(source, plate, model) return false end
function impl.RemoveKeys(source, plate, model) return false end
function impl.HasKeys(source, plateOrNetId) return false end
function impl.GetKeys(source) return {} end
function impl.UnlockVehicle(source, plate, model) return false end
function impl.SetVehicleLocked(vehicle, locked) return false end
