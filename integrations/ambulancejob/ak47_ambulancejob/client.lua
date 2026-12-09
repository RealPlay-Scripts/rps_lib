--[[
    integrations/ambulancejob/ak47_ambulancejob/client.lua
    Targets ak47_ambulancejob. IsPlayerDown/IsPlayerDead are its own
    documented client exports (id optional, defaults to the local player) —
    it distinguishes "down" (incapacitated, not yet dead) from "dead" (fully
    dead/bled out), same as qb-ambulancejob's isdead/inlaststand metadata, so
    both are checked here for parity with that provider.
    https://docs.menanak47.com/multi-framework/ak47_ambulancejob/exports
]]

lib = lib or {}
lib.ambulances = lib.ambulances or {}
lib.ambulances.ak47_ambulancejob = lib.ambulances.ak47_ambulancejob or {}

local impl = lib.ambulances.ak47_ambulancejob

--- True if the local player is dead OR down/incapacitated (not yet dead).
--- The docs say `id` is optional and defaults to the local player, but that
--- default wasn't reliable against an installed copy (both exports returned
--- false for a confirmed-incapacitated local player with no id passed) — so
--- this passes the local player's own server id explicitly instead of relying
--- on it. Each export call is wrapped in pcall so a throwing/missing export
--- fails safe to "not dead" instead of erroring out the whole check, with a
--- one-time console warning so a real problem isn't silently swallowed.
local warnedBroken = false
function impl.IsPlayerDead()
    local playerId = GetPlayerServerId(PlayerId())

    local okDown, isDown = pcall(function()
        return exports['ak47_ambulancejob']:IsPlayerDown(playerId)
    end)
    local okDead, isDead = pcall(function()
        return exports['ak47_ambulancejob']:IsPlayerDead(playerId)
    end)

    if (not okDown or not okDead) and not warnedBroken then
        warnedBroken = true
        lib.print('ak47_ambulancejob IsPlayerDown/IsPlayerDead export call failed — check it\'s actually running and the export names/signature still match the docs')
    end

    return (okDown and isDown == true) or (okDead and isDead == true)
end

--- Revives the local player via ak47_ambulancejob's own documented revive event.
function impl.RevivePlayer()
    TriggerEvent('ak47_ambulancejob:revive')
end
