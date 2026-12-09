--[[
    integrations/inventory/ak47_inventory/server.lua
    Targets ak47_inventory (resource name 'ak47_inventory', multi-framework).
    Signatures confirmed against its real documented server API:
    https://docs.menanak47.com/multi-framework/ak47_inventory/exports/server

    Addressed the same way ox_inventory is: a player source (number) works
    directly as the `inv`/`identifier` argument for player inventories; a
    string identifier addresses a stash/container.

    No pre-move/swap hook is documented anywhere on the exports pages (its
    separate "event-handlers" page wasn't read for this integration) — so
    RegisterSwapHook/RemoveHook are deliberately NOT defined here. The
    shared stashCall() helper in server/server.lua already treats a missing
    function as "unsupported" and returns a safe fallback, so leaving them
    undefined is the correct way to say "not available" rather than faking
    a hook that doesn't exist.
]]

lib = lib or {}
lib.inventories = lib.inventories or {}
lib.inventories.ak47_inventory = lib.inventories.ak47_inventory or {}

local impl = lib.inventories.ak47_inventory

--- Neither GetInventoryItems nor GetSlot document their item table's field
--- names anywhere on the page (only "item data table", recurring but never
--- defined) — this falls back across the field names every other
--- multi-framework inventory in this library already uses, rather than
--- assuming one specific shape that was never actually confirmed.
local function normItem(it)
    if type(it) ~= 'table' then return nil end
    return {
        slot = it.slot,
        name = it.name,
        count = it.count or it.amount,
        metadata = it.metadata or it.info or {}
    }
end

function impl.GetItemCount(source, item)
    return exports.ak47_inventory:GetAmount(source, item) or 0
end

function impl.HasItem(source, item, count)
    return impl.GetItemCount(source, item) >= (count or 1)
end

--- metadata maps to ak47_inventory's own `info` parameter. AddItem's real
--- return is (success, reason) — only `success` is read here.
function impl.AddItem(source, item, count, metadata)
    local success = exports.ak47_inventory:AddItem(source, item, count or 1, nil, metadata)
    return success == true
end

--- ak47_inventory's RemoveItem has no metadata-filter parameter (only an
--- optional slot) — metadata is accepted here for interface parity with
--- the other integrations but has no effect on ak47_inventory.
function impl.RemoveItem(source, item, count, metadata)
    local success = exports.ak47_inventory:RemoveItem(source, item, count or 1)
    return success == true
end

--- Returns a normalized list of every item the player is carrying:
--- { { slot, name, count, metadata }, ... } — see normItem's caveat above.
function impl.GetInventory(source)
    local result = {}
    for _, it in pairs(exports.ak47_inventory:GetInventoryItems(source) or {}) do
        local normalized = normItem(it)
        if normalized then result[#result + 1] = normalized end
    end
    return result
end

function impl.GetSlot(source, slot)
    return normItem(exports.ak47_inventory:GetSlot(source, slot))
end

--- SetItemInfo's real return is a single boolean ("true if updated successfully").
function impl.SetItemMetadata(source, slot, metadata)
    return exports.ak47_inventory:SetItemInfo(source, slot, metadata) == true
end

--- ak47_inventory's RemoveItem takes a slot directly (no metadata filter) —
--- this is the one RemoveItem variant that actually matches its real shape.
function impl.RemoveItemFromSlot(source, item, count, slot)
    local success = exports.ak47_inventory:RemoveItem(source, item, count or 1, slot)
    return success == true
end

--- keep is NOT supported — ak47_inventory's ClearInventory takes only the
--- identifier and always wipes everything (no selective-keep documented).
function impl.ClearInventory(source, keep)
    exports.ak47_inventory:ClearInventory(source)
    return true
end

--- Real weight/slot check via ak47_inventory's own export.
function impl.CanCarryItem(source, item, count)
    return exports.ak47_inventory:CanAddItem(source, item, count or 1) == true
end

function impl.GetItemDefinition(item)
    return exports.ak47_inventory:Items(item)
end

function impl.GetItemCatalog()
    return exports.ak47_inventory:Items() or {}
end

--- No dedicated stash-register export exists — CreateInventory(identifier,
--- data) is the closest documented match. `type = 'stash'` is confirmed
--- from ak47_inventory's own client OpenInventory usage example (a table
--- with `type = 'stash'`), not guessed. No return value is documented, so
--- this is fire-and-forget.
function impl.RegisterStash(id, label, slots, maxWeight)
    exports.ak47_inventory:CreateInventory(id, {
        label = label,
        maxWeight = maxWeight,
        slots = slots,
        type = 'stash'
    })
    return true
end

-- ─────────────────────────────────────────────
-- Stash contents — ak47_inventory addresses any identifier string the same
-- way as a player source, so these reuse the exact same exports.
-- ─────────────────────────────────────────────

impl.HasStashSupport = true

function impl.GetStashItems(id)
    return impl.GetInventory(id)
end

function impl.GetStashSlot(id, slot)
    return impl.GetSlot(id, slot)
end

--- AddItem's parameter order is (inv, item, amount, slot, info, ...) — slot
--- comes before info, unlike this library's own (..., metadata, slot) order.
function impl.AddStashItem(id, item, count, metadata, slot)
    local success = exports.ak47_inventory:AddItem(id, item, count or 1, slot, metadata)
    return success == true
end

function impl.RemoveStashItem(id, item, count, slot)
    local success = exports.ak47_inventory:RemoveItem(id, item, count or 1, slot)
    return success == true
end

function impl.SetStashItemMetadata(id, slot, metadata)
    return exports.ak47_inventory:SetItemInfo(id, slot, metadata) == true
end

--- OpenInventory(source, identifier) opens that inventory on a specific
--- player's client — no return documented, fire-and-forget.
function impl.ForceOpenStash(source, id)
    exports.ak47_inventory:OpenInventory(source, id)
    return true
end
