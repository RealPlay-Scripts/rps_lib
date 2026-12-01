--[[
    integrations/key/qbx/client.lua
    qbx_vehiclekeys' client export (confirmed):
    https://docs.qbox.re/resources/qbx_vehiclekeys/exports/client
    `exports.qbx_vehiclekeys:HasKeys(vehicle)` — vehicle is a local,
    client-side entity handle, not a plate, so a plate/netId is resolved to
    one here first.
]]

lib = lib or {}
lib.keys = lib.keys or {}
lib.keys.qbx = lib.keys.qbx or {}

local impl = lib.keys.qbx

local function findVehicleByPlate(plate)
    if not plate then return nil end
    local target = plate:gsub('%s+', ''):upper()
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        local vehPlate = GetVehicleNumberPlateText(vehicle):gsub('%s+', ''):upper()
        if vehPlate == target then return vehicle end
    end
    return nil
end

--- plateOrNetId: a plate (string) or a vehicle's network id (number).
function impl.HasKeys(plateOrNetId)
    local vehicle
    if type(plateOrNetId) == 'number' then
        vehicle = NetworkDoesNetworkIdExist(plateOrNetId) and NetworkGetEntityFromNetworkId(plateOrNetId) or nil
    else
        vehicle = findVehicleByPlate(plateOrNetId)
    end
    if not vehicle or vehicle == 0 then return false end
    return exports.qbx_vehiclekeys:HasKeys(vehicle) == true
end

--- qbx_vehiclekeys has no "list this player's keys" export — always empty.
function impl.GetKeys()
    return {}
end
