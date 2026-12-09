--[[
    integrations/inventory/tgiann-inventory/server.lua
    Uses tgiann-inventory's own server exports directly — it's
    framework-agnostic (works on ESX/QB/Qbox) and, unlike the QBCore-family
    integrations here, has real exports for everything this module needs,
    including an actual CanCarryItem weight/slot check and a ClearInventory
    with the same (source, keep) shape this module already uses.
    https://tgiann.gitbook.io/tgiann/scripts/tgiann-inventory/exports/server
]]

lib = lib or {}
lib.inventories = lib.inventories or {}
lib.inventories['tgiann-inventory'] = lib.inventories['tgiann-inventory'] or {}

local impl = lib.inventories['tgiann-inventory']

--- tgiann-inventory's own item-name-taking exports throw (not return false)
--- when given an item that isn't registered in its own items.lua catalog —
--- a real, hit-in-production failure mode (a consumer resource referencing
--- an item name it forgot to add there), not a hypothetical one. Every call
--- below that takes an item name is routed through this so a bad/unregistered
--- name fails safe instead of erroring back through rps_lib into whichever
--- resource called it.
local function safeCall(label, fn)
    local ok, result = pcall(fn)
    if not ok then
        lib.print(('tgiann-inventory export "%s" errored (likely an item missing from /invadmin > Items or items.lua): %s'):format(label, tostring(result)))
        return nil
    end
    return result
end

function impl.GetItemCount(source, item)
    return safeCall('GetItemCount', function() return exports['tgiann-inventory']:GetItemCount(source, item) end) or 0
end

function impl.HasItem(source, item, count)
    return safeCall('HasItem', function() return exports['tgiann-inventory']:HasItem(source, item, count or 1) end) and true or false
end

--- metadata is optional and passed straight through as tgiann-inventory's
--- "info" table (slot is left nil / auto-assigned).
function impl.AddItem(source, item, count, metadata)
    return safeCall('AddItem', function() return exports['tgiann-inventory']:AddItem(source, item, count or 1, nil, metadata) end) and true or false
end

function impl.RemoveItem(source, item, count, metadata)
    return safeCall('RemoveItem', function() return exports['tgiann-inventory']:RemoveItem(source, item, count or 1, nil, metadata) end) and true or false
end

--- tgiann stores item data as `info` (QB style) and returns a `metadata` copy for
--- ox compatibility; GetPlayerItems is slot-indexed, so the key is the slot.
local function normalize(key, it)
    return {
        slot = tonumber(it.slot) or tonumber(key),
        name = it.name,
        count = it.amount or it.count or 0,
        metadata = it.info or it.metadata or {},
    }
end

--- Returns a normalized list of every item the player is carrying:
--- { { slot, name, count, metadata }, ... }
function impl.GetInventory(source)
    local items = exports['tgiann-inventory']:GetPlayerItems(source) or {}
    local result = {}
    for key, item in pairs(items) do
        if type(item) == 'table' and item.name then
            result[#result + 1] = normalize(key, item)
        end
    end
    return result
end

--- Slot-level access via the documented GetItemBySlot(src, slot), which
--- returns { amount = 0 } for an empty slot.
function impl.GetSlot(source, slot)
    local it = safeCall('GetItemBySlot', function() return exports['tgiann-inventory']:GetItemBySlot(source, slot) end)
    if type(it) ~= 'table' or not it.name or (it.amount or it.count or 0) <= 0 then return nil end
    return normalize(slot, it)
end

local warnedNoMetadata = {}

--- Documented UpdateItemMetadata(src, item, slot, info): replaces the info of
--- the item in that slot (only if the name matches). Re-reads afterwards and
--- reports loudly if the data didn't stick: on older tgiann versions
--- (items/items.lua) config.checkItemHasMetadata drops data on items without
--- `hasMetadata = true`; current versions (/invadmin, data/items.json) keep it on
--- every item, so a failure there means the item name doesn't match.
function impl.SetItemMetadata(source, slot, metadata)
    local s = impl.GetSlot(source, slot)
    if not s then return false end
    local ok = safeCall('UpdateItemMetadata', function()
        exports['tgiann-inventory']:UpdateItemMetadata(source, s.name, slot, metadata)
        return true
    end)
    if not ok then return false end

    local after = impl.GetSlot(source, slot)
    for k, v in pairs(metadata) do
        if type(v) ~= 'table' and (not after or after.metadata[k] ~= v) then
            if not warnedNoMetadata[s.name] then
                warnedNoMetadata[s.name] = true
                print(('^3[rps_lib] tgiann-inventory did not save metadata on "%s" - check the item exists in /invadmin > Items '
                    .. '(older versions with items/items.lua: set hasMetadata = true on it)^7'):format(s.name))
            end
            return false
        end
    end
    return true
end

function impl.RemoveItemFromSlot(source, item, count, slot)
    return safeCall('RemoveItem', function() return exports['tgiann-inventory']:RemoveItem(source, item, count or 1, slot) end) and true or false
end

--- keep (optional): array of item names to leave untouched — tgiann-inventory's
--- own ClearInventory takes this exact (source, filterItems) shape natively.
function impl.ClearInventory(source, keep)
    exports['tgiann-inventory']:ClearInventory(source, keep)
    return true
end

--- Real weight/slot check via tgiann-inventory's own export (unlike the
--- QBCore-family integrations here, which have no such API and always
--- return true).
function impl.CanCarryItem(source, item, count)
    return safeCall('CanCarryItem', function() return exports['tgiann-inventory']:CanCarryItem(source, item, count or 1) end) and true or false
end

--- Returns the item catalog definition for one item name, or nil if unknown.
function impl.GetItemDefinition(item)
    return safeCall('Items', function() return exports['tgiann-inventory']:Items(item) end)
end

--- Returns the full item catalog (item name -> definition).
function impl.GetItemCatalog()
    return safeCall('Items', function() return exports['tgiann-inventory']:Items() end) or {}
end

--- Registers a shared stash. maxWeight is in grams. Positional form per
--- tgiann's docs: RegisterStash(name, label, slots, maxWeight).
function impl.RegisterStash(id, label, slots, maxWeight)
    return safeCall('RegisterStash', function()
        exports['tgiann-inventory']:RegisterStash(id, label, slots, maxWeight)
        return true
    end) and true or false
end

-- ─────────────────────────────────────────────
-- Stash contents — tgiann's documented secondary-inventory exports:
-- GetSecondaryInventoryItems(invType, id), Add/RemoveItemFromSecondInventory
-- (invType, id, item, amount, slot?, metadata?), GetSlot / SetMetadata(inv, slot, ...)
-- (inv = stash name), ForceOpenInventory(src, invType, invId, invData?),
-- RegisterHook('swapItems', cb, options). Confirmed against tgiann's real docs
-- (https://tgiann.gitbook.io/tgiann/scripts/tgiann-inventory/exports/server,
-- .../hooks) — every signature/shape here matches, including the swap hook's
-- payload: fromSlot is the full item-data table being moved (handled below),
-- toSlot is a plain number (the destination cell), not another item table.
-- ─────────────────────────────────────────────

impl.HasStashSupport = true

function impl.GetStashItems(id)
    local items = safeCall('GetSecondaryInventoryItems', function()
        return exports['tgiann-inventory']:GetSecondaryInventoryItems('stash', id)
    end)
    local result = {}
    for key, it in pairs(type(items) == 'table' and items or {}) do
        if type(it) == 'table' and it.name then result[#result + 1] = normalize(key, it) end
    end
    return result
end

function impl.GetStashSlot(id, slot)
    local it = safeCall('GetSlot', function() return exports['tgiann-inventory']:GetSlot(id, slot) end)
    if type(it) ~= 'table' or not it.name then return nil end
    return normalize(slot, it)
end

function impl.AddStashItem(id, item, count, metadata, slot)
    return safeCall('AddItemFromSecondInventory', function()
        return exports['tgiann-inventory']:AddItemFromSecondInventory('stash', id, item, count or 1, slot, metadata)
    end) and true or false
end

function impl.RemoveStashItem(id, item, count, slot)
    return safeCall('RemoveItemFromSecondInventory', function()
        return exports['tgiann-inventory']:RemoveItemFromSecondInventory('stash', id, item, count or 1, slot)
    end) and true or false
end

function impl.SetStashItemMetadata(id, slot, metadata)
    if not impl.GetStashSlot(id, slot) then return false end
    return safeCall('SetMetadata', function()
        exports['tgiann-inventory']:SetMetadata(id, slot, metadata)
        return true
    end) and true or false
end

function impl.ForceOpenStash(source, id, label, slots, maxWeight)
    return safeCall('ForceOpenInventory', function()
        exports['tgiann-inventory']:ForceOpenInventory(source, 'stash', id, { label = label, slots = slots, maxWeight = maxWeight })
        return true
    end) and true or false
end

local function normSlot(s)
    if type(s) ~= 'table' then return s end
    return { slot = s.slot, name = s.name, count = s.amount or s.count, metadata = s.info or s.metadata or {} }
end

--- handler(payload) runs before every item move; return false to cancel it.
function impl.RegisterSwapHook(handler)
    return safeCall('RegisterHook', function()
        return exports['tgiann-inventory']:RegisterHook('swapItems', function(p)
            return handler({
                source = p.source, action = p.action, count = p.count,
                fromInventory = tostring(p.fromInventory), toInventory = tostring(p.toInventory),
                fromType = p.fromType, toType = p.toType,
                fromSlot = normSlot(p.fromSlot), toSlot = normSlot(p.toSlot),
            })
        end)
    end)
end

function impl.RemoveHook(hookId)
    safeCall('RemoveHooks', function() exports['tgiann-inventory']:RemoveHooks(hookId) end)
end
