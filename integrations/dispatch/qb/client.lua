--[[
    integrations/dispatch/qb/client.lua
    qb-dispatch's alert path is entirely server-triggered (see server.lua) —
    nothing needed here. File exists for structural consistency with every
    other integration in this library (always a client.lua + server.lua pair).
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.qb = lib.dispatches.qb or {}
