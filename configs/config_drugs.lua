--[[
    configs/config_drugs.lua
    Config for the rps_lib drugs module: drug USE tracking for drug tests
    (rps_policejob evidence). Works with any number of drug scripts at once.
]]

Config = Config or {}

--- Drug USE tracking (works with any number of drug scripts at the same time).
--- Every detected use fires the server event:
---     AddEventHandler('rps_lib:drugs:used', function(src, drug, hours, origin) end)
--- rps_policejob listens to it for drug tests. Detection sources:
---   Items   - item name -> drug type. Auto-detected on use with ox_inventory (no code needed).
---   Events  - events fired by your drug scripts (server or client side).
---   Presets - built-in event lists, only active when that resource is installed.
---   Exports - from any script:
---       server: exports.rps_lib:MarkDrugUse(source, 'meth', 4)
---       client: exports.rps_lib:ReportDrugUse('meth', 4)
Config.DrugUse = {
    Enabled = true,
    DefaultHours = 2,    -- how long a player tests positive when no time is given
    MaxClientHours = 12, -- cap for uses reported from the client

    Items = {
        ['weed']        = 'weed',
        ['joint']       = 'weed',
        ['coke']        = 'cocaine',
        ['cokebaggy']   = 'cocaine',
        ['crack_baggy'] = 'cocaine',
        ['xtc']         = 'ecstacy',
        ['xtcbaggy']    = 'ecstacy',
        ['meth']        = 'meth',
        ['oxy']         = 'oxycodone',
    },

    -- type = 'server' | 'client'          (default 'server')
    -- drug = fixed drug type, OR drugArg = argument number holding the drug/item name
    --        (drugMap translates that value, e.g. { joint = 'weed' }; Items above is used as fallback)
    -- hours = positive time (default DefaultHours)
    -- sourceArg = argument number holding the player id, for events fired server-to-server
    -- matchArg / matchSubfield / matchValue = only count it when that argument equals matchValue
    -- rps_policejob's TempConfig.DrugTesting.EventTriggers are added here automatically (UseRpsLib = true).
    Events = {
        --{ event = 'mydrugs:server:useMeth', type = 'server', drug = 'meth', hours = 4 },
        --{ event = 'mydrugs:client:onUse', type = 'client', drugArg = 1, drugMap = { joint = 'weed' } },
        --{ event = 'otherdrugs:used', type = 'server', sourceArg = 1, drugArg = 2 },
    },

    -- Presets are only used when that resource is installed. A preset holds event lines,
    -- and/or `items` (item name -> drug type) that are added to Items above.
    Presets = {
        -- rcore_drugs has no drug-use event, so its usable drugs are detected on item use (ox_inventory).
        ['rcore_drugs'] = {
            items = {
                ['joint']    = 'weed',
                ['meth']     = 'meth',
                ['coke_bag'] = 'cocaine',
                ['coke_toy'] = 'cocaine',
            },
        },
        ['qb-smallresources'] = {
            { event = 'consumables:server:useMeth',       drug = 'meth' },
            { event = 'consumables:server:useOxy',        drug = 'oxycodone' },
            { event = 'consumables:server:useXTCBaggy',   drug = 'ecstacy' },
            { event = 'consumables:server:useCrackBaggy', drug = 'cocaine' },
            { event = 'consumables:server:useCokeBaggy',  drug = 'cocaine' },
        },
    },
}
