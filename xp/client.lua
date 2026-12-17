--[[
    xp/client.lua
    Client half of the XP module (see xp/server.lua) — a local read-only
    cache synced from the server, NOT authoritative (same caveat as every
    other client-side "local echo" in this library, e.g. HasItem/GetItemCount
    — see INTEGRATION_GUIDE.md §6d). Ported from pickle_xp's client.lua; its
    original NUI menu was swapped for an ox_lib context menu since rps_lib
    already depends on ox_lib.
]]

local XPData = {}

RegisterNetEvent('rps_lib:client:xpCategories', function(categories)
    Config.XP.Categories = categories or Config.XP.Categories
end)

RegisterNetEvent('rps_lib:client:xpInit', function(data)
    XPData = data or {}
end)

RegisterNetEvent('rps_lib:client:xpUpdate', function(category, xp)
    XPData[category] = xp
end)

RegisterNetEvent('rps_lib:client:xpEvent', function(event, category, amount, total)
    if not Config.XP.NotifyXP then return end
    local cfg = Config.XP.Categories[category]
    if not cfg then return end
    if event == 'add' then
        Notify(('+%d XP (%s)'):format(amount, cfg.label), 'success')
    elseif event == 'remove' then
        Notify(('-%d XP (%s)'):format(amount, cfg.label), 'error')
    end
end)

function GetXP(category)
    if Config.XP.Enabled == false then return 0 end
    return tonumber(XPData[category]) or 0
end

function GetLevel(category)
    if Config.XP.Enabled == false then return 0 end
    return GetCategoryLevel(category, GetXP(category))
end

function GetXPData()
    local data = {}
    if Config.XP.Enabled == false then return data end
    for name, cfg in pairs(Config.XP.Categories) do
        local xp = GetXP(name)
        local level = GetCategoryLevel(name, xp)
        data[name] = { label = cfg.label, xp = xp, level = level, level_xp = GetLevelXP(name, level) }
    end
    return data
end

--- level_xp is the threshold for the CURRENT level (see xp/shared.lua), not the next one —
--- xp is capped to it here purely so the progress bar never shows over 100%.
local function showDisplay()
    local options = {}
    for _, v in pairs(GetXPData()) do
        local xp = math.min(v.xp, v.level_xp)
        local progress = v.level_xp > 0 and math.floor((xp / v.level_xp) * 100) or 100
        options[#options + 1] = {
            title = v.label,
            description = ('Level %d | XP: %d / %d (%d%%)'):format(v.level, xp, v.level_xp, progress),
            icon = 'star',
            iconColor = progress >= 75 and '#00ff00' or progress >= 50 and '#ffff00' or '#ff0000',
            disabled = true,
        }
    end
    if #options == 0 then options[1] = { title = 'No XP categories configured', disabled = true } end
    lib.registerContext({ id = 'rps_lib_xp_menu', title = 'XP', options = options })
    lib.showContext('rps_lib_xp_menu')
end

if Config.XP.MenuCommand and Config.XP.MenuCommand ~= '' then
    RegisterCommand(Config.XP.MenuCommand, showDisplay, false)
end

exports('GetXP', GetXP)
exports('GetLevel', GetLevel)
exports('GetXPData', GetXPData)

CreateThread(function()
    Wait(1500)
    TriggerServerEvent('rps_lib:server:xpInit')
end)
