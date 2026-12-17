--[[
    integrations/gang/init.lua
    Selects which gang integration to use. Hybrid detection, same pattern as
    integrations/bank/init.lua: rcore_gangs is a specific resource (dynamic,
    player-created organizations — leader/members/rank/balance/vehicles/
    garage+storage points, nothing like it exists on qb/qbox), so it's
    checked first regardless of framework. qb-core and qbx_core each have
    their own NATIVE gang system (a static Shared.Gangs-style definition
    table, assigned to a player like a job — not a dynamic player-run
    organization), so those are only picked as framework-based fallbacks.

    Controlled by Config.Gang in config.lua:
        Config.Gang = 'auto'  -- auto-detect rcore_gangs, else qb/qbox (whichever is the framework), else none (default)
        Config.Gang = 'rcore' -- force integrations/gang/rcore (rcore_gangs)
        Config.Gang = 'qbox'  -- force integrations/gang/qbox (qbx_core native gangs)
        Config.Gang = 'qb'    -- force integrations/gang/qb (qb-core native gangs)
        Config.Gang = 'none'  -- no gang integration
]]

lib = lib or {}
lib.gangs = lib.gangs or {} -- registry, filled by integrations/gang/<name>/*.lua
lib.gang = {
    name = 'none',
    impl = nil,
    ready = false
}

local GANG_LABELS = {
    rcore = 'rcore_gangs',
    qbox = 'QBox (qbx_core native gangs)',
    qb = 'QBCore (native gangs)',
    none = 'None'
}

local function printBanner()
    local resourceName = GetCurrentResourceName()
    local side = IsDuplicityVersion() and 'server' or 'client'
    local label = GANG_LABELS[lib.gang.name] or lib.gang.name

    lib.printBanner('rps_lib - gang detection', {
        { 'Resource', resourceName },
        { 'Side',     side },
        { 'Gang',     label }
    })
end

local function detect()
    local forced = (Config and Config.Gang) or 'auto'

    if forced ~= 'auto' then
        lib.gang.name = forced
    else
        lib.gang.name = 'none'
        if GetResourceState('rcore_gangs') == 'started' then
            lib.gang.name = 'rcore'
        elseif lib.framework.name == 'qbox' then
            lib.gang.name = 'qbox'
        elseif lib.framework.name == 'qb' then
            lib.gang.name = 'qb'
        end
    end

    lib.gang.impl = lib.gangs[lib.gang.name] or lib.gangs.none
    lib.gang.ready = true
    printBanner()
end

-- Framework detection must finish first (auto mode falls back on
-- lib.framework.name), and rcore_gangs needs the chance to leave 'starting'.
CreateThread(function()
    while not (lib.framework and lib.framework.ready) do
        Wait(50)
    end

    while GetResourceState('rcore_gangs') == 'starting' do
        Wait(50)
    end
    detect()
end)

--- Returns the selected gang integration name: 'rcore' | 'qbox' | 'qb' | 'none'
function GetGangName()
    return lib.gang.name
end

exports('GetGangName', GetGangName)
