--[[
    integrations/dispatch/ox/client.lua
    origen_police's SendAlert is entirely server-triggered (see server.lua) —
    nothing needed here. File exists for structural consistency with every
    other integration in this library (always a client.lua + server.lua pair).
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.ox = lib.dispatches.ox or {}
