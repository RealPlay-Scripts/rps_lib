--[[
    integrations/gang/qbox/server.lua
    qbx_core's own native gang system. Confirmed against its real docs
    (docs.qbox.re/resources/qbx_core): exports/server (SetGang,
    RemovePlayerFromGang), exports/shared (GetGangs), types/player (the
    PlayerGang type: { name, label, isboss, grade = { name, level } } — note
    isboss is TOP-LEVEL here, unlike qb-core's nested grade.isboss). A static
    definition table assigned like a job, NOT a dynamic player-created
    organization — see integrations/gang/rcore for that.
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.qbox = lib.gangs.qbox or {}

local impl = lib.gangs.qbox

function impl.GetGangs()
    return exports['qbx_core']:GetGangs() or {}
end

function impl.GetPlayerGang(source)
    local px = exports['qbx_core']:GetPlayer(source)
    local g = px and px.PlayerData.gang
    if not g or g.name == 'none' then return nil end
    return {
        name = g.name,
        label = g.label,
        grade = { level = g.grade and g.grade.level or 0, name = g.grade and g.grade.name or '', isboss = g.isboss == true }
    }
end

--- SetGang's documented signature takes `identifier: source | citizenid` directly, so no
--- separate citizenid lookup is needed here (unlike RemovePlayerGang below).
function impl.SetGang(source, gangName, grade)
    exports['qbx_core']:SetGang(source, gangName, grade or 0)
    return true
end

--- RemovePlayerFromGang is documented as citizenid-only (not source), and needs the gang
--- name the player is currently in — both are resolved here first.
function impl.RemovePlayerGang(source)
    local px = exports['qbx_core']:GetPlayer(source)
    if not px then return false end
    local current = px.PlayerData.gang
    if not current or current.name == 'none' then return true end
    exports['qbx_core']:RemovePlayerFromGang(px.PlayerData.citizenid, current.name)
    return true
end
