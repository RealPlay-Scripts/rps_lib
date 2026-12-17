--[[
    xp/server.lua
    XP/leveling module, ported from pickle_xp (github.com/.../pickle_xp-main)
    and rebuilt on rps_lib's own framework abstraction instead of its
    original oxmysql + per-framework bridge: persistence goes through
    GetPlayerMetadata/SetPlayerMetadata (saved with the character on
    ESX/QBCore/Qbox, in-memory only on standalone — same caveat as every
    other rps_lib feature built on player metadata), so no extra database
    table or oxmysql dependency is introduced. Keyed by `source`, same as
    GetPlayerMetadata/SetPlayerMetadata already are — no separate identifier
    lookup needed.

    Note: pickle_xp's own GetPlayerXPData(source, name) called
    GetPlayerXP(k) without `source` inside its per-category loop (a real bug
    in the original - it passed the category key where source belonged).
    GetXPData below calls GetXP(source, name) correctly instead.
]]

local META_KEY = 'rps_xp'

local function allXP(source)
    return GetPlayerMetadata(source, META_KEY) or {}
end

function GetXP(source, category)
    if Config.XP.Enabled == false then return 0 end
    return tonumber(allXP(source)[category]) or 0
end

function GetLevel(source, category)
    if Config.XP.Enabled == false then return 0 end
    return GetCategoryLevel(category, GetXP(source, category))
end

function GetXPData(source)
    local data = {}
    if Config.XP.Enabled == false then return data end
    for name, cfg in pairs(Config.XP.Categories) do
        local xp = GetXP(source, name)
        local level = GetCategoryLevel(name, xp)
        data[name] = { label = cfg.label, xp = xp, level = level, level_xp = GetLevelXP(name, level) }
    end
    return data
end

--- Writes `xp` (already clamped to the category's curve) and pushes it to the owning client.
--- `event`/`amount` (optional) also fire a notification event for AddXP/RemoveXP.
local function writeXP(source, category, xp, event, amount)
    local cfg = Config.XP.Categories[category]
    if not cfg then
        lib.print(('xp category "%s" does not exist'):format(tostring(category)))
        return false
    end
    xp = math.max(0, math.min(xp, GetLevelXP(category, cfg.maxLevel)))
    local data = allXP(source)
    data[category] = xp
    local ok = SetPlayerMetadata(source, META_KEY, data) == true
    TriggerClientEvent('rps_lib:client:xpUpdate', source, category, xp)
    if event then TriggerClientEvent('rps_lib:client:xpEvent', source, event, category, amount, xp) end
    return ok
end

function AddXP(source, category, amount)
    if Config.XP.Enabled == false then return false end
    amount = tonumber(amount)
    if not amount or amount < 0 then return false end
    return writeXP(source, category, GetXP(source, category) + amount, 'add', amount)
end

function RemoveXP(source, category, amount)
    if Config.XP.Enabled == false then return false end
    amount = tonumber(amount)
    if not amount or amount < 0 then return false end
    return writeXP(source, category, GetXP(source, category) - amount, 'remove', amount)
end

function SetXP(source, category, amount)
    if Config.XP.Enabled == false then return false end
    amount = tonumber(amount)
    if not amount then return false end
    return writeXP(source, category, amount)
end

--- Registers a new category at runtime (e.g. from another resource's own startup) and
--- broadcasts the updated category table to every connected client.
function RegisterXPCategory(name, label, xpStart, xpFactor, maxLevel)
    Config.XP.Categories[name] = { label = label, xpStart = xpStart, xpFactor = xpFactor, maxLevel = maxLevel }
    TriggerClientEvent('rps_lib:client:xpCategories', -1, Config.XP.Categories)
end

local function sendInitialXP(source)
    TriggerClientEvent('rps_lib:client:xpCategories', source, Config.XP.Categories)
    TriggerClientEvent('rps_lib:client:xpInit', source, allXP(source))
end

-- ESX/QBCore/Qbox: pushed automatically once the character is ready.
AddEventHandler('rps_lib:server:playerLoaded', sendInitialXP)

-- Standalone (no playerLoaded event) and resource-restart fallback: the client asks on start.
RegisterNetEvent('rps_lib:server:xpInit', function() sendInitialXP(source) end)

exports('GetXP', GetXP)
exports('GetLevel', GetLevel)
exports('GetXPData', GetXPData)
exports('AddXP', AddXP)
exports('RemoveXP', RemoveXP)
exports('SetXP', SetXP)
exports('RegisterXPCategory', RegisterXPCategory)
