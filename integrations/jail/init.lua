--[[
    integrations/jail/init.lua
    Selects which jail integration to use. Resource-based, like
    integrations/phone/init.lua — only one of these is realistically
    installed at once.

    Both sides exist, but they're NOT equivalent: the server functions
    (JailPlayer/UnjailPlayer/GetJailTime/IsJailed/GetJailedPlayers/
    SeizeItems/RemoveSentence, all in server.lua) are the authoritative,
    unchecked path — enforcing who's allowed to jail someone is the
    caller's job, same as HasPermission/CreateUseableItem elsewhere in this
    library. The client functions (JailPlayer/SeizeItems/GetJailTime, in
    client.lua) go through tk_jail's own client exports instead, which
    layer the calling (local) player's own job/admin-group permission check
    and its own caps (a time limit, a shorter notes length, a proximity
    requirement) on top of the same underlying action — useful when you
    want tk_jail's own permission check enforced automatically rather than
    re-checking it server-side yourself. There's no client UnjailPlayer —
    tk_jail's own client unjail export does nothing.

    Controlled by Config.Jail in config.lua:
        Config.Jail = 'auto' -- auto-detect tk_jail, else none (default)
        Config.Jail = 'tk'   -- force integrations/jail/tk (tk_jail)
        Config.Jail = 'none' -- no jail integration
]]

lib = lib or {}
lib.jails = lib.jails or {} -- registry, filled by integrations/jail/<name>/*.lua
lib.jail = {
    name = 'none',
    impl = nil,
    ready = false
}

local JAIL_LABELS = {
    tk = 'tk_jail',
    none = 'None'
}

-- Checked in this order when Config.Jail is 'auto'. Only one of these is
-- realistically installed at once.
local JAIL_RESOURCES = {
    { key = 'tk', resourceName = 'tk_jail' }
}

local function printBanner()
    local resourceName = GetCurrentResourceName()
    local side = IsDuplicityVersion() and 'server' or 'client'
    local label = JAIL_LABELS[lib.jail.name] or lib.jail.name

    lib.printBanner('rps_lib - jail detection', {
        { 'Resource', resourceName },
        { 'Side',     side },
        { 'Jail',     label }
    })
end

local function detect()
    local forced = (Config and Config.Jail) or 'auto'

    if forced ~= 'auto' then
        -- Also accept the resource name (e.g. 'tk_jail' for 'tk'), a common mix-up.
        for _, candidate in ipairs(JAIL_RESOURCES) do
            if forced == candidate.resourceName then forced = candidate.key end
        end
        if not lib.jails[forced] then
            print(('^1[rps_lib] Config.Jail = "%s" is not a known integration (tk, none) - jail disabled^7'):format(forced))
        end
        lib.jail.name = forced
    else
        lib.jail.name = 'none'
        for _, candidate in ipairs(JAIL_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'started' then
                lib.jail.name = candidate.key
                break
            end
        end
    end

    lib.jail.impl = lib.jails[lib.jail.name] or lib.jails.none
    lib.jail.ready = true
    printBanner()
end

-- Wait for any candidate jail resource to finish starting before detecting.
CreateThread(function()
    local function anyStarting()
        for _, candidate in ipairs(JAIL_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'starting' then return true end
        end
        return false
    end

    while anyStarting() do
        Wait(50)
    end
    detect()
end)

--- Returns the selected jail integration name: 'tk' | 'none'
function GetJailName()
    return lib.jail.name
end

exports('GetJailName', GetJailName)
