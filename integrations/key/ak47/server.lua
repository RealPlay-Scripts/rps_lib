--[[
    integrations/key/ak47/server.lua
    Targets ak47_vehiclekeys (resource name 'ak47_vehiclekeys', multi-
    framework, same author as ak47_inventory/ak47_ambulancejob). Confirmed
    against its real documented server API:
    https://docs.menanak47.com/multi-framework/ak47_vehiclekeys/exports/server

    Uses its VIRTUAL key functions (GiveVirtualKey/RemoveVirtualKey), not the
    physical-item ones (GiveKey/RemoveKey) — the physical variant hands the
    player an actual key item, which this interface has no item name/slot
    concept for and would silently depend on whatever key item ak47_vehiclekeys
    is configured to use. The virtual variant grants/revokes access with no
    inventory item involved, matching what GiveKeys/RemoveKeys mean everywhere
    else in this library.

    No model parameter exists on any ak47_vehiclekeys export — plate only —
    so `model` is accepted here for signature parity with the other key
    providers but is unused.

    GiveVirtualKey/RemoveVirtualKey document no return value at all, so both
    are fire-and-forget here (always report true once called) — the same
    caution jg-vehiclekeys taught: never assume an undocumented return shape.
    HasKey documents a plain boolean, so `== true` directly on the call is
    correct for that one.

    No server-side lock/unlock export exists for this resource at all (its
    ToggleLock/LockVehicle/UnlockVehicle are client-only) — UnlockVehicle/
    SetVehicleLocked fall back to the SetVehicleDoorsLocked native directly,
    the same approach already used for qb-/qbx_vehiclekeys where no
    server-side lock export exists either.

    No "list this player's keys" export exists either — GetKeys is always {}.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.ak47 = lib.keys.ak47 or {}

local impl = lib.keys.ak47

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

--- ak47_vehiclekeys' HasKey only accepts a plate — a network id is resolved
--- to one here first via a currently-spawned vehicle.
local function resolvePlate(plateOrNetId)
    if type(plateOrNetId) ~= 'number' then return plateOrNetId end
    local vehicle = NetworkGetEntityFromNetworkId(plateOrNetId)
    if not vehicle or vehicle == 0 then return nil end
    return GetVehicleNumberPlateText(vehicle)
end

function impl.GiveKeys(source, plate, model)
    exports['ak47_vehiclekeys']:GiveVirtualKey(source, plate)
    return true
end

function impl.RemoveKeys(source, plate, model)
    exports['ak47_vehiclekeys']:RemoveVirtualKey(source, plate)
    return true
end

--- plateOrNetId: a plate (string) or a vehicle's network id (number).
function impl.HasKeys(source, plateOrNetId)
    local plate = resolvePlate(plateOrNetId)
    if not plate then return false end
    return exports['ak47_vehiclekeys']:HasKey(source, plate) == true
end

--- ak47_vehiclekeys has no server-callable "list this player's keys" export —
--- always empty.
function impl.GetKeys(source)
    return {}
end

--- No key/proximity check — resolves the plate to a live vehicle itself,
--- since ak47_vehiclekeys has no server-side lock/unlock export of its own.
function impl.UnlockVehicle(source, plate, model)
    local vehicle = findVehicleByPlate(plate)
    if not vehicle then return false end
    SetVehicleDoorsLocked(vehicle, 1) -- 1 = unlocked
    return true
end

--- vehicle is a server-side entity id. Calls the native directly, same as
--- qb-/qbx_vehiclekeys — there's no server-side lock state of ak47_vehiclekeys'
--- own to desync by doing so.
function impl.SetVehicleLocked(vehicle, locked)
    SetVehicleDoorsLocked(vehicle, locked and 2 or 1) -- 2 = locked, 1 = unlocked
    return true
end
