--[[
    integrations/gang/none/client.lua
    Fallback used when no gang integration is detected/configured.
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.none = lib.gangs.none or {}

local impl = lib.gangs.none

function impl.GetPlayerGang() return nil end
