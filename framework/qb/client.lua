--[[
    framework/qb/client.lua
    QBCore client-side implementation of the lib.framework.impl interface.
]]

lib = lib or {}
lib.frameworks = lib.frameworks or {}
lib.frameworks.qb = lib.frameworks.qb or {}

local QBCore = nil
local function getObject()
    if not QBCore then
        QBCore = exports['qb-core']:GetCoreObject()
    end
    return QBCore
end

local impl = lib.frameworks.qb

--- px.charinfo/px.job can still be unset for a moment right after connect,
--- before QBCore finishes loading this player's actual character data (a
--- real race, not hypothetical — GetPlayerData() returning early here
--- otherwise throws "attempt to index a nil value (field 'charinfo')").
function impl.GetPlayerData()
    local px = getObject().Functions.GetPlayerData()
    local charinfo = px.charinfo or {}
    return {
        source = PlayerId(),
        identifier = px.citizenid,
        name = ('%s %s'):format(charinfo.firstname or 'Unknown', charinfo.lastname or ''),
        firstname = charinfo.firstname,
        lastname = charinfo.lastname,
        job = px.job and {
            name = px.job.name,
            label = px.job.label,
            grade = { level = px.job.grade and px.job.grade.level or 0, name = px.job.grade and px.job.grade.name or '' },
            isboss = px.job.isboss
        } or nil,
        money = px.money
    }
end

function impl.Notify(message, notifyType)
    notifyType = notifyType or 'info'
    getObject().Functions.Notify(message, notifyType)
end
