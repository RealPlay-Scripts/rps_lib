--[[
    integrations/dispatch/ps/server.lua
    Targets ps-dispatch (resource name 'ps-dispatch', Project Sloth —
    QBCore/Qbox). CustomAlert is its documented job-wide custom-alert export;
    field names here (message/code/coords/jobs/priority) are inferred from
    its sibling SendTargetedAlert export's confirmed data shape plus its own
    tutorial examples, not from reading CustomAlert's exact source directly
    — best-effort, check against your installed copy if fields don't map
    as expected.
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.ps = lib.dispatches.ps or {}

local impl = lib.dispatches.ps

--- options: { title?, message?, code?, coords?, jobs?, priority? }
function impl.Alert(options)
    options = options or {}
    local coords = options.coords or vector3(0.0, 0.0, 0.0)
    exports['ps-dispatch']:CustomAlert({
        message = options.message or options.title or '',
        code = options.code,
        coords = coords,
        jobs = options.jobs or { 'leo' },
        priority = options.priority or 2
    })
    return true
end
