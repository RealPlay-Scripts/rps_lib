--[[
    integrations/key/jg/client.lua
    Targets jg-vehiclekeys (resource name 'jg-vehiclekeys'). Signatures
    confirmed against its real documented client API:
    https://docs.jgscripts.com/vehicle-keys/api/client-api

    Only the local player's own read-only checks are exposed here
    (hasKeys/getKeys) — giving/removing keys, locking and engine state are
    all server-authoritative in jg-vehiclekeys, so those live in server.lua.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.jg = lib.keys.jg or {}

local impl = lib.keys.jg

--- plateOrNetId: a plate (string) or a vehicle's network id (number). Waits
--- for jg-vehiclekeys' own server round-trip, unlike hasKeysForEntity.
function impl.HasKeys(plateOrNetId)
    return exports['jg-vehiclekeys']:hasKeys(plateOrNetId) == true
end

--- Returns the local player's own key copies/virtual grants — see
--- jg-vehiclekeys' docs for the shape. Always check each entry's `valid`.
function impl.GetKeys()
    return exports['jg-vehiclekeys']:getKeys() or {}
end
