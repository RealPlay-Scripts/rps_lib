--[[
    integrations/dispatch/qbx/server.lua
    Targets y_dispatch (resource name 'y_dispatch'), the Qbox-ecosystem
    dispatch. Its generic alert export (CustomCall) is client-side only
    (confirmed from its own client/exports.lua), so this resolves which
    online players hold a matching job and asks each of their clients to
    fire it locally — see client.lua for the other half.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.qbx = lib.dispatches.qbx or {}

local impl = lib.dispatches.qbx

--- options: { title?, message?, code?, coords?, jobs?, priority? }
function impl.Alert(options)
    options = options or {}
    local coords = options.coords or vector3(0.0, 0.0, 0.0)
    local jobs = options.jobs or { 'police' }
    local jobSet = {}
    for _, j in ipairs(jobs) do jobSet[j] = true end

    local notified = false
    for _, playerIdStr in ipairs(GetPlayers()) do
        local src = tonumber(playerIdStr)
        -- GetPlayerData is this library's own unified export (server/server.lua),
        -- already loaded by the time this runs even though it's declared after
        -- this file in fxmanifest.lua — Lua globals resolve at call time, not load time.
        local pData = GetPlayerData(src)
        if pData and pData.job and jobSet[pData.job.name] then
            TriggerClientEvent('rps_lib:dispatch:yDispatchAlert', src, {
                coords = coords,
                title = options.title or options.message or '',
                code = options.code,
                job = pData.job.name
            })
            notified = true
        end
    end
    return notified
end
