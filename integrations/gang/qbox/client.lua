--[[
    integrations/gang/qbox/client.lua
    qbx_core's own native gang system, client side. exports['qbx_core']:GetPlayerData()
    returns px.gang in the same PlayerGang shape as the server (isboss top-level,
    not nested in grade — see server.lua).
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.qbox = lib.gangs.qbox or {}

local impl = lib.gangs.qbox

function impl.GetPlayerGang()
    local px = exports['qbx_core']:GetPlayerData()
    local g = px and px.gang
    if not g or g.name == 'none' then return nil end
    return {
        name = g.name,
        label = g.label,
        grade = { level = g.grade and g.grade.level or 0, name = g.grade and g.grade.name or '', isboss = g.isboss == true }
    }
end
