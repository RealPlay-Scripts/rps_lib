--[[
    integrations/ambulancejob/ak47_ambulancejob/server.lua
    Targets ak47_ambulancejob (resource name 'ak47_ambulancejob', multi-
    framework, same author as ak47_inventory). Confirmed against its real
    documented API:
    https://docs.menanak47.com/multi-framework/ak47_ambulancejob/triggers
    https://docs.menanak47.com/multi-framework/ak47_ambulancejob/exports

    No server-side death/down check is documented anywhere for this resource —
    IsPlayerDown/IsPlayerDead are CLIENT-only exports (exports are per-side in
    FiveM; a client export can't be called from server-side code at all), and
    no statebag is documented either. Rather than guess a query that doesn't
    exist, this tracks state itself by listening for the documented
    server-received triggers (ak47_ambulancejob:onPlayerDown / onPlayerDeath /
    onPlayerRevive — all fired via TriggerServerEvent, so the player's own
    source is available as the implicit `source` global, same as any other
    net event). This is best-effort: a player who was already dead/down
    before this resource started tracking won't be reflected until the next
    relevant trigger fires for them.
]]

lib = lib or {}
lib.ambulances = lib.ambulances or {}
lib.ambulances.ak47_ambulancejob = lib.ambulances.ak47_ambulancejob or {}

local impl = lib.ambulances.ak47_ambulancejob

local deadState = {}

RegisterNetEvent('ak47_ambulancejob:onPlayerDown', function()
    local src = source
    deadState[src] = deadState[src] or {}
    deadState[src].down = true
end)

RegisterNetEvent('ak47_ambulancejob:onPlayerDeath', function()
    local src = source
    deadState[src] = deadState[src] or {}
    deadState[src].dead = true
end)

RegisterNetEvent('ak47_ambulancejob:onPlayerRevive', function()
    deadState[source] = nil
end)

AddEventHandler('playerDropped', function()
    deadState[source] = nil
end)

--- Best-effort — see header caveat. True once this resource has observed a
--- down/death trigger for that player with no revive trigger since.
function impl.IsPlayerDead(source)
    local state = deadState[source]
    return state ~= nil and (state.dead == true or state.down == true)
end

--- Tells that client to self-revive via ak47_ambulancejob's own documented
--- client-side revive event (same technique the qb-/esx_ambulancejob
--- integrations in this library use for their own revive events).
function impl.RevivePlayer(source)
    TriggerClientEvent('ak47_ambulancejob:revive', source)
end
