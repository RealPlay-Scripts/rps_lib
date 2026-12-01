--[[
    integrations/drugs/none/server.lua
    Fallback used when no drugs integration is detected/configured. All
    calls return empty/false rather than erroring.
]]

lib = lib or {}
lib.drugs = lib.drugs or {}
lib.drugs.none = lib.drugs.none or {}

local impl = lib.drugs.none

function impl.HasUpgrade(labId, upgradeKey) return false end
function impl.GetPurchasedUpgrades(labId) return {} end
function impl.GetUpgradeConfig(upgradeKey) return nil, nil end
function impl.GetCategoryUpgrades(categoryKey) return {} end
function impl.IsUpgradeAvailable(labId, upgradeKey) return false end
function impl.GetLabBonuses(labId, bonusType, drugType) return 0 end
function impl.GetAllLabBonuses(labId) return {} end
