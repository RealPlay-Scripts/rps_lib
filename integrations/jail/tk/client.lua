--[[
    integrations/jail/tk/client.lua
    Targets tk_jail (resource name 'tk_jail'). Its client exports layer the
    calling (local) player's own job/admin-group permission check and its
    own caps (time capped at Config.MaxJailTime, notes cut at 1000
    characters, a 10m proximity requirement on seizeItems) on top of the
    same underlying actions server.lua exposes directly. Useful when you
    want tk_jail's own permission check enforced automatically (e.g. a
    target option any officer can use) rather than re-checking it yourself
    server-side. This is NOT the authoritative path — it's the local
    player acting on tk_jail's own say-so, same spirit as HasItem's
    "not authoritative" caveat elsewhere in this library.
    https://tk-scripts.gitbook.io/docs/tk_jail/exports/client

    No client unjail — tk_jail's own client export does nothing (its docs
    say to use the server export instead), so it isn't wired up here at all
    rather than exposing a function that's a silent no-op.
]]

lib = lib or {}
lib.jails = lib.jails or {}
lib.jails.tk = lib.jails.tk or {}

local impl = lib.jails.tk

--- Requires the calling player to have a job in tk_jail's own
--- Config.PoliceJobs.jail (or .lockup for jailType = 'lockup') or an admin
--- group — tk_jail checks this itself, not rps_lib. minutes is capped at
--- tk_jail's own Config.MaxJailTime.
function impl.JailPlayer(targetId, minutes, jailType, cellIndex, teleport, notes)
    exports.tk_jail:jail(targetId, minutes, jailType, cellIndex, teleport, notes)
    return true
end

--- Requires targetId to be within 10m of the calling player, and a job in
--- Config.PoliceJobs.other or an admin group — tk_jail checks this itself.
function impl.SeizeItems(targetId)
    exports.tk_jail:seizeItems(targetId)
    return true
end

--- targetId (optional): defaults to the calling player. For another player,
--- tk_jail itself returns 0 unless the caller has a job in
--- Config.PoliceJobs.other or an admin group. Waits on a server round trip
--- per tk_jail's own docs — call from inside a thread or event handler,
--- not a resource's top level.
function impl.GetJailTime(targetId)
    return exports.tk_jail:getSentence(targetId) or 0
end
