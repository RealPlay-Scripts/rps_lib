--[[
    integrations/dispatch/none/server.lua
    Fallback used when no dispatch integration is detected/configured.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.none = lib.dispatches.none or {}

local impl = lib.dispatches.none

function impl.Alert(options) return false end
