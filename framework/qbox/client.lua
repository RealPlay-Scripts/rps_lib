--[[
    framework/qbox/client.lua
    QBox (qbx_core) client-side implementation of the lib.framework.impl interface.
]]

lib = lib or {}
lib.frameworks = lib.frameworks or {}
lib.frameworks.qbox = lib.frameworks.qbox or {}

local impl = lib.frameworks.qbox

--- px.charinfo/px.job can still be unset for a moment right after connect,
--- before qbx_core finishes loading this player's actual character data (a
--- real race, not hypothetical — GetPlayerData() returning early here
--- otherwise throws "attempt to index a nil value (field 'charinfo')").
function impl.GetPlayerData()
    local px = exports['qbx_core']:GetPlayerData()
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
    exports['qbx_core']:Notify(message, notifyType)
end
