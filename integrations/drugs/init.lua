--[[
    integrations/drugs/init.lua
    Selects which drugs integration to use. Resource-based, like
    integrations/phone/init.lua — only one of these is realistically
    installed at once.

    rcore_drugs' real public API (confirmed against its own docs) isn't a
    generic "plant/harvest/sell" surface — it has no exports or events for
    planting, harvesting, processing, NPC selling, addiction/overdose, or
    police detection at all. What it actually exposes is a generic minigame
    system (client) used by its own processing minigames, a lab-upgrade/
    bonus query system (server, keyed by labId), and one deal-completion
    event. This module wraps exactly that — see client.lua/server.lua in
    each provider folder for the real signatures.

    Controlled by Config.Drugs in config.lua:
        Config.Drugs = 'auto'  -- auto-detect rcore_drugs, else none (default)
        Config.Drugs = 'rcore' -- force integrations/drugs/rcore (rcore_drugs)
        Config.Drugs = 'none'  -- no drugs integration
]]

lib = lib or {}
lib.drugs = lib.drugs or {} -- registry, filled by integrations/drugs/<name>/*.lua
lib.drug = {
    name = 'none',
    impl = nil,
    ready = false
}

local DRUGS_LABELS = {
    rcore = 'rcore_drugs',
    none = 'None'
}

-- Checked in this order when Config.Drugs is 'auto'. Only one of these is
-- realistically installed at once.
local DRUGS_RESOURCES = {
    { key = 'rcore', resourceName = 'rcore_drugs' }
}

local function printBanner()
    local resourceName = GetCurrentResourceName()
    local side = IsDuplicityVersion() and 'server' or 'client'
    local label = DRUGS_LABELS[lib.drug.name] or lib.drug.name

    lib.printBanner('rps_lib - drugs detection', {
        { 'Resource', resourceName },
        { 'Side',     side },
        { 'Drugs',    label }
    })
end

local function detect()
    local forced = (Config and Config.Drugs) or 'auto'

    if forced ~= 'auto' then
        -- Also accept the resource name (e.g. 'rcore_drugs' for 'rcore'), a common mix-up.
        for _, candidate in ipairs(DRUGS_RESOURCES) do
            if forced == candidate.resourceName then forced = candidate.key end
        end
        if not lib.drugs[forced] then
            print(('^1[rps_lib] Config.Drugs = "%s" is not a known integration (rcore, none) - drugs disabled^7'):format(forced))
        end
        lib.drug.name = forced
    else
        lib.drug.name = 'none'
        for _, candidate in ipairs(DRUGS_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'started' then
                lib.drug.name = candidate.key
                break
            end
        end
    end

    lib.drug.impl = lib.drugs[lib.drug.name] or lib.drugs.none
    lib.drug.ready = true
    printBanner()
end

-- Wait for any candidate drugs resource to finish starting before detecting.
CreateThread(function()
    local function anyStarting()
        for _, candidate in ipairs(DRUGS_RESOURCES) do
            if GetResourceState(candidate.resourceName) == 'starting' then return true end
        end
        return false
    end

    while anyStarting() do
        Wait(50)
    end
    detect()
end)

--- Returns the selected drugs integration name: 'rcore' | 'none'
function GetDrugsName()
    return lib.drug.name
end

exports('GetDrugsName', GetDrugsName)

--[[
    Drug USE tracking - multi drug script. Independent of the provider above,
    so any number of drug scripts can report uses at the same time.
    Configured by Config.DrugUse (configs/config_drugs.lua). Every use fires
    the server event 'rps_lib:drugs:used'(src, drug, hours, origin).
]]

if not (Config and Config.DrugUse) then
    print('^3[rps_lib] configs/config_drugs.lua was not loaded - run "refresh" or restart the server. Drug use tracking runs with exports only.^7')
end

local DrugUse = (Config and Config.DrugUse) or {}
local IS_SERVER = IsDuplicityVersion()

local function packArgs(...)
    return { n = select('#', ...), ... }
end

-- Resolves the drug type of an event definition from its arguments.
local function resolveDrug(def, args)
    -- optional filter: only count the use when argument `matchArg` (or its matchSubfield) equals matchValue
    if def.matchArg and def.matchValue ~= nil then
        local value = args[def.matchArg]
        if type(value) == 'table' and def.matchSubfield then value = value[def.matchSubfield] end
        if value ~= def.matchValue then return nil end
    end

    if def.drug then return def.drug end
    if not def.drugArg then return nil end

    local value = args[def.drugArg]
    if type(value) == 'table' then
        value = (def.drugSubfield and value[def.drugSubfield]) or value.name or value.item or value.drug
    end
    if type(value) ~= 'string' then return nil end

    if def.drugMap then
        return def.drugMap[value]
    end
    return (DrugUse.Items and DrugUse.Items[value]) or value
end

if IS_SERVER then
    local Active = {} -- [src] = { [drug] = expiresAt }

    local function validDrug(drug)
        return type(drug) == 'string' and #drug > 0 and #drug <= 32
    end

    --- Marks a drug use for a player and notifies every listener.
    --- @param src number player server id
    --- @param drug string drug type (e.g. 'meth')
    --- @param hours? number positive time in hours (default Config.DrugUse.DefaultHours)
    --- @param origin? string where it came from (item name, event, resource)
    function MarkDrugUse(src, drug, hours, origin)
        src = tonumber(src)
        if not src or src <= 0 or not GetPlayerName(src) then return false end
        if not validDrug(drug) then return false end

        hours = tonumber(hours) or DrugUse.DefaultHours or 2
        if hours <= 0 then return false end

        Active[src] = Active[src] or {}
        Active[src][drug] = os.time() + math.floor(hours * 3600)

        if Config.Debug then
            print(('[rps_lib] drug use: %s -> %s (%sh, %s)'):format(src, drug, hours, origin or 'unknown'))
        end

        TriggerEvent('rps_lib:drugs:used', src, drug, hours, origin or GetInvokingResource() or 'unknown')
        return true
    end

    --- Returns { [drug] = secondsLeft } for a player.
    function GetActiveDrugs(src)
        local list, now = {}, os.time()
        for drug, expires in pairs(Active[tonumber(src)] or {}) do
            if expires > now then list[drug] = expires - now end
        end
        return list
    end

    function IsOnDrug(src, drug)
        local expires = Active[tonumber(src)] and Active[tonumber(src)][drug]
        return expires ~= nil and expires > os.time()
    end

    function ClearDrugUse(src, drug)
        src = tonumber(src)
        if not Active[src] then return end
        if drug then Active[src][drug] = nil else Active[src] = nil end
        TriggerEvent('rps_lib:drugs:cleared', src, drug)
    end

    --- Returns the drug type an item counts as, or nil.
    function GetDrugForItem(itemName)
        return DrugUse.Items and DrugUse.Items[itemName] or nil
    end

    local registeredEvents = {}
    local runtimeClientDefs = {}

    --- Registers an event from a drug script. Same fields as Config.DrugUse.Events.
    function RegisterDrugEvent(def)
        if type(def) ~= 'table' or type(def.event) ~= 'string' then return false end
        if def.type == 'client' then
            -- client events must be registered client-side; sent to everyone now and to later joiners.
            runtimeClientDefs[#runtimeClientDefs + 1] = def
            TriggerClientEvent('rps_lib:drugs:registerClientEvent', -1, def)
            return true
        end
        local key = def.event .. ':' .. tostring(def.drug or def.drugArg) .. ':' .. tostring(def.matchValue)
        if registeredEvents[key] then return true end
        registeredEvents[key] = true

        RegisterNetEvent(def.event, function(...)
            local args = packArgs(...)
            local src = tonumber(source)
            if (not src or src <= 0) and def.sourceArg then
                local v = args[def.sourceArg]
                src = tonumber(type(v) == 'table' and (v.source or v.src or v.playerId) or v)
            end
            if not src or src <= 0 then
                print(('^3[rps_lib] drug event %s: no player source found (set sourceArg)^7'):format(def.event))
                return
            end
            local drug = resolveDrug(def, args)
            if drug then MarkDrugUse(src, drug, def.hours, def.event) end
        end)
        return true
    end

    exports('MarkDrugUse', MarkDrugUse)
    exports('GetActiveDrugs', GetActiveDrugs)
    exports('IsOnDrug', IsOnDrug)
    exports('ClearDrugUse', ClearDrugUse)
    exports('GetDrugForItem', GetDrugForItem)
    exports('RegisterDrugEvent', RegisterDrugEvent)

    AddEventHandler('playerDropped', function()
        Active[source] = nil
    end)

    RegisterNetEvent('rps_lib:drugs:requestClientEvents', function()
        local src = source
        for _, def in ipairs(runtimeClientDefs) do
            TriggerClientEvent('rps_lib:drugs:registerClientEvent', src, def)
        end
    end)

    -- Uses reported from a client (client-type events / ReportDrugUse export).
    RegisterNetEvent('rps_lib:drugs:report', function(drug, hours, origin)
        local src = source
        hours = tonumber(hours) or DrugUse.DefaultHours or 2
        hours = math.min(hours, DrugUse.MaxClientHours or 12)
        MarkDrugUse(src, drug, hours, type(origin) == 'string' and origin:sub(1, 64) or 'client')
    end)

    if DrugUse.Enabled ~= false then
        CreateThread(function()
            local count = 0

            for _, def in ipairs(DrugUse.Events or {}) do
                if def.type ~= 'client' and RegisterDrugEvent(def) then count = count + 1 end
            end

            local presetsUsed = {}
            for resource, defs in pairs(DrugUse.Presets or {}) do
                if GetResourceState(resource) ~= 'missing' then
                    presetsUsed[#presetsUsed + 1] = resource
                    for _, def in ipairs(defs) do
                        if def.type ~= 'client' and RegisterDrugEvent(def) then count = count + 1 end
                    end
                    -- preset items are added to Items (Items config wins on conflicts)
                    if type(defs.items) == 'table' then
                        DrugUse.Items = DrugUse.Items or {}
                        for item, drug in pairs(defs.items) do
                            if DrugUse.Items[item] == nil then DrugUse.Items[item] = drug end
                        end
                    end
                end
            end

            -- ox_inventory: detect drug items on use, no edits to the drug script needed.
            local hooked = false
            if DrugUse.Items and next(DrugUse.Items) then
                while GetResourceState('ox_inventory') == 'starting' do Wait(100) end
                if GetResourceState('ox_inventory') == 'started' then
                    local filter = {}
                    for item in pairs(DrugUse.Items) do filter[item] = true end
                    hooked = pcall(function()
                        exports.ox_inventory:registerHook('usingItem', function(payload)
                            local item = payload.item
                            local name = type(item) == 'table' and item.name or item
                            local drug = name and DrugUse.Items[name]
                            if drug then
                                local src = payload.source
                                SetTimeout(0, function() MarkDrugUse(src, drug, nil, name) end)
                            end
                            return true
                        end, { itemFilter = filter })
                    end)
                end
            end

            lib.printBanner('rps_lib - drug use tracking', {
                { 'Events',  tostring(count) },
                { 'Presets', #presetsUsed > 0 and table.concat(presetsUsed, ', ') or 'none' },
                { 'Items',   hooked and 'ox_inventory hook' or 'exports only' },
            })
        end)
    end
else
    local registeredClient = {}

    --- Reports a drug use for the local player.
    function ReportDrugUse(drug, hours, origin)
        if type(drug) ~= 'string' then return false end
        TriggerServerEvent('rps_lib:drugs:report', drug, hours, origin or GetInvokingResource())
        return true
    end

    local function registerClientEvent(def)
        if type(def) ~= 'table' or type(def.event) ~= 'string' then return end
        local key = def.event .. ':' .. tostring(def.drug or def.drugArg) .. ':' .. tostring(def.matchValue)
        if registeredClient[key] then return end
        registeredClient[key] = true

        RegisterNetEvent(def.event, function(...)
            local drug = resolveDrug(def, packArgs(...))
            if drug then ReportDrugUse(drug, def.hours, def.event) end
        end)
    end

    exports('ReportDrugUse', ReportDrugUse)
    RegisterNetEvent('rps_lib:drugs:registerClientEvent', registerClientEvent)
    TriggerServerEvent('rps_lib:drugs:requestClientEvents')

    if DrugUse.Enabled ~= false then
        for _, def in ipairs(DrugUse.Events or {}) do
            if def.type == 'client' then registerClientEvent(def) end
        end
        for resource, defs in pairs(DrugUse.Presets or {}) do
            if GetResourceState(resource) ~= 'missing' then
                for _, def in ipairs(defs) do
                    if def.type == 'client' then registerClientEvent(def) end
                end
            end
        end
    end
end
