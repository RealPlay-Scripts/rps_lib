--[[
    integrations/inventory/ak47_inventory/client.lua
    Client-side item checks via ak47_inventory's own GetAmount export —
    operates on the local player, no identifier needed. Convenience for UI
    gating only — NOT authoritative; re-verify with the server-side
    HasItem/GetItemCount before actually giving anything.
    https://docs.menanak47.com/multi-framework/ak47_inventory/exports/client
]]

lib = lib or {}
lib.inventories = lib.inventories or {}
lib.inventories.ak47_inventory = lib.inventories.ak47_inventory or {}

local impl = lib.inventories.ak47_inventory

function impl.GetItemCount(item)
    return exports.ak47_inventory:GetAmount(item) or 0
end

function impl.HasItem(item, count)
    return impl.GetItemCount(item) >= (count or 1)
end

--- Opens a stash previously registered server-side. ak47_inventory's own
--- client OpenInventory accepts the identifier string directly (confirmed
--- via its own usage example); slots/maxWeight are fixed at registration,
--- so they're unused here, same as the ox_inventory integration.
function impl.OpenStash(id, slots, maxWeight)
    exports.ak47_inventory:OpenInventory(id)
    return true
end
