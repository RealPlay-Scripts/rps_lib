--[[
    integrations/jail/tk/server.lua
    Targets tk_jail (resource name 'tk_jail'). Signatures confirmed against
    its real documented server API:
    https://tk-scripts.gitbook.io/docs/tk_jail/exports/server

    Only getSentence and getJailedPlayers document a return value at all
    (both a single value — a number and a table respectively, confirmed via
    their own single-variable usage examples). jail/unjail/seizeItems/
    removeSentence are NOT documented as returning anything, so they're
    treated as fire-and-forget here (call it, return true) rather than
    guessing at a success signal that was never shown — the jg-vehiclekeys
    integration got burned by assuming a return shape the docs didn't
    actually demonstrate, so this one doesn't repeat that.

    tk_jail has no "is this player jailed" export — its own docs say
    getSentence returns 0 both when the player isn't jailed AND when their
    sentence has no end, so it can't tell those two cases apart. IsJailed
    here instead cross-references getJailedPlayers by identifier, which is
    the only reliable signal tk_jail actually exposes for that question.
]]

lib = lib or {}
lib.jails = lib.jails or {}
lib.jails.tk = lib.jails.tk or {}

local impl = lib.jails.tk

--- minutes (optional): no value means no end. jailType: 'jail' | 'lockup'
--- (default 'jail'). cellIndex (lockup only): 1-based index into tk_jail's
--- own Config.Coords.lockup.cells. Calling this on an already-jailed player
--- starts a new sentence with the new time (tk_jail's own behavior, not this
--- wrapper's).
function impl.JailPlayer(targetId, minutes, jailType, cellIndex, teleport, notes)
    exports.tk_jail:jail(targetId, minutes, jailType, cellIndex, teleport, notes)
    return true
end

--- No-op if the player has no sentence (tk_jail's own behavior).
function impl.UnjailPlayer(targetId, teleport)
    exports.tk_jail:unjail(targetId, teleport)
    return true
end

--- Minutes left, or 0 if not jailed OR jailed with no end time (tk_jail
--- itself can't distinguish those two cases here — see IsJailed instead).
--- targetId must be an online player's server id.
function impl.GetJailTime(targetId)
    return exports.tk_jail:getSentence(targetId) or 0
end

--- Caveat: getJailedPlayers appears to read from tk_jail's own storage
--- rather than reflecting an in-memory jail call instantly, so checking this
--- immediately after JailPlayer in the same tick may still report false —
--- not confirmed against an installed copy, but worth knowing before relying
--- on it for a same-tick check.
function impl.IsJailed(targetId)
    local identifier = GetIdentifier(targetId)
    if not identifier then return false end
    for _, entry in ipairs(exports.tk_jail:getJailedPlayers(true) or {}) do
        if entry.identifier == identifier then return true end
    end
    return false
end

--- includeOffline (default false, online only). Each entry:
--- { name, identifier, timeLeft, jailType, jailCell }, passthrough as-is.
function impl.GetJailedPlayers(includeOffline)
    return exports.tk_jail:getJailedPlayers(includeOffline) or {}
end

function impl.SeizeItems(targetId)
    exports.tk_jail:seizeItems(targetId)
    return true
end

--- Shortens a timed sentence by `minutes`, releasing the player once it
--- reaches zero. A sentence with no end cannot be shortened (tk_jail's own
--- behavior).
function impl.RemoveSentence(targetId, minutes)
    exports.tk_jail:removeSentence(targetId, minutes)
    return true
end
