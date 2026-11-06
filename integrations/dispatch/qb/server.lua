--[[
    integrations/dispatch/qb/server.lua
    Targets qb-dispatch (resource name 'qb-dispatch'). Its generic custom-alert
    path is the 'dispatch:server:notify' event rather than a single export —
    confirmed from its own README examples. `dispatchcodename` has to match
    an entry in qb-dispatch's own sv_dispatchcodes.lua for the blip/sound to
    render as that code's configured style; if it doesn't match anything,
    qb-dispatch typically still shows a plain alert with no custom blip.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.qb = lib.dispatches.qb or {}

local impl = lib.dispatches.qb

--- options: { title?, message?, code?, coords?, jobs?, priority? }
function impl.Alert(options)
    options = options or {}
    local coords = options.coords or vector3(0.0, 0.0, 0.0)
    TriggerEvent('dispatch:server:notify', {
        dispatchcodename = options.code or 'custom',
        dispatchCode = options.code or '10-90',
        dispatchMessage = options.message or options.title or '',
        origin = { x = coords.x, y = coords.y, z = coords.z },
        priority = options.priority or 2,
        job = options.jobs or { 'police' }
    })
    return true
end
