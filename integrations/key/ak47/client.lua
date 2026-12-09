--[[
    integrations/key/ak47/client.lua
    ak47_vehiclekeys' client HasKey export (confirmed):
    https://docs.menanak47.com/multi-framework/ak47_vehiclekeys/exports/client
    `exports['ak47_vehiclekeys']:HasKey(plate)` — plate only, same as the
    server export; a network id is resolved to a plate here first via a
    currently-spawned vehicle.

    No "list this player's keys" export exists — GetKeys is always {}.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.ak47 = lib.keys.ak47 or {}

local impl = lib.keys.ak47

local function resolvePlate(plateOrNetId)
    if type(plateOrNetId) ~= 'number' then return plateOrNetId end
    local vehicle = NetworkDoesNetworkIdExist(plateOrNetId) and NetworkGetEntityFromNetworkId(plateOrNetId) or nil
    if not vehicle or vehicle == 0 then return nil end
    return GetVehicleNumberPlateText(vehicle)
end

--- plateOrNetId: a plate (string) or a vehicle's network id (number).
function impl.HasKeys(plateOrNetId)
    local plate = resolvePlate(plateOrNetId)
    if not plate then return false end
    return exports['ak47_vehiclekeys']:HasKey(plate) == true
end

function impl.GetKeys()
    return {}
end
