--[[
    integrations/dispatch/ox/server.lua
    Targets origen_police (resource name 'origen_police') — the common
    dispatch/MDT paired with ox_target/ox_inventory-based ("ox ecosystem")
    servers. There's no standalone "ox_dispatch" resource; origen_police is
    the closest real match. SendAlert takes one job per call, not a jobs
    array — confirmed via an installed rcore_doorlock bridge in this project
    (server/modules/bridge/dispatch/sv-origen_police.lua), which loops over
    its job list the same way this does.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.ox = lib.dispatches.ox or {}

local impl = lib.dispatches.ox

--- options: { title?, message?, coords?, jobs? }
function impl.Alert(options)
    options = options or {}
    local coords = options.coords or vector3(0.0, 0.0, 0.0)
    local jobs = options.jobs or { 'police' }

    for _, job in ipairs(jobs) do
        exports.origen_police:SendAlert({
            coords = coords,
            title = options.title or '',
            type = 'GENERAL',
            message = options.message or options.title or '',
            job = job
        })
    end
    return true
end
