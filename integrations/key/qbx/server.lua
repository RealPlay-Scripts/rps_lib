--[[
    integrations/key/qbx/server.lua
    Targets qbx_vehiclekeys (resource name 'qbx_vehiclekeys') — Qbox's own
    dedicated vehicle-key resource. NOT qbx_core itself, which has no
    key-related exports at all (confirmed by reading its full server/client
    export lists). Confirmed against qbx_vehiclekeys' real docs:
    https://docs.qbox.re/resources/qbx_vehiclekeys/exports/server

    Its GiveKeys(source, vehicle, skipNotification)/RemoveKeys(same)/
    HasKeys(source, vehicle) all take a vehicle ENTITY handle, not a plate —
    so plates are resolved to a currently-spawned vehicle here first. The
    docs give no return-value documentation or example for any of the
    three (no destructuring/dot-access example shown either way) — HasKeys
    is treated as a plain boolean, consistent with its "Returns whether..."
    description; GiveKeys/RemoveKeys are treated as fire-and-forget since no
    success signal is documented at all (learned the hard way with
    jg-vehiclekeys not to assume a shape that isn't actually shown).
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.qbx = lib.keys.qbx or {}

local impl = lib.keys.qbx

--- Finds a currently-spawned/networked vehicle entity by plate (trimmed,
--- case-insensitive). Returns nil if none is currently live.
local function findVehicleByPlate(plate)
    if not plate then return nil end
    local target = plate:gsub('%s+', ''):upper()
    for _, vehicle in ipairs(GetAllVehicles()) do
        local vehPlate = GetVehicleNumberPlateText(vehicle):gsub('%s+', ''):upper()
        if vehPlate == target then return vehicle end
    end
    return nil
end

--- model is accepted for signature parity with the other providers but
--- unused — qbx_vehiclekeys addresses vehicles by entity, not plate+model,
--- so the plate has to resolve to a currently-spawned vehicle first.
function impl.GiveKeys(source, plate, model)
    local vehicle = findVehicleByPlate(plate)
    if not vehicle then return false end
    exports.qbx_vehiclekeys:GiveKeys(source, vehicle)
    return true
end

function impl.RemoveKeys(source, plate, model)
    local vehicle = findVehicleByPlate(plate)
    if not vehicle then return false end
    exports.qbx_vehiclekeys:RemoveKeys(source, vehicle)
    return true
end

--- plateOrNetId: a plate (string) or a vehicle's network id (number) —
--- either way this resolves to the live entity qbx_vehiclekeys itself needs.
function impl.HasKeys(source, plateOrNetId)
    local vehicle
    if type(plateOrNetId) == 'number' then
        vehicle = NetworkGetEntityFromNetworkId(plateOrNetId)
    else
        vehicle = findVehicleByPlate(plateOrNetId)
    end
    if not vehicle or vehicle == 0 then return false end
    return exports.qbx_vehiclekeys:HasKeys(source, vehicle) == true
end

--- qbx_vehiclekeys has no "list this player's keys" export — always empty.
function impl.GetKeys(source)
    return {}
end

--- No key/proximity check — resolves the plate to a live vehicle entity itself.
function impl.UnlockVehicle(source, plate, model)
    local vehicle = findVehicleByPlate(plate)
    if not vehicle then return false end
    SetVehicleDoorsLocked(vehicle, 1) -- 1 = unlocked
    return true
end

function impl.SetVehicleLocked(vehicle, locked)
    SetVehicleDoorsLocked(vehicle, locked and 2 or 1) -- 2 = locked, 1 = unlocked
    return true
end
