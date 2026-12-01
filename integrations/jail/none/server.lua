--[[
    integrations/jail/none/server.lua
    Fallback used when no jail integration is detected/configured. All calls
    return empty/false rather than erroring.
]]

lib = lib or {}
lib.jails = lib.jails or {}
lib.jails.none = lib.jails.none or {}

local impl = lib.jails.none

function impl.JailPlayer(targetId, minutes, jailType, cellIndex, teleport, notes) return false end
function impl.UnjailPlayer(targetId, teleport) return false end
function impl.GetJailTime(targetId) return 0 end
function impl.IsJailed(targetId) return false end
function impl.GetJailedPlayers(includeOffline) return {} end
function impl.SeizeItems(targetId) return false end
function impl.RemoveSentence(targetId, minutes) return false end
