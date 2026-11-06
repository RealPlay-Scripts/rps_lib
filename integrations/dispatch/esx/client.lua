 --[[
    integrations/dispatch/esx/client.lua
    Renders the native alert server.lua sends: a notification plus a
    temporary map blip at the incident coords. No third-party dependency.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.esx = lib.dispatches.esx or {}

RegisterNetEvent('rps_lib:dispatch:nativeAlert', function(data)
    data = data or {}

    -- Notification is isolated so an error in the notification resource can't
    -- stop the blips below from being drawn
    if ShowNotification then
        local ok, err = pcall(ShowNotification, { title = data.title, description = data.message, type = 'error' })
        if not ok then print(('^3[rps_lib] dispatch notification failed: %s^7'):format(tostring(err))) end
    end

    local coords = data.coords
    if not coords then return end
    coords = vector3(coords.x, coords.y, coords.z)

    local blipCfg = data.blip or {}

    -- Optional search-area circle (blip.radius, in metres) — see dispatch/init.lua.
    -- Created BEFORE the sprite blip: blips draw in creation order, so a circle
    -- added afterwards covers the sprite in the middle of the zone.
    lib.dispatch.drawRadius(coords, blipCfg)

    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, blipCfg.sprite or 161)
    SetBlipDisplay(blip, 4)
    SetBlipColour(blip, blipCfg.color or 1)
    SetBlipScale(blip, blipCfg.scale or 0.9)
    SetBlipAsShortRange(blip, false)
    SetBlipPriority(blip, 12)
    SetBlipFlashes(blip, true)
    SetBlipFlashTimer(blip, 10000) -- flash for 10s, then stay solid
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(data.title or data.code or 'Dispatch')
    EndTextCommandSetBlipName(blip)

    CreateThread(function()
        Wait((blipCfg.duration or 30) * 1000)
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end)
end)
