--[[
    integrations/gang/qb/server.lua
    QBCore's own native gang system (QBCore.Shared.Gangs, Player.Functions.SetGang) —
    confirmed by reading the actual installed qb-core source
    (server/player.lua): Player:SetGang(gang, grade) writes
    PlayerData.gang = { name, label, grade = { name, level, isboss } }.
    A static definition table assigned like a job, NOT a dynamic
    player-created organization — see integrations/gang/rcore for that.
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

function impl.GetGangs()
    return getObject().Shared.Gangs
end

function impl.GetPlayerGang(source)
    local px = getObject().Functions.GetPlayer(source)
    local g = px and px.PlayerData.gang
    if not g or g.name == 'none' then return nil end
    return {
        name = g.name,
        label = g.label,
        grade = { level = g.grade and g.grade.level or 0, name = g.grade and g.grade.name or '', isboss = g.grade and g.grade.isboss or false }
    }
end

function impl.SetGang(source, gangName, grade)
    local px = getObject().Functions.GetPlayer(source)
    if not px then return false end
    px.Functions.SetGang(gangName, grade or 0)
    return true
end

--- qb-core ships a 'none' gang by default (same convention as Shared.Jobs' 'unemployed') —
--- this is the universal QBCore convention for "no gang", not separately confirmed against
--- this specific install's own Shared.Gangs table.
function impl.RemovePlayerGang(source)
    return impl.SetGang(source, 'none', 0)
end
