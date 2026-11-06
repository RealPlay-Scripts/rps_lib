--[[
    integrations/dispatch/init.lua
    Selects which dispatch integration to use. Hybrid detection like
    integrations/bank/init.lua: qb-dispatch/y_dispatch/origen_police/
    ps-dispatch/tk_dispatch are specific resources, checked first regardless
    of framework; 'esx' is a native fallback (no third-party resource of its
    own — same philosophy as integrations/garages/esx-garage) only picked
    when none of those are running and the detected framework is esx.

    Controlled by Config.Dispatch in config.lua:
        Config.Dispatch = 'auto' -- auto-detect qb-dispatch/qbx(y_dispatch)/ox(origen_police)/ps(ps-dispatch)/tk(tk_dispatch), else esx (if that's the framework), else none (default)
        Config.Dispatch = 'qb'   -- force integrations/dispatch/qb   (qb-dispatch)
        Config.Dispatch = 'qbx'  -- force integrations/dispatch/qbx  (y_dispatch)
        Config.Dispatch = 'esx'  -- force integrations/dispatch/esx  (native broadcast, no dependency)
        Config.Dispatch = 'ox'   -- force integrations/dispatch/ox   (origen_police)
        Config.Dispatch = 'ps'   -- force integrations/dispatch/ps   (ps-dispatch)
        Config.Dispatch = 'tk'   -- force integrations/dispatch/tk   (tk_dispatch)
        Config.Dispatch = 'none' -- no dispatch integration
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {} -- registry, filled by integrations/dispatch/<name>/*.lua
lib.dispatch = {
    name = 'none',
    impl = nil,
    ready = false
}

local DISPATCH_LABELS = {
    qb = 'qb-dispatch',
    qbx = 'y_dispatch (Qbox)',
    esx = 'ESX (native broadcast, no dependency)',
    ox = 'origen_police',
    ps = 'ps-dispatch',
    tk = 'tk_dispatch',
    none = 'None'
}

-- Checked in this order when Config.Dispatch is 'auto'. Only one of these is
-- realistically installed at once.
local DISPATCH_RESOURCES = {
    { key = 'qb',  resourceName = 'qb-dispatch' },
    { key = 'qbx', resourceName = 'y_dispatch' },
    { key = 'ox',  resourceName = 'origen_police' },
    { key = 'ps',  resourceName = 'ps-dispatch' },
    { key = 'tk',  resourceName = 'tk_dispatch' }
}

local function printBanner()
    local resourceName = GetCurrentResourceName()
    local side = IsDuplicityVersion() and 'server' or 'client'
    local label = DISPATCH_LABELS[lib.dispatch.name] or lib.dispatch.name

    lib.printBanner('rps_lib - dispatch detection', {
        { 'Resource', resourceName },
        { 'Side',     side },
        { 'Dispatch', label }
    })
end

local function detect()
    local forced = (Config and Config.Dispatch) or 'auto'

    if forced ~= 'auto' then
        -- Also accept the resource name (e.g. 'tk_dispatch' for 'tk'), a common mix-up
        for _, candidate in ipairs(DISPATCH_RESOURCES) do
            if forced == candidate.resourceName then forced = candidate.key end
        end
        if not lib.dispatches[forced] then
            print(('^1[rps_lib] Config.Dispatch = "%s" is not a known integration (qb, qbx, esx, ox, ps, tk, none) - dispatch disabled^7'):format(forced))
        end
        lib.dispatch.name = forced
    else
        lib.dispatch.name = 'none'
        for _, candidate in ipairs(DISPATCH_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'started' then
                lib.dispatch.name = candidate.key
                break
            end
        end
        if lib.dispatch.name == 'none' and lib.framework.name == 'esx' then
            lib.dispatch.name = 'esx'
        end
    end

    lib.dispatch.impl = lib.dispatches[lib.dispatch.name] or lib.dispatches.none
    lib.dispatch.ready = true
    printBanner()
end

-- Framework detection must finish first (auto mode falls back on
-- lib.framework.name), and each resource-based candidate needs the chance
-- to leave 'starting'.
CreateThread(function()
    while not (lib.framework and lib.framework.ready) do
        Wait(50)
    end

    local function anyStarting()
        for _, candidate in ipairs(DISPATCH_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'starting' then return true end
        end
        return false
    end

    while anyStarting() do
        Wait(50)
    end
    detect()
end)

--- Returns the selected dispatch integration name: 'qb' | 'qbx' | 'esx' | 'ox' | 'ps' | 'tk' | 'none'
function GetDispatchName()
    return lib.dispatch.name
end

exports('GetDispatchName', GetDispatchName)

-- ─────────────────────────────────────────────
-- Search-area radius (blip.radius, in metres)
--
-- Integrations whose own dispatch draws the circle natively are listed in
-- NATIVE_RADIUS; for every other one, server/server.lua's DispatchAlert
-- sends 'rps_lib:dispatch:radius' to each matching player and the client
-- below draws the circle itself, so blip.radius works on every integration.
-- ─────────────────────────────────────────────

lib.dispatch.NATIVE_RADIUS = {
    esx = true,  -- esx/client.lua draws it (via lib.dispatch.drawRadius below)
    -- tk is deliberately NOT here: tk_dispatch drops the sprite when given a
    -- radius, so its integration omits it and rps_lib draws the circle instead
    none = true  -- no dispatch, no circle
}

if not IsDuplicityVersion() then
    --- Draws a temporary radius circle. blipCfg: { radius, color?, radiusAlpha?, duration? (seconds) }
    function lib.dispatch.drawRadius(coords, blipCfg)
        if not coords or not blipCfg or not blipCfg.radius or blipCfg.radius <= 0 then return end
        local radiusBlip = AddBlipForRadius(coords.x, coords.y, coords.z, blipCfg.radius + 0.0)
        SetBlipColour(radiusBlip, blipCfg.color or 1)
        SetBlipAlpha(radiusBlip, blipCfg.radiusAlpha or 100)
        SetBlipHighDetail(radiusBlip, true)
        SetBlipPriority(radiusBlip, 0) -- keep the circle under any sprite blip in the zone

        CreateThread(function()
            Wait((blipCfg.duration or 30) * 1000)
            if DoesBlipExist(radiusBlip) then RemoveBlip(radiusBlip) end
        end)
    end

    RegisterNetEvent('rps_lib:dispatch:radius', function(coords, blipCfg)
        lib.dispatch.drawRadius(coords, blipCfg)
    end)
end
