--[[
    integrations/inventory/tgiann-inventory/client.lua
    Client-side item checks via tgiann-inventory's own exports — a
    convenience for UI gating only, NOT authoritative. See
    integrations/inventory/ox_inventory/client.lua for the full caveat.
    https://tgiann.gitbook.io/tgiann/scripts/tgiann-inventory/exports/client
]]

lib = lib or {}
lib.inventories = lib.inventories or {}
lib.inventories['tgiann-inventory'] = lib.inventories['tgiann-inventory'] or {}

local impl = lib.inventories['tgiann-inventory']

function impl.GetItemCount(item)
    return exports['tgiann-inventory']:GetItemCount(item) or 0
end

function impl.HasItem(item, count)
    return exports['tgiann-inventory']:HasItem(item, count or 1) and true or false
end

--- Opens a stash previously registered server-side. maxWeight is in grams.
function impl.OpenStash(id, slots, maxWeight)
    exports['tgiann-inventory']:OpenInventory('stash', id, { maxweight = maxWeight, slots = slots })
    return true
end

--- Shows item metadata values in that item's tooltip: fields = { metadataKey = "Label" }.
--- tgiann's documented client export DisplayItemMetadata(itemName, table<key, label>), which
--- waits for its UI itself (same as /invadmin > Item info, without editing data/metadata.json).
function impl.DisplayItemMetadata(item, fields)
    local ok, err = pcall(function() exports['tgiann-inventory']:DisplayItemMetadata(item, fields) end)
    if not ok then lib.print(('tgiann-inventory DisplayItemMetadata("%s") errored: %s'):format(item, tostring(err))) end
    return ok
end
