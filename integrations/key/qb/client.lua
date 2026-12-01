--[[
    integrations/key/qb/client.lua
    No confirmed client-side export was found for qb-vehiclekeys (only its
    server.lua was read against real source) — these are safe no-op stubs
    rather than a guess at an export that may not exist. Every provider must
    implement the full client interface since client/client.lua calls
    lib.key.impl.HasKeys/GetKeys unconditionally regardless of which
    integration is active. Fill these in if that resource turns out to
    expose a client-side export for them.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.qb = lib.keys.qb or {}

local impl = lib.keys.qb

function impl.HasKeys(plateOrNetId) return false end
function impl.GetKeys() return {} end
