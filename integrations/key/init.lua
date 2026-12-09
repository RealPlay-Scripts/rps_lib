--[[
    integrations/key/init.lua
    Selects which vehicle-key integration to use. Resource-based, like
    integrations/phone/init.lua — only one of these is realistically
    installed at once.

    Controlled by Config.Key in config.lua:
        Config.Key = 'auto' -- auto-detect ak47_vehiclekeys, jg-vehiclekeys, qbx_vehiclekeys, then qb-vehiclekeys, else none (default)
        Config.Key = 'ak47' -- force integrations/key/ak47 (ak47_vehiclekeys, multi-framework)
        Config.Key = 'jg'   -- force integrations/key/jg  (jg-vehiclekeys)
        Config.Key = 'qbx'  -- force integrations/key/qbx (qbx_vehiclekeys, Qbox's own — NOT qbx_core, which has no key exports)
        Config.Key = 'qb'   -- force integrations/key/qb  (qb-vehiclekeys, QBCore community resource)
        Config.Key = 'none' -- no vehicle-key integration
]]

lib = lib or {}
lib.keys = lib.keys or {} -- registry, filled by integrations/key/<name>/*.lua
lib.key = {
    name = 'none',
    impl = nil,
    ready = false
}

local KEY_LABELS = {
    ak47 = 'ak47_vehiclekeys',
    jg = 'jg-vehiclekeys',
    qbx = 'qbx_vehiclekeys (Qbox)',
    qb = 'qb-vehiclekeys (QBCore)',
    none = 'None'
}

-- Checked in this order when Config.Key is 'auto'. Only one of these is
-- realistically installed at once; the resource names themselves differ
-- from this integration's own short key/folder spelling
-- ('ak47_vehiclekeys'/'jg-vehiclekeys'/'qbx_vehiclekeys'/'qb-vehiclekeys' vs
-- 'ak47'/'jg'/'qbx'/'qb'). ak47_vehiclekeys is checked first since it's
-- multi-framework (works on any framework), same priority ak47_inventory
-- gets in the inventory module.
local KEY_RESOURCES = {
    { key = 'ak47', resourceName = 'ak47_vehiclekeys' },
    { key = 'jg',  resourceName = 'jg-vehiclekeys' },
    { key = 'qbx', resourceName = 'qbx_vehiclekeys' },
    { key = 'qb',  resourceName = 'qb-vehiclekeys' }
}

local function printBanner()
    local resourceName = GetCurrentResourceName()
    local side = IsDuplicityVersion() and 'server' or 'client'
    local label = KEY_LABELS[lib.key.name] or lib.key.name

    lib.printBanner('rps_lib - vehicle key detection', {
        { 'Resource', resourceName },
        { 'Side',     side },
        { 'Key',      label }
    })
end

local function detect()
    local forced = (Config and Config.Key) or 'auto'

    if forced ~= 'auto' then
        -- Also accept the resource name (e.g. 'jg-vehiclekeys' for 'jg'), a common mix-up.
        for _, candidate in ipairs(KEY_RESOURCES) do
            if forced == candidate.resourceName then forced = candidate.key end
        end
        if not lib.keys[forced] then
            print(('^1[rps_lib] Config.Key = "%s" is not a known integration (ak47, jg, qbx, qb, none) - vehicle keys disabled^7'):format(forced))
        end
        lib.key.name = forced
    else
        lib.key.name = 'none'
        for _, candidate in ipairs(KEY_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'started' then
                lib.key.name = candidate.key
                break
            end
        end
    end

    lib.key.impl = lib.keys[lib.key.name] or lib.keys.none
    lib.key.ready = true
    printBanner()
end

-- Wait for any candidate key resource to finish starting before detecting.
CreateThread(function()
    local function anyStarting()
        for _, candidate in ipairs(KEY_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'starting' then return true end
        end
        return false
    end

    while anyStarting() do
        Wait(50)
    end
    detect()
end)

--- Returns the selected vehicle-key integration name: 'ak47' | 'jg' | 'qbx' | 'qb' | 'none'
function GetKeyName()
    return lib.key.name
end

exports('GetKeyName', GetKeyName)
