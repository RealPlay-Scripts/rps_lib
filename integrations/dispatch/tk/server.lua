--[[
    integrations/dispatch/tk/server.lua
    Targets tk_dispatch (resource name 'tk_dispatch'). Field names/types follow
    the official server export docs:
    https://tk-scripts.gitbook.io/docs/tk_dispatch/exports/server
    and match tk_dispatch's own built-in alerts (client/main_editable.lua).

    Notable shape details (getting these wrong hides the sprite blip while the
    radius circle still draws):
      - blip.sprite / blip.scale / blip.color are REQUIRED; it's `color`, not `colour`
      - blip.display is a number (blip display id), not a boolean — left out here
      - blip.radius is NOT passed: with a radius set, tk_dispatch draws only a
        (white) circle and no sprite. rps_lib draws the circle itself instead
        (see dispatch/init.lua — tk is not in NATIVE_RADIUS), so tk always
        shows its sprite and the circle sits over it, translucent
      - priority is a string ('Priority 1'...), removeTime is in ms
      - coordsOffset only exists on the client export, so any offset is
        applied by the caller before this (e.g. rps_oxyruns' randomOffset)
]]

lib = lib or {}
lib.dispatches = lib.dispatches or {}
lib.dispatches.tk = lib.dispatches.tk or {}

local impl = lib.dispatches.tk

--- Accepts this library's numeric priority (1 = highest) or a ready-made string.
local function toPriority(priority)
    if type(priority) == 'string' then return priority end
    return ('Priority %d'):format(tonumber(priority) or 2)
end

--- options: { title?, message?, code?, coords?, jobs?, priority?, blip? }
--- blip: { sprite?, color?, scale?, duration? (seconds), radius? (metres), flash? }
function impl.Alert(options)
    options = options or {}
    local coords = options.coords or vector3(0.0, 0.0, 0.0)
    local blipCfg = options.blip or {}

    exports.tk_dispatch:addCall({
        title = options.title or options.message or 'Dispatch',
        code = options.code or '10-90',
        priority = toPriority(options.priority),
        message = options.message,
        coords = vector3(coords.x, coords.y, coords.z),
        jobs = options.jobs or { 'police' },
        flash = true,
        playSound = true,
        removeTime = blipCfg.duration and (blipCfg.duration * 1000) or nil,
        blip = {
            sprite = blipCfg.sprite or 161,
            color = blipCfg.color or 1,
            scale = (blipCfg.scale or 1.0) + 0.0,
            flash = blipCfg.flash ~= false,
            shortRange = false
        }
    })
    return true
end
