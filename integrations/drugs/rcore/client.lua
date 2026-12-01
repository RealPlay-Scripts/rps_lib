--[[
    integrations/drugs/rcore/client.lua
    Targets rcore_drugs (resource name 'rcore_drugs'). Its client API is a
    generic minigame runner used by its own drug-processing minigames (e.g.
    'meth_reaction_tank', 'weed_packaging') — confirmed against its real
    documented API: https://documentation.rcore.cz/paid-resources/rcore_drugs/api/client

    rcore_drugs also fires a net event
    'rcore_drugs:api:client:onDealSuccess'(selectedDrugs, totalPrice) when a
    deal completes. That's a plain FiveM event, not an export, so there's
    nothing to wrap here — RegisterNetEvent it directly if you need it.
]]

lib = lib or {}
lib.drugs = lib.drugs or {}
lib.drugs.rcore = lib.drugs.rcore or {}

local impl = lib.drugs.rcore

--- Starts a minigame by name and blocks until it resolves. Returns true if
--- the minigame was completed successfully.
function impl.StartMinigame(name)
    return exports.rcore_drugs:StartMinigame(name) == true
end

--- Starts a minigame by name and delivers the result to `callback(success)`
--- instead of blocking.
function impl.StartMinigameAsync(name, callback)
    exports.rcore_drugs:StartMinigameAsync(name, callback)
end

function impl.IsMinigameActive(name)
    return exports.rcore_drugs:IsMinigameActive(name) == true
end

--- No return value documented — fire-and-forget.
function impl.CancelMinigame(name)
    exports.rcore_drugs:CancelMinigame(name)
    return true
end
