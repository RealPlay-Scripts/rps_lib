--[[
    integrations/dispatch/esx/server.lua
    No single canonical "ESX dispatch" resource exists the way qb-dispatch/
    ps-dispatch/tk_dispatch do for their ecosystems, so — same philosophy as
    integrations/garages/esx-garage — this is a native implementation with no
    third-party dependency: broadcast directly to every online player whose
    job matches, each client drawing its own blip (see client.lua).
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.esx = lib.dispatches.esx or {}

local impl = lib.dispatches.esx

--- options: { title?, message?, code?, coords?, jobs?, blip? }
--- blip: { sprite?, color?, scale?, duration? (seconds), radius? (metres), radiusAlpha? }
function impl.Alert(options)
    options = options or {}
    local coords = options.coords or vector3(0.0, 0.0, 0.0)
    local jobs = options.jobs or { 'police' }
    local jobSet = {}
    for _, j in ipairs(jobs) do jobSet[j] = true end

    local notified = false
    for _, playerIdStr in ipairs(GetPlayers()) do
        local src = tonumber(playerIdStr)
        local pData = GetPlayerData(src)
        if pData and pData.job and jobSet[pData.job.name] then
            TriggerClientEvent('rps_lib:dispatch:nativeAlert', src, {
                title = options.title,
                message = options.message,
                code = options.code,
                coords = coords,
                blip = options.blip
            })
            notified = true
        end
    end
    return notified
end
