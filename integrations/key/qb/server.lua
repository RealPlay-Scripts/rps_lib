--[[
    integrations/key/qb/server.lua
    Targets qb-vehiclekeys (resource name 'qb-vehiclekeys', the QBCore
    community resource at github.com/qbcore-fivem/qb-vehiclekeys). Confirmed
    against its real source (server.lua): GiveKeys(id, plate)/
    RemoveKeys(id, plate) have no return value to check; HasKeys(id, plate)
    returns a plain boolean (`return true`/`return false` in source). It only
    accepts a plate — not a vehicle network id, unlike jg-vehiclekeys.

    It has no plate-based unlock/lock-state export of its own — its only
    lock-related hook is a bare `SetVehicleDoorsLocked` passthrough keyed by
    a vehicle NET ID (not a plate), with no bookkeeping beyond that single
    native call. So UnlockVehicle/SetVehicleLocked resolve the plate to a
    live vehicle entity themselves and call the native directly, rather than
    going through qb-vehiclekeys — there's no internal state of its own to
    desync by doing so.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.qb = lib.keys.qb or {}

local impl = lib.keys.qb

--- Finds a currently-spawned/networked vehicle entity by plate (trimmed,
--- case-insensitive). Returns nil if none is currently live — this can
--- never find a stored/despawned vehicle, the same real-world limitation
--- every entity-based key system here has.
local function findVehicleByPlate(plate)
    if not plate then return nil end
    local target = plate:gsub('%s+', ''):upper()
    for _, vehicle in ipairs(GetAllVehicles()) do
        local vehPlate = GetVehicleNumberPlateText(vehicle):gsub('%s+', ''):upper()
        if vehPlate == target then return vehicle end
    end
    return nil
end

--- qb-vehiclekeys' own GiveKeys/RemoveKeys report no success/failure — this
--- always returns true once called (it falls back to the player's current
--- vehicle when plate is nil, same as that resource itself).
function impl.GiveKeys(source, plate, model)
    exports['qb-vehiclekeys']:GiveKeys(source, plate)
    return true
end

function impl.RemoveKeys(source, plate, model)
    exports['qb-vehiclekeys']:RemoveKeys(source, plate)
    return true
end

--- plateOrNetId: qb-vehiclekeys only accepts a plate (string) here, unlike
--- jg-vehiclekeys — passing a network id will not resolve correctly.
function impl.HasKeys(source, plateOrNetId)
    return exports['qb-vehiclekeys']:HasKeys(source, plateOrNetId) == true
end

--- qb-vehiclekeys has no server-callable "list this player's keys" export
--- (only a QBCore client-triggered callback, not invokable from here) —
--- always empty.
function impl.GetKeys(source)
    return {}
end

--- No key/proximity check — resolves the plate to a live vehicle itself,
--- since qb-vehiclekeys has no plate-based unlock export of its own.
function impl.UnlockVehicle(source, plate, model)
    local vehicle = findVehicleByPlate(plate)
    if not vehicle then return false end
    SetVehicleDoorsLocked(vehicle, 1) -- 1 = unlocked
    return true
end

--- vehicle is a server-side entity id. Calls the native directly —
--- qb-vehiclekeys' own lock hook is itself just a bare passthrough to this
--- same native with no bookkeeping, so there's nothing of its to desync.
function impl.SetVehicleLocked(vehicle, locked)
    SetVehicleDoorsLocked(vehicle, locked and 2 or 1) -- 2 = locked, 1 = unlocked
    return true
end
