--[[
    integrations/gang/rcore/server.lua
    Targets rcore_gangs (dynamic, player-created organizations — leader,
    members, named rank, balance, vehicles, garage/storage points — nothing
    like qb-core/qbx_core's static gang-definition tables). Signatures
    confirmed against its real docs:
    https://documentation.rcore.cz/paid-resources/rcore_gangs/api/api-server

    Every management export returns `message` (a string) on failure and
    (implied, not explicitly documented) nil on success — treated that way
    here since that's the only signal rcore_gangs actually exposes.

    Deliberately NOT wrapped here: CreateGang/DeleteGang/KickMember/
    SetMemberLeader/AddCheckpoint/RemoveCheckpoint/AddVehicle/RemoveVehicle/
    AddBalance/RemoveBalance and the loyalty events. rcore_gangs' real
    organization-management surface is much richer than the shared
    GetGangs/GetPlayerGang/SetGang/RemovePlayerGang interface this module
    exposes elsewhere (see integrations/gang/qb, integrations/gang/qbox) —
    call those exports directly (exports['rcore_gangs']:CreateGang(...)
    etc.) from your own resource if you need them.
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.rcore = lib.gangs.rcore or {}

local impl = lib.gangs.rcore

--- No static gang-definition table exists — gangs are created dynamically by players,
--- not predefined like QBCore/Qbox Shared.Gangs, so there's nothing to list here.
function impl.GetGangs()
    return {}
end

--- Normalizes rcore_gangs' much richer gang object (id, tag, color, members, vehicles,
--- garage/storage points, balance) down to the same { name, label, grade } shape as
--- qb/qbox. rank is a STRING (a Config.GangRanks name), not a numeric level — rcore_gangs
--- doesn't document a numeric rank index anywhere, so grade.level is left nil rather than
--- guessed at. isboss here means "privileged rank" (the documented `access` flag), not
--- specifically "is the gang leader" (that's the separate `superaccess` flag).
function impl.GetPlayerGang(source)
    local gang = exports['rcore_gangs']:GetPlayerGang(source)
    if not gang then return nil end
    return {
        name = gang.tag,
        label = gang.name,
        grade = { level = nil, name = gang.rank, isboss = gang.access == true }
    }
end

--- Maps onto rcore_gangs' own AddMember (join) + SetMemberRank (rank, if given) — rcore_gangs
--- has no "assign to a predefined gang type" concept the way qb/qbox do. `gangName` is treated
--- as that gang's tag/name (rcore_gangs documents gangId as accepting either a numeric id or
--- the gang's tag/name string).
function impl.SetGang(source, gangName, grade)
    local err = exports['rcore_gangs']:AddMember(source, gangName)
    if err then
        lib.print(('rcore_gangs AddMember failed: %s'):format(tostring(err)))
        return false
    end
    if grade then
        local rankErr = exports['rcore_gangs']:SetMemberRank(source, grade, gangName)
        if rankErr then lib.print(('rcore_gangs SetMemberRank failed: %s'):format(tostring(rankErr))) end
    end
    return true
end

--- LeaveGang needs the gang's id, not just the player — resolved via GetPlayerGang first.
function impl.RemovePlayerGang(source)
    local gang = exports['rcore_gangs']:GetPlayerGang(source)
    if not gang then return true end
    local err = exports['rcore_gangs']:LeaveGang(source, gang.id)
    if err then
        lib.print(('rcore_gangs LeaveGang failed: %s'):format(tostring(err)))
        return false
    end
    return true
end
