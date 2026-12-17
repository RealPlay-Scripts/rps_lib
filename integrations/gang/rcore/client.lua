--[[
    integrations/gang/rcore/client.lua
    rcore_gangs client side. Its own GetPlayerGang() export takes NO
    argument (the docs say "the specified player" but the real signature is
    implicit-local-player, confirmed from the actual exports/client page —
    flagged there as a docs inconsistency, not guessed past).
    https://documentation.rcore.cz/paid-resources/rcore_gangs/api/api-client
]]

lib = lib or {}
lib.gangs = lib.gangs or {}
lib.gangs.rcore = lib.gangs.rcore or {}

local impl = lib.gangs.rcore

--- Same normalization as the server (see integrations/gang/rcore/server.lua) — rank is a
--- string, not a numeric level, so grade.level is left nil.
function impl.GetPlayerGang()
    local gang = exports['rcore_gangs']:GetPlayerGang()
    if not gang then return nil end
    return {
        name = gang.tag,
        label = gang.name,
        grade = { level = nil, name = gang.rank, isboss = gang.access == true }
    }
end
