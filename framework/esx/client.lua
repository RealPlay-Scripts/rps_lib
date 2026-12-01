--[[
    framework/esx/client.lua
    ESX client-side implementation of the lib.framework.impl interface.
]]

lib = lib or {}
lib.frameworks = lib.frameworks or {}
lib.frameworks.esx = lib.frameworks.esx or {}

local ESX = nil
local function getObject()
    if not ESX then
        ESX = exports['es_extended']:getSharedObject()
    end
    return ESX
end

local impl = lib.frameworks.esx

-- Consumers call GetPlayerData from per-frame loops; each uncached call pulls
-- ESX's full PlayerData (inventory/loadout/accounts) across the resource
-- boundary. Cache the normalized result, dropped on any ESX player-data
-- change and refreshed at least once per second as a safety net.
local CACHE_TTL = 1000
local cached, cachedAt = nil, 0

local function invalidate() cached = nil end
for _, ev in ipairs({ 'esx:playerLoaded', 'esx:onPlayerLogout', 'esx:setJob', 'esx:setAccountMoney', 'esx:setPlayerData' }) do
    RegisterNetEvent(ev, invalidate)
end

local buildPlayerData

function impl.GetPlayerData()
    local now = GetGameTimer()
    if cached and now - cachedAt < CACHE_TTL then return cached end
    cached, cachedAt = buildPlayerData(), now
    return cached
end

buildPlayerData = function()
    local px = getObject().GetPlayerData()
    -- ESX doesn't expose separate first/last name fields on the client
    -- PlayerData object the way it does server-side (xPlayer.get('firstName')),
    -- so this is a best-effort split of the full display name.
    local firstname, lastname = px.name, nil
    if px.name then
        local first, rest = px.name:match('^(%S+)%s*(.*)$')
        if first then firstname, lastname = first, (rest ~= '' and rest or nil) end
    end
    return {
        source = PlayerId(),
        identifier = px.identifier,
        name = px.name,
        firstname = firstname,
        lastname = lastname,
        job = px.job and {
            name = px.job.name,
            label = px.job.label,
            grade = { level = px.job.grade, name = px.job.grade_label },
            isboss = (px.job.grade_name == 'boss')
        },
        money = px.money
    }
end

function impl.Notify(message, notifyType)
    getObject().ShowNotification(message)
end
