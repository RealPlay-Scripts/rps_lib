--[[
    lib (server)
    Unified server-side API that works the same regardless of framework.
    All framework-specific behavior lives in framework/*.lua — this file
    just delegates to lib.framework.impl.
]]

lib = lib or {}

-- ─────────────────────────────────────────────
-- Player data
-- ─────────────────────────────────────────────

--- Returns a normalized player data table for a given server id, or nil
--- if the player/framework object can't be resolved.
function GetPlayerData(source)
    return lib.framework.impl.GetPlayerData(source)
end

--- Returns just the primary identifier (license/citizenid) for a player.
function GetIdentifier(source)
    return lib.framework.impl.GetIdentifier(source)
end

-- ─────────────────────────────────────────────
-- Notifications
-- ─────────────────────────────────────────────

function Notify(source, message, notifyType)
    lib.framework.impl.Notify(source, message, notifyType or 'info')
end

-- ─────────────────────────────────────────────
-- Money helpers (bank account by default; pass 'cash' for cash)
-- ─────────────────────────────────────────────

function AddMoney(source, amount, account)
    return lib.framework.impl.AddMoney(source, amount, account or 'bank')
end

function RemoveMoney(source, amount, account)
    return lib.framework.impl.RemoveMoney(source, amount, account or 'bank')
end

function GetMoney(source, account)
    return lib.framework.impl.GetMoney(source, account or 'bank')
end

-- ─────────────────────────────────────────────
-- Jobs
-- ─────────────────────────────────────────────

--- Returns the framework's shared job table (name -> job definition). Shape
--- varies by framework (matches QBCore.Shared.Jobs / ESX.GetJobs() / Qbox's
--- own GetJobs() export as-is) — this is a passthrough, not normalized.
function GetJobs()
    return lib.framework.impl.GetJobs()
end

--- Writes a full job assignment to a player. jobData: { name, label, payment,
--- type, isboss, grade = { name, level } }. Applies the real job/grade via the
--- framework's own job-assignment call, then (QBCore/Qbox only) overlays the
--- full jobData table so custom fields like payment/isboss ride along the same
--- way those frameworks' own job objects already support — see the caveat in
--- framework/esx/server.lua: ESX has no per-player job-metadata override, so
--- only jobData.name/grade.level actually take effect there.
function SetPlayerJob(source, jobData)
    return lib.framework.impl.SetPlayerJob(source, jobData)
end

--- Plain job/grade assignment (name + grade level only) — no custom-field
--- overlay, unlike SetPlayerJob above. Leaves label/isboss/grade.name exactly
--- as the framework's own job-assignment call derives them from its shared
--- job table.
function SetJob(source, jobName, grade)
    return lib.framework.impl.SetJob(source, jobName, grade)
end

--- Permission/ACE check — semantics vary by framework: QBCore/Qbox check
--- `permission` as an ACE string via their own HasPermission; ESX ignores it
--- and just checks admin/superadmin group membership; standalone falls back
--- to a native IsPlayerAceAllowed check.
function HasPermission(source, permission)
    return lib.framework.impl.HasPermission(source, permission) == true
end

--- Player metadata saved with the character: ESX xPlayer meta, QBCore/Qbox
--- PlayerData.metadata, standalone = in memory for the session only.
--- key = nil returns the whole metadata table.
function GetPlayerMetadata(source, key)
    if not lib.framework.ready or not lib.framework.impl.GetMetadata then return nil end
    return lib.framework.impl.GetMetadata(source, key)
end

--- Writes one metadata key (value must not be nil). Returns bool.
function SetPlayerMetadata(source, key, value)
    if not lib.framework.ready or not lib.framework.impl.SetMetadata then return false end
    return lib.framework.impl.SetMetadata(source, key, value) == true
end

--- Registers a server-side "use item" handler: handler(source, itemName).
--- Framework detection finishes asynchronously (see framework/init.lua), but
--- registering a useable item is conventionally done at the very top level
--- of a resource's server script — i.e. potentially before that finishes —
--- so a call that arrives too early is queued and flushed automatically
--- once lib.framework.impl becomes available, rather than erroring or
--- silently dropping the registration.
local pendingUseableItems = {}

function CreateUseableItem(item, handler)
    if lib.framework.ready then
        lib.framework.impl.CreateUseableItem(item, handler)
    else
        pendingUseableItems[#pendingUseableItems + 1] = { item, handler }
    end
end

CreateThread(function()
    while not lib.framework.ready do
        Wait(0)
    end
    for _, entry in ipairs(pendingUseableItems) do
        lib.framework.impl.CreateUseableItem(entry[1], entry[2])
    end
    pendingUseableItems = {}
end)

-- ─────────────────────────────────────────────
-- Offline / bulk player queries (delegates to lib.framework.impl). Unlike
-- GetPlayerData, these query the database directly and work for offline
-- players too — requires oxmysql. Character shape:
-- { identifier, name, firstname, lastname, job? }
-- ─────────────────────────────────────────────

--- cb(character | nil)
function GetOfflinePlayer(identifier, cb)
    lib.framework.impl.GetOfflinePlayer(identifier, cb)
end

--- cb(characters) — every player (online or offline) currently in jobName.
function GetEmployeesByJob(jobName, cb)
    lib.framework.impl.GetEmployeesByJob(jobName, cb)
end

--- cb(characters) — the full character roster.
function GetAllCharacters(cb)
    lib.framework.impl.GetAllCharacters(cb)
end

--- Writes a job assignment to an offline player — same per-framework
--- caveats as SetPlayerJob (see above) apply here too. cb(success) is optional.
function SetOfflinePlayerJob(identifier, jobData, cb)
    lib.framework.impl.SetOfflinePlayerJob(identifier, jobData, cb)
end

--- Adds money to an offline player's account (account: 'bank' | 'cash',
--- default 'bank'; ESX has no offline 'cash' representation — see the
--- caveat in framework/esx/server.lua). cb(success) is optional.
function AddOfflinePlayerMoney(identifier, amount, account, cb)
    lib.framework.impl.AddOfflinePlayerMoney(identifier, amount, account or 'bank', cb)
end

-- ─────────────────────────────────────────────
-- Garage (delegates to lib.garage.impl — see integrations/garages/)
-- ─────────────────────────────────────────────

--- cb(vehicles) — vehicles = { { plate, vehicle = <decoded props or nil>, stored (bool), garage? } }
--- Returns an empty list if no garage integration is active.
function GetPlayerVehicles(identifier, cb)
    lib.garage.impl.GetPlayerVehicles(identifier, cb)
end

--- cb(bool)
function IsVehicleStored(plate, cb)
    lib.garage.impl.IsVehicleStored(plate, cb)
end

--- stored: true = mark stored/garaged, false = mark out. cb(success) is optional.
function SetVehicleStored(plate, stored, cb)
    lib.garage.impl.SetVehicleStored(plate, stored, cb)
end

-- ─────────────────────────────────────────────
-- Progress bar (delegates to lib.progressbar.impl — see integrations/progressbar/)
-- ─────────────────────────────────────────────

--- Asks `source`'s client to run a progress bar. cb(completed) is optional —
--- completed is true if the bar finished, false if cancelled.
function ServerProgressBar(source, options, cb)
    lib.progressbar.impl.ProgressBar(source, options, cb)
end

-- ─────────────────────────────────────────────
-- Ambulance job (delegates to lib.ambulance.impl — see integrations/ambulancejob/)
-- ─────────────────────────────────────────────

--- True if that player is dead or downed, per the detected ambulance job
--- integration. Returns false if the player/framework object can't be resolved.
function IsPlayerDead(source)
    return lib.ambulance.impl.IsPlayerDead(source)
end

--- Asks that client to revive itself via the detected ambulance job integration.
function RevivePlayer(source)
    lib.ambulance.impl.RevivePlayer(source)
end

-- ─────────────────────────────────────────────
-- Rich notifications (delegates to lib.notification.impl — see integrations/notifications/)
-- ─────────────────────────────────────────────

--- Shows `source` a rich notification via the detected notification module.
function ShowNotification(source, options)
    lib.notification.impl.Notify(source, options)
end

-- ─────────────────────────────────────────────
-- Inventory (delegates to lib.inventory.impl — see integrations/inventory/)
-- ─────────────────────────────────────────────

function HasItem(source, item, count)
    return lib.inventory.impl.HasItem(source, item, count)
end

function GetItemCount(source, item)
    return lib.inventory.impl.GetItemCount(source, item)
end

--- metadata is optional and passed through to the underlying inventory.
function AddItem(source, item, count, metadata)
    return lib.inventory.impl.AddItem(source, item, count, metadata)
end

function RemoveItem(source, item, count, metadata)
    return lib.inventory.impl.RemoveItem(source, item, count, metadata)
end

--- Returns a normalized list of every item that player is carrying:
--- { { slot, name, count, metadata }, ... }
function GetInventory(source)
    return lib.inventory.impl.GetInventory(source)
end

--- One slot of the player's own inventory: { slot, name, count, metadata } or nil.
function GetSlot(source, slot)
    return lib.inventory.impl.GetSlot(source, slot)
end

--- Replaces the whole metadata table of the item in that slot of the player's
--- inventory (ox metadata / tgiann metadata / QBCore item info). Returns bool.
function SetItemMetadata(source, slot, metadata)
    return lib.inventory.impl.SetItemMetadata(source, slot, metadata)
end

--- Removes from one specific slot (so the exact item instance is taken,
--- unlike RemoveItem, which takes whichever stack the inventory picks).
function RemoveItemFromSlot(source, item, count, slot)
    return lib.inventory.impl.RemoveItemFromSlot(source, item, count, slot)
end

--- keep (optional): array of item names to leave untouched — only
--- meaningfully honored by ox_inventory, see the caveat in
--- integrations/inventory/qb-inventory/server.lua for the others.
function ClearInventory(source, keep)
    return lib.inventory.impl.ClearInventory(source, keep)
end

--- Only actually validates capacity on ox_inventory — always true on the
--- QBCore-family integrations, see the caveat in
--- integrations/inventory/qb-inventory/server.lua.
function CanCarryItem(source, item, count)
    return lib.inventory.impl.CanCarryItem(source, item, count)
end

--- Returns the item catalog definition for one item name, or nil if unknown /
--- no catalog is available for the active inventory (e.g. 'none', or a
--- framework with no item table at all). Shape varies by inventory — matches
--- ox_inventory's Items() entry or QBCore.Shared.Items' entry as-is.
function GetItemDefinition(item)
    return lib.inventory.impl.GetItemDefinition(item)
end

--- Returns the full item catalog (item name -> definition), or an empty table
--- if none is available for the active inventory.
function GetItemCatalog()
    return lib.inventory.impl.GetItemCatalog()
end

--- Registers a shared (non-player) stash with the active inventory. Call this
--- from the server before anyone opens it with the client-side OpenStash.
--- maxWeight is in grams. Returns false if the active inventory doesn't
--- support stashes (e.g. 'none').
function RegisterStash(id, label, slots, maxWeight)
    return lib.inventory.impl.RegisterStash(id, label, slots, maxWeight)
end

-- ─────────────────────────────────────────────
-- Stash contents + move hooks. Only ox_inventory / tgiann-inventory can
-- read and edit a stash from a script (HasStashSupport() == true); on the
-- other inventories these are safe no-ops returning {} / nil / false.
-- ─────────────────────────────────────────────

--- true once the inventory integration has been detected.
function IsInventoryReady()
    return lib.inventory.ready == true
end

function HasStashSupport()
    return lib.inventory.impl ~= nil and lib.inventory.impl.HasStashSupport == true
end

local function stashCall(name, fallback, ...)
    local fn = lib.inventory.impl and lib.inventory.impl[name]
    if not fn then return fallback end
    return fn(...)
end

--- { { slot, name, count, metadata }, ... }
function GetStashItems(id) return stashCall('GetStashItems', {}, id) end
--- { slot, name, count, metadata } or nil
function GetStashSlot(id, slot) return stashCall('GetStashSlot', nil, id, slot) end
function AddStashItem(id, item, count, metadata, slot) return stashCall('AddStashItem', false, id, item, count, metadata, slot) end
function RemoveStashItem(id, item, count, slot) return stashCall('RemoveStashItem', false, id, item, count, slot) end
function SetStashItemMetadata(id, slot, metadata) return stashCall('SetStashItemMetadata', false, id, slot, metadata) end
--- Opens a registered stash for that player from the server.
function ForceOpenStash(source, id, label, slots, maxWeight) return stashCall('ForceOpenStash', false, source, id, label, slots, maxWeight) end

--- handler(payload) runs before every item move and can return false to cancel it.
--- payload = { source, action, count, fromInventory, toInventory, fromType, toType,
---             fromSlot = { slot, name, count, metadata }, toSlot = number | slot table }
--- Returns a hook id, or nil if the inventory has no hooks.
function RegisterSwapHook(handler) return stashCall('RegisterSwapHook', nil, handler) end
function RemoveHook(hookId) return stashCall('RemoveHook', nil, hookId) end

-- ─────────────────────────────────────────────
-- Phone (delegates to lib.phone.impl — see integrations/phone/). Addressed
-- by phone number / identifier rather than source, matching how the
-- underlying phone resources address these actions themselves.
-- ─────────────────────────────────────────────

--- Sends an SMS from senderNumber to receiverNumber.
function SendPhoneMessage(senderNumber, receiverNumber, message)
    lib.phone.impl.SendMessage(senderNumber, receiverNumber, message)
end

--- Starts a phone call from callerNumber to receiveeNumber.
function StartPhoneCall(callerNumber, receiveeNumber)
    lib.phone.impl.StartCall(callerNumber, receiveeNumber)
end

--- Posts a tweet as the given identifier (citizenid/license — same shape as
--- GetIdentifier(source)). image is an optional URL.
function AddPhoneTweet(identifier, message, image)
    lib.phone.impl.AddTweet(identifier, message, image)
end

--- Pushes a banking alert to that identifier's phone banking app.
function SendPhoneBankingNotification(identifier, title, message, amount)
    lib.phone.impl.SendBankingNotification(identifier, title, message, amount)
end

-- ─────────────────────────────────────────────
-- Bank (delegates to lib.bank.impl — see integrations/bank/). Accounts are
-- addressed by `accountName` (a citizenid, job/gang name, or whatever the
-- active integration itself uses to key an account), not `source` — see
-- the per-integration caveats in integrations/bank/qbox/server.lua.
-- ─────────────────────────────────────────────

function GetAccountBalance(accountName)
    return lib.bank.impl.GetAccountBalance(accountName)
end

function AddAccountMoney(accountName, amount, reason)
    return lib.bank.impl.AddAccountMoney(accountName, amount, reason)
end

function RemoveAccountMoney(accountName, amount, reason)
    return lib.bank.impl.RemoveAccountMoney(accountName, amount, reason)
end

function TransferAccountMoney(fromAccount, toAccount, amount, reason)
    return lib.bank.impl.TransferAccountMoney(fromAccount, toAccount, amount, reason)
end

-- ─────────────────────────────────────────────
-- Dispatch (delegates to lib.dispatch.impl — see integrations/dispatch/)
-- ─────────────────────────────────────────────

--- Sends the blip.radius search-area circle to every online player whose job
--- name (or job type, e.g. ps-dispatch's 'leo') is in jobs.
local function sendDispatchRadius(options)
    local jobs = options.jobs or (lib.dispatch.name == 'ps' and { 'leo' } or { 'police' })
    local jobSet = {}
    for _, j in ipairs(jobs) do jobSet[j] = true end

    local blipCfg = {
        radius = options.blip.radius,
        color = options.blip.color,
        radiusAlpha = options.blip.radiusAlpha,
        duration = options.blip.duration
    }
    for _, playerIdStr in ipairs(GetPlayers()) do
        local src = tonumber(playerIdStr)
        local pData = GetPlayerData(src)
        local job = pData and pData.job
        if job and (jobSet[job.name] or (job.type and jobSet[job.type])) then
            TriggerClientEvent('rps_lib:dispatch:radius', src, options.coords, blipCfg)
        end
    end
end

--- options: { title?, message?, code?, coords?, jobs?, priority?, blip? }
--- blip: { sprite?, color?, scale?, duration? (seconds), radius? (metres), radiusAlpha? }
--- jobs defaults to { 'police' } (or { 'leo' } on ps-dispatch, matching its
--- own convention). Returns false if no dispatch integration is active.
--- blip.radius works on every integration: drawn natively where the dispatch
--- supports it (see lib.dispatch.NATIVE_RADIUS), by rps_lib itself otherwise.
function DispatchAlert(options)
    local result = lib.dispatch.impl.Alert(options)
    local blip = options and options.blip
    if result ~= false and blip and blip.radius and blip.radius > 0 and options.coords
        and not lib.dispatch.NATIVE_RADIUS[lib.dispatch.name] then
        sendDispatchRadius(options)
    end
    return result
end

-- ─────────────────────────────────────────────
-- Vehicle keys (delegates to lib.key.impl — see integrations/key/)
-- ─────────────────────────────────────────────

--- model (optional): spawn name (string) or model hash (number).
function GiveKeys(source, plate, model)
    return lib.key.impl.GiveKeys(source, plate, model)
end

function RemoveKeys(source, plate, model)
    return lib.key.impl.RemoveKeys(source, plate, model)
end

--- plateOrNetId: a plate (string) or a vehicle's network id (number).
function HasKeys(source, plateOrNetId)
    return lib.key.impl.HasKeys(source, plateOrNetId)
end

--- Shape varies by integration — passthrough, not normalized.
function GetKeys(source)
    return lib.key.impl.GetKeys(source)
end

--- Server-side action — the player needs no key or proximity.
function UnlockVehicle(source, plate, model)
    return lib.key.impl.UnlockVehicle(source, plate, model)
end

--- vehicle is a server-side entity id (not a plate).
function SetVehicleLocked(vehicle, locked)
    return lib.key.impl.SetVehicleLocked(vehicle, locked)
end

-- ─────────────────────────────────────────────
-- Jail (delegates to lib.jail.impl — see integrations/jail/). Server-only.
-- ─────────────────────────────────────────────

--- minutes (optional): no value means no end. jailType: 'jail' | 'lockup'
--- (default 'jail'). cellIndex (lockup only): 1-based cell index.
function JailPlayer(targetId, minutes, jailType, cellIndex, teleport, notes)
    return lib.jail.impl.JailPlayer(targetId, minutes, jailType, cellIndex, teleport, notes)
end

function UnjailPlayer(targetId, teleport)
    return lib.jail.impl.UnjailPlayer(targetId, teleport)
end

--- Minutes left, or 0 if not jailed OR jailed with no end time — those two
--- can't be told apart this way; use IsJailed if you need to know which.
function GetJailTime(targetId)
    return lib.jail.impl.GetJailTime(targetId)
end

function IsJailed(targetId)
    return lib.jail.impl.IsJailed(targetId)
end

--- includeOffline (default false). Shape varies by integration, passthrough.
function GetJailedPlayers(includeOffline)
    return lib.jail.impl.GetJailedPlayers(includeOffline)
end

function SeizeItems(targetId)
    return lib.jail.impl.SeizeItems(targetId)
end

--- Shortens a timed sentence by `minutes`, releasing the player once it
--- reaches zero. A sentence with no end cannot be shortened.
function RemoveSentence(targetId, minutes)
    return lib.jail.impl.RemoveSentence(targetId, minutes)
end

-- ─────────────────────────────────────────────
-- Drugs (delegates to lib.drug.impl — see integrations/drugs/). Lab
-- functions are keyed by labId, not source.
-- ─────────────────────────────────────────────

function HasUpgrade(labId, upgradeKey)
    return lib.drug.impl.HasUpgrade(labId, upgradeKey)
end

--- Contents of the returned table vary by integration, passthrough.
function GetPurchasedUpgrades(labId)
    return lib.drug.impl.GetPurchasedUpgrades(labId)
end

--- Returns TWO values: config (table|nil), categoryKey (string|nil).
function GetUpgradeConfig(upgradeKey)
    return lib.drug.impl.GetUpgradeConfig(upgradeKey)
end

function GetCategoryUpgrades(categoryKey)
    return lib.drug.impl.GetCategoryUpgrades(categoryKey)
end

function IsUpgradeAvailable(labId, upgradeKey)
    return lib.drug.impl.IsUpgradeAvailable(labId, upgradeKey)
end

--- drugType is optional.
function GetLabBonuses(labId, bonusType, drugType)
    return lib.drug.impl.GetLabBonuses(labId, bonusType, drugType)
end

function GetAllLabBonuses(labId)
    return lib.drug.impl.GetAllLabBonuses(labId)
end

-- ─────────────────────────────────────────────
-- Gang (delegates to lib.gang.impl — see integrations/gang/). rcore_gangs is a
-- dynamic, player-created organization; qb/qbox are static gang-definition
-- tables assigned like a job — see INTEGRATION_GUIDE.md §6n.
-- ─────────────────────────────────────────────

function GetGangName()
    return lib.gang.name
end

--- Gang definitions ({} on rcore — see integrations/gang/rcore/server.lua)
function GetGangs()
    return lib.gang.impl.GetGangs()
end

--- Returns { name, label, grade = { level, name, isboss } } | nil for the given player.
function GetPlayerGang(source)
    return lib.gang.impl.GetPlayerGang(source)
end

--- Assigns/joins a gang. grade is optional.
function SetGang(source, gangName, grade)
    return lib.gang.impl.SetGang(source, gangName, grade)
end

--- Clears/leaves the player's current gang.
function RemovePlayerGang(source)
    return lib.gang.impl.RemovePlayerGang(source)
end

-- ─────────────────────────────────────────────
-- Server callback registry (paired with client TriggerServerCallback)
-- ─────────────────────────────────────────────

local registeredCallbacks = {}

--- Registers a named callback the client can invoke with TriggerServerCallback.
--- handler receives (source, ...args) and must return the result(s) to send back.
function RegisterServerCallback(name, handler)
    registeredCallbacks[name] = handler
end

RegisterNetEvent('rps_lib:triggerServerCallback', function(name, id, ...)
    local src = source
    local handler = registeredCallbacks[name]
    if not handler then
        lib.print(('no server callback registered for "%s"'):format(name))
        return
    end
    -- Isolate a misbehaving handler (e.g. a consumer resource bug) so it
    -- can't throw up through this shared event and break the callback
    -- system for every other resource using it.
    local args = { ... }
    local ok, results = pcall(function() return { handler(src, table.unpack(args)) } end)
    if not ok then
        -- Always printed (not gated on Config.Debug) — this is a genuine bug
        -- in whichever resource registered this callback, not routine debug noise.
        print(('^1[rps_lib] server callback "%s" errored: %s^7'):format(name, tostring(results)))
        return
    end
    TriggerClientEvent('rps_lib:serverCallbackResult', src, id, table.unpack(results))
end)

-- ─────────────────────────────────────────────
-- Client callbacks (server asks a specific client for data)
-- ─────────────────────────────────────────────

local pendingClientCallbacks = {}
local clientCallbackId = 0

function TriggerClientCallback(source, name, cb, ...)
    clientCallbackId = clientCallbackId + 1
    local id = clientCallbackId
    pendingClientCallbacks[id] = cb
    TriggerClientEvent('rps_lib:triggerClientCallback', source, name, id, ...)
end

RegisterNetEvent('rps_lib:clientCallbackResult', function(id, ...)
    local cb = pendingClientCallbacks[id]
    if cb then
        pendingClientCallbacks[id] = nil
        cb(...)
    end
end)

exports('GetPlayerData', GetPlayerData)
exports('GetIdentifier', GetIdentifier)
exports('Notify', Notify)
exports('AddMoney', AddMoney)
exports('RemoveMoney', RemoveMoney)
exports('GetMoney', GetMoney)
exports('RegisterServerCallback', RegisterServerCallback)
exports('TriggerClientCallback', TriggerClientCallback)
exports('GetPlayerVehicles', GetPlayerVehicles)
exports('IsVehicleStored', IsVehicleStored)
exports('SetVehicleStored', SetVehicleStored)
exports('ServerProgressBar', ServerProgressBar)
exports('IsPlayerDead', IsPlayerDead)
exports('RevivePlayer', RevivePlayer)
exports('ShowNotification', ShowNotification)
exports('GetInventoryName', GetInventoryName)
exports('HasItem', HasItem)
exports('GetItemCount', GetItemCount)
exports('AddItem', AddItem)
exports('RemoveItem', RemoveItem)
exports('GetInventory', GetInventory)
exports('GetSlot', GetSlot)
exports('IsInventoryReady', IsInventoryReady)
exports('HasStashSupport', HasStashSupport)
exports('GetStashItems', GetStashItems)
exports('GetStashSlot', GetStashSlot)
exports('AddStashItem', AddStashItem)
exports('RemoveStashItem', RemoveStashItem)
exports('SetStashItemMetadata', SetStashItemMetadata)
exports('ForceOpenStash', ForceOpenStash)
exports('RegisterSwapHook', RegisterSwapHook)
exports('RemoveHook', RemoveHook)
exports('SetItemMetadata', SetItemMetadata)
exports('RemoveItemFromSlot', RemoveItemFromSlot)
exports('ClearInventory', ClearInventory)
exports('CanCarryItem', CanCarryItem)
exports('GetItemDefinition', GetItemDefinition)
exports('GetItemCatalog', GetItemCatalog)
exports('RegisterStash', RegisterStash)
exports('GetJobs', GetJobs)
exports('SetPlayerJob', SetPlayerJob)
exports('SetJob', SetJob)
exports('HasPermission', HasPermission)
exports('GetPlayerMetadata', GetPlayerMetadata)
exports('SetPlayerMetadata', SetPlayerMetadata)
exports('CreateUseableItem', CreateUseableItem)
exports('GetOfflinePlayer', GetOfflinePlayer)
exports('GetEmployeesByJob', GetEmployeesByJob)
exports('GetAllCharacters', GetAllCharacters)
exports('SetOfflinePlayerJob', SetOfflinePlayerJob)
exports('AddOfflinePlayerMoney', AddOfflinePlayerMoney)
exports('SendPhoneMessage', SendPhoneMessage)
exports('StartPhoneCall', StartPhoneCall)
exports('AddPhoneTweet', AddPhoneTweet)
exports('SendPhoneBankingNotification', SendPhoneBankingNotification)
exports('GetBankName', GetBankName)
exports('GetAccountBalance', GetAccountBalance)
exports('AddAccountMoney', AddAccountMoney)
exports('RemoveAccountMoney', RemoveAccountMoney)
exports('TransferAccountMoney', TransferAccountMoney)
exports('GetDispatchName', GetDispatchName)
exports('DispatchAlert', DispatchAlert)
exports('GetKeyName', GetKeyName)
exports('GiveKeys', GiveKeys)
exports('RemoveKeys', RemoveKeys)
exports('HasKeys', HasKeys)
exports('GetKeys', GetKeys)
exports('UnlockVehicle', UnlockVehicle)
exports('SetVehicleLocked', SetVehicleLocked)
exports('GetJailName', GetJailName)
exports('JailPlayer', JailPlayer)
exports('UnjailPlayer', UnjailPlayer)
exports('GetJailTime', GetJailTime)
exports('IsJailed', IsJailed)
exports('GetJailedPlayers', GetJailedPlayers)
exports('SeizeItems', SeizeItems)
exports('RemoveSentence', RemoveSentence)
exports('GetDrugsName', GetDrugsName)
exports('HasUpgrade', HasUpgrade)
exports('GetPurchasedUpgrades', GetPurchasedUpgrades)
exports('GetUpgradeConfig', GetUpgradeConfig)
exports('GetCategoryUpgrades', GetCategoryUpgrades)
exports('IsUpgradeAvailable', IsUpgradeAvailable)
exports('GetLabBonuses', GetLabBonuses)
exports('GetAllLabBonuses', GetAllLabBonuses)
exports('GetGangName', GetGangName)
exports('GetGangs', GetGangs)
exports('GetPlayerGang', GetPlayerGang)
exports('SetGang', SetGang)
exports('RemovePlayerGang', RemovePlayerGang)
