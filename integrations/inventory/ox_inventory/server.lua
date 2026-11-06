--[[
    integrations/inventory/ox_inventory/server.lua
    Uses ox_inventory's own server exports directly against the player's
    source id (ox_inventory accepts a player source as the inventory
    identifier for player inventories).
]]

lib = lib or {}
lib.inventories = lib.inventories or {}
lib.inventories.ox_inventory = lib.inventories.ox_inventory or {}

local impl = lib.inventories.ox_inventory

--- Returns 0 rather than erroring if the item name is unknown or the player
--- has none.
function impl.GetItemCount(source, item)
    return exports.ox_inventory:GetItemCount(source, item) or 0
end

function impl.HasItem(source, item, count)
    return impl.GetItemCount(source, item) >= (count or 1)
end

--- metadata is optional and passed straight through to ox_inventory.
function impl.AddItem(source, item, count, metadata)
    return exports.ox_inventory:AddItem(source, item, count or 1, metadata) and true or false
end

function impl.RemoveItem(source, item, count, metadata)
    return exports.ox_inventory:RemoveItem(source, item, count or 1, metadata) and true or false
end

--- Returns a normalized list of every item the player is carrying:
--- { { name, count, metadata }, ... }
function impl.GetInventory(source)
    local items = exports.ox_inventory:GetInventoryItems(source) or {}
    local result = {}
    for _, item in pairs(items) do
        result[#result + 1] = { slot = item.slot, name = item.name, count = item.count, metadata = item.metadata }
    end
    return result
end

--- Slot-level access to the player's own inventory.
function impl.GetSlot(source, slot)
    local s = exports.ox_inventory:GetSlot(source, slot)
    if not s then return nil end
    return { slot = s.slot, name = s.name, count = s.count, metadata = s.metadata or {} }
end

--- Replaces the whole metadata table of the item in that slot.
function impl.SetItemMetadata(source, slot, metadata)
    if not exports.ox_inventory:GetSlot(source, slot) then return false end
    exports.ox_inventory:SetMetadata(source, slot, metadata)
    return true
end

function impl.RemoveItemFromSlot(source, item, count, slot)
    return exports.ox_inventory:RemoveItem(source, item, count or 1, nil, slot) and true or false
end

--- keep (optional): array of item names to leave untouched.
function impl.ClearInventory(source, keep)
    exports.ox_inventory:ClearInventory(source, keep)
    return true
end

--- Real weight/slot check via ox_inventory's own export.
function impl.CanCarryItem(source, item, count)
    return exports.ox_inventory:CanCarryItem(source, item, count or 1) and true or false
end

function impl.GetItemDefinition(item)
    local ok, items = pcall(function() return exports.ox_inventory:Items() end)
    return (ok and items and items[item]) or nil
end

function impl.GetItemCatalog()
    local ok, items = pcall(function() return exports.ox_inventory:Items() end)
    return (ok and items) or {}
end

--- Registers a shared stash. maxWeight is in grams (ox_inventory's unit).
function impl.RegisterStash(id, label, slots, maxWeight)
    exports.ox_inventory:RegisterStash(id, label, slots, maxWeight)
    return true
end

-- ─────────────────────────────────────────────
-- Stash contents (server-side read/write of a registered stash)
-- ─────────────────────────────────────────────

impl.HasStashSupport = true

local function norm(key, it)
    return { slot = it.slot or tonumber(key), name = it.name, count = it.count, metadata = it.metadata or {} }
end

function impl.GetStashItems(id)
    local result = {}
    for key, it in pairs(exports.ox_inventory:GetInventoryItems(id) or {}) do
        if type(it) == 'table' and it.name then result[#result + 1] = norm(key, it) end
    end
    return result
end

function impl.GetStashSlot(id, slot)
    local it = exports.ox_inventory:GetSlot(id, slot)
    return it and norm(slot, it) or nil
end

function impl.AddStashItem(id, item, count, metadata, slot)
    return exports.ox_inventory:AddItem(id, item, count or 1, metadata, slot) and true or false
end

function impl.RemoveStashItem(id, item, count, slot)
    return exports.ox_inventory:RemoveItem(id, item, count or 1, nil, slot) and true or false
end

function impl.SetStashItemMetadata(id, slot, metadata)
    if not exports.ox_inventory:GetSlot(id, slot) then return false end
    exports.ox_inventory:SetMetadata(id, slot, metadata)
    return true
end

function impl.ForceOpenStash(source, id)
    return exports.ox_inventory:forceOpenInventory(source, 'stash', id) ~= nil
end

local function normSlot(s)
    if type(s) ~= 'table' then return s end
    return { slot = s.slot, name = s.name, count = s.count, metadata = s.metadata or {} }
end

--- handler(payload) runs before every item move; return false to cancel it.
function impl.RegisterSwapHook(handler)
    return exports.ox_inventory:registerHook('swapItems', function(p)
        return handler({
            source = p.source, action = p.action, count = p.count,
            fromInventory = tostring(p.fromInventory), toInventory = tostring(p.toInventory),
            fromType = p.fromType, toType = p.toType,
            fromSlot = normSlot(p.fromSlot), toSlot = normSlot(p.toSlot),
        })
    end)
end

function impl.RemoveHook(hookId)
    exports.ox_inventory:removeHooks(hookId)
end
