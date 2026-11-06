--[[
    integrations/dispatch/qbx/client.lua
    y_dispatch's generic CustomCall(data) export is client-only, triggered
    here in response to server.lua resolving which players should see it.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.qbx = lib.dispatches.qbx or {}

RegisterNetEvent('rps_lib:dispatch:yDispatchAlert', function(data)
    -- y_dispatch's own CustomCall unconditionally reads data.sound.name —
    -- omitting `sound` entirely throws inside that resource (confirmed by
    -- reading its client/exports.lua), so it's always passed here.
    exports.y_dispatch:CustomCall({
        coords = data.coords,
        job = { data.job },
        title = data.title,
        tencode = data.code,
        sound = { name = 'Lose_1st', ref = 'GTAO_FM_Events_Soundset' }
    })
end)
