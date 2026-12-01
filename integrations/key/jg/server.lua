--[[
    integrations/key/jg/server.lua
    Targets jg-vehiclekeys (resource name 'jg-vehiclekeys'). Signatures
    confirmed against its real documented server API:
    https://docs.jgscripts.com/vehicle-keys/api/server-api

    Its action exports (giveKeys/removeKeys/unlockVehicle) return a SINGLE
    table — `{ success, code, data }` — not separate Lua return values, so
    reading them needs `result.success`, not `exports[...](...) == true`
    (a table is never `== true`, so that pattern silently always returned
    false here despite the real call succeeding). `code`/`data` are
    available on that same table if a caller ever needs them.
    hasKeys/getKeys are different: hasKeys returns a plain boolean and
    getKeys a plain array, so `== true` / `or {}` directly on the call is
    correct for those two specifically.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.jg = lib.keys.jg or {}

local impl = lib.keys.jg

--- model (optional): spawn name (string) or model hash (number).
function impl.GiveKeys(source, plate, model)
    local result = exports['jg-vehiclekeys']:giveKeys(source, plate, model)
    return result ~= nil and result.success == true
end

function impl.RemoveKeys(source, plate, model)
    local result = exports['jg-vehiclekeys']:removeKeys(source, plate, model)
    return result ~= nil and result.success == true
end

--- plateOrNetId: a plate (string) or a vehicle's network id (number).
function impl.HasKeys(source, plateOrNetId)
    return exports['jg-vehiclekeys']:hasKeys(source, plateOrNetId) == true
end

--- Returns the full array of jg-vehiclekeys' own key tables — see its docs
--- for the shape (keyId, vehicleId, plate, model, valid, expiresAt, ...).
function impl.GetKeys(source)
    return exports['jg-vehiclekeys']:getKeys(source) or {}
end

--- Server-side action — the player needs no key or proximity, unlike the
--- client-side flows jg-vehiclekeys' own UI uses.
function impl.UnlockVehicle(source, plate, model)
    local result = exports['jg-vehiclekeys']:unlockVehicle(source, plate, model)
    return result ~= nil and result.success == true
end

--- vehicle is a server-side entity id (not a plate) — jg-vehiclekeys'
--- setLockState takes the live entity directly, with no key/proximity check.
function impl.SetVehicleLocked(vehicle, locked)
    exports['jg-vehiclekeys']:setLockState(vehicle, locked and 'lock' or 'unlock')
    return true
end
