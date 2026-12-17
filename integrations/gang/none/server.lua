--[[
    integrations/gang/none/server.lua
    Fallback used when no gang integration is detected/configured. All calls
    return empty/false/nil rather than erroring.
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.none = lib.gangs.none or {}

local impl = lib.gangs.none

function impl.GetGangs() return {} end
function impl.GetPlayerGang(source) return nil end
function impl.SetGang(source, gangName, grade) return false end
function impl.RemovePlayerGang(source) return false end
