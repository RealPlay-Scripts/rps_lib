--[[
    integrations/gang/qb/client.lua
    QBCore's own native gang system, client side. QBCore.Functions.GetPlayerData()
    returns px.gang in the same shape as the server's PlayerData.gang.
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.qb = lib.gangs.qb or {}

local QBCore = nil
local function getObject()
    if not QBCore then
        QBCore = exports['qb-core']:GetCoreObject()
    end
    return QBCore
end

local impl = lib.gangs.qb

function impl.GetPlayerGang()
    local px = getObject().Functions.GetPlayerData()
    local g = px and px.gang
    if not g or g.name == 'none' then return nil end
    return {
        name = g.name,
        label = g.label,
        grade = { level = g.grade and g.grade.level or 0, name = g.grade and g.grade.name or '', isboss = g.grade and g.grade.isboss or false }
    }
end
