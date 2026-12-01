--[[
    integrations/drugs/rcore/server.lua
    Targets rcore_drugs (resource name 'rcore_drugs'). Its server API is a
    lab-upgrade/bonus query system, keyed by labId — confirmed against its
    real documented API:
    https://documentation.rcore.cz/paid-resources/rcore_drugs/api/server

    rcore_drugs also fires a net event
    'rcore_drugs:api:server:onDealSuccess'(playerId, selectedDrugs,
    totalPrice) when a deal completes. That's a plain FiveM event, not an
    export, so there's nothing to wrap here — AddEventHandler it directly
    if you need it.
]]

lib = lib or {}
lib.drugs = lib.drugs or {}
lib.drugs.rcore = lib.drugs.rcore or {}

local impl = lib.drugs.rcore

function impl.HasUpgrade(labId, upgradeKey)
    return exports.rcore_drugs:HasUpgrade(labId, upgradeKey) == true
end

--- Contents of the returned table aren't documented by rcore_drugs itself —
--- passed through as-is.
function impl.GetPurchasedUpgrades(labId)
    return exports.rcore_drugs:GetPurchasedUpgrades(labId) or {}
end

--- Returns TWO values: config (table|nil) and categoryKey (string|nil) —
--- rcore_drugs' own export returns both, confirmed via its own two-variable
--- usage example. Neither the config table's fields nor categoryKey's
--- possible values are documented beyond that.
function impl.GetUpgradeConfig(upgradeKey)
    local config, categoryKey = exports.rcore_drugs:GetUpgradeConfig(upgradeKey)
    return config, categoryKey
end

--- Contents of the returned table aren't documented by rcore_drugs itself —
--- passed through as-is.
function impl.GetCategoryUpgrades(categoryKey)
    return exports.rcore_drugs:GetCategoryUpgrades(categoryKey) or {}
end

function impl.IsUpgradeAvailable(labId, upgradeKey)
    return exports.rcore_drugs:IsUpgradeAvailable(labId, upgradeKey) == true
end

--- drugType is optional. Valid bonusType values aren't fully documented —
--- 'fasterTime' is the one example rcore_drugs' own docs give.
function impl.GetLabBonuses(labId, bonusType, drugType)
    return exports.rcore_drugs:GetLabBonuses(labId, bonusType, drugType) or 0
end

--- Default keys per rcore_drugs' own docs: fasterTime, moreItems,
--- fasterGrowth, lessPolice (all numbers, 0 if unset) — other keys may
--- exist and aren't documented either way.
function impl.GetAllLabBonuses(labId)
    return exports.rcore_drugs:GetAllLabBonuses(labId) or {}
end
