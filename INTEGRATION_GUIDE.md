# Integration Guide — adding `rps_lib` to your own resource

This is the deeper, worked-example companion to the [README](README.md) quick-start. Read this if you're wiring `rps_lib` into a real resource and want to see the full picture: server.cfg order, the full API surface with runnable snippets, and the gotchas that bite people in practice.

## 1. Prerequisites

- `ox_lib` must be present — `rps_lib` depends on it (`dependency 'ox_lib'` in `rps_lib`'s own `fxmanifest.lua`) and won't start without it.
- One of ESX / QBCore / QBox, or nothing (`standalone` fallback works, with money/job calls returning `nil`/`false`).
- `oxmysql` if you'll use the `qb-garage` or `esx-garage` integrations (they query the DB directly).

## 2. `server.cfg` order

Load order matters — `ox_lib` and `rps_lib` must start before any resource that uses them:

```
ensure ox_lib
ensure rps_lib
ensure your_resource
```

If `your_resource` starts above `rps_lib`, `dependency 'rps_lib'` in its own `fxmanifest.lua` should force the correct order regardless — but keep the explicit `ensure` order above anyway, since it's what actually runs and is easiest to reason about when debugging startup issues.

## 3. Consuming `rps_lib` — exports

Add `dependency 'rps_lib'` to **your resource's** `fxmanifest.lua`, then call everything through `exports.rps_lib:`:

```lua
exports.rps_lib:Notify('Hello!', 'success')
local player = exports.rps_lib:GetPlayerData()
exports.rps_lib:AddMoney(source, 500, 'cash')
```

> This resource previously also supported a `shared_script '@rps_lib/init.lua'` "quick include" that copied its full source into your resource as plain globals. That relied on dynamically loading every module file via `LoadResourceFile` at runtime, which turned out to be unreliable in practice (intermittent "could not load module" failures on some setups) — every file is now declared directly in `rps_lib`'s own `fxmanifest.lua` instead, which is far more robust, but `init.lua` no longer pulls in the rest of the library when included by another resource. **Exports are the only supported way to consume `rps_lib` now.**

## 4. Full API reference

All of these are called as `exports.rps_lib:FunctionName(...)`. The `lib.table`/`lib.string`/`lib.math`/`lib.print`/`lib.awaitCallback` helpers listed in the README's "Shared helpers" section are used internally by `rps_lib`'s own modules but are **not** individually exported, so they aren't reachable from your resource. `lib.drawText3D`/`lib.drawText3DSimple` are the exception — they *are* exported, under the capitalized names `DrawText3D`/`DrawText3DSimple` (see §6a) — everything else follows the exports-only rule.

### Shared (either side)

| Function | Signature | Notes |
|---|---|---|
| `lib.table.deepcopy` | `(tbl) -> table` | Recursive copy, ignores metatables |
| `lib.table.contains` | `(tbl, value) -> bool` | Array-style search |
| `lib.table.count` | `(tbl) -> number` | Works on non-sequential tables |
| `lib.table.merge` | `(target, source) -> target` | Mutates and returns `target` |
| `lib.table.wipe` | `(tbl)` | Clears all keys in place |
| `lib.string.split` | `(str, sep?) -> table` | `sep` is literal, not a Lua pattern |
| `lib.string.trim` | `(str) -> str` | |
| `lib.string.random` | `(length?) -> str` | Alphanumeric, default length 8 |
| `lib.math.round` | `(value, decimals?) -> number` | |
| `lib.math.clamp` | `(value, min, max) -> number` | |
| `lib.math.distance` | `(a, b) -> number` | `a`/`b` = `{x=, y=, z=}` |
| `lib.print` | `(...)` | Only prints when `Config.Debug` is true |
| `GetFrameworkName` | `() -> 'esx'\|'qb'\|'qbox'\|'standalone'` | |
| `GetGarageName` | `() -> 'qb-garage'\|'qbox-garage'\|'esx-garage'\|'none'` | |
| `GetProgressBarName` | `() -> 'ox_lib'\|'none'` | |
| `GetAmbulanceJobName` | `() -> 'ak47_ambulancejob'\|'esx_ambulancejob'\|'qb-ambulancejob'\|'qbx_ambulancejob'\|'none'` | |
| `GetNotificationModuleName` | `() -> 'ox_lib'\|'codem'\|'none'` | |
| `GetInventoryName` | `() -> 'ox_inventory'\|'tgiann-inventory'\|'ak47_inventory'\|'qb-inventory'\|'ps-inventory'\|'lj-inventory'\|'none'` | |
| `GetPhoneName` | `() -> 'lb_phone'\|'qb_phone'\|'none'` | See §6g |
| `GetBankName` | `() -> 'qb-banking'\|'renewed-banking'\|'qbox'\|'none'` | See §6h |
| `GetDispatchName` | `() -> 'qb'\|'qbx'\|'esx'\|'ox'\|'ps'\|'tk'\|'none'` | See §6i |
| `GetKeyName` | `() -> 'ak47'\|'jg'\|'qbx'\|'qb'\|'none'` | See §6j |
| `GetJailName` | `() -> 'tk'\|'none'` | See §6k |
| `GetDrugsName` | `() -> 'rcore'\|'none'` | See §6l |
| `GetGangName` | `() -> 'rcore'\|'qbox'\|'qb'\|'none'` | See §6n |
| `GetJobs` | `() -> table` | Framework's shared job table, passthrough (not normalized) |
| `GetLevelXP` | `(category, level) -> number` | XP threshold for that level in that category — see §6m |
| `GetCategoryLevel` | `(category, xp) -> number` | Level reached with that much XP — see §6m |

### Client only

| Function | Signature | Notes |
|---|---|---|
| `GetPlayerData` | `() -> { source, identifier, name, job, money }` | Fields not applicable to the active framework are `nil` |
| `Notify` | `(message, type?)` | `type`: `'success'\|'error'\|'info'`, default `'info'` |
| `OpenGarage` | `(garageName)` | See §6 — behavior varies by garage integration |
| `ProgressBar` | `(options) -> bool` | Runs locally, returns `true` if completed, `false` if cancelled |
| `TriggerServerCallback` | `(name, cb, ...)` | Async style |
| `lib.awaitCallback` | `(name, ...) -> ...` | Sync-style wrapper, must run inside `CreateThread` |
| `RegisterClientCallback` | `(name, handler)` | Lets the server ask this client for data — see §7 |
| `DrawText3D` | `(coords, text, options?) -> bool` | Camera-facing 3D text; call every frame it should be visible — see §6a |
| `DrawText3DSimple` | `(coords, text, color?) -> bool` | `DrawText3D` with the background plate disabled |
| `IsPlayerDead` | `() -> bool` | Local player's dead/downed state — see §6b |
| `RevivePlayer` | `()` | Revives the local player |
| `ShowNotification` | `(options)` | Rich notification (ox_lib shape) — see §6c |
| `HasItem` | `(item, count?) -> bool` | **Not authoritative** — UI gating only, count defaults to 1 — see §6d |
| `GetItemCount` | `(item) -> number` | **Not authoritative** — UI gating only — see §6d |
| `GetTargetName` | `() -> 'ox_target'\|'tgiann-target'\|'qb-target'\|'none'` | Client-only, no server export exists — see §6e |
| `AddBoxZone` | `(name, coords, length, width, heading, options, distance?) -> id` | Canonical `options` shape documented in §6e |
| `AddEntityTarget` / `AddModelTarget` | `(entity\|models, options, distance?)` | Same canonical `options` shape |
| `RemoveZone` | `(id)` | |
| `RemoveEntityTarget` | `(entity, options?)` | |
| `OpenPhone` | `(app?)` | Opens the phone UI, optionally to a given app — see §6g |
| `PhoneNotification` | `(options)` | In-phone alert, `{ app?, title?, text?, icon?, timeout? }` — see §6g |
| `AddPhoneContact` | `(name, number)` | Adds a contact to the local player's own phone — see §6g |
| `GetPhoneNumber` | `() -> string\|nil` | Local player's own phone number — see §6g |
| `OpenBank` | `(accountType?)` | Opens the banking UI; no-op on integrations with none of their own — see §6h |
| `HasKeys` | `(plateOrNetId) -> bool` | **Not authoritative** — UI gating only — see §6j |
| `GetKeys` | `() -> table` | Local player's own key copies, shape varies by integration — see §6j |
| `JailPlayer` | `(targetId, minutes?, jailType?, cellIndex?, teleport?, notes?) -> bool` | **Not authoritative** — goes through the active integration's own client export (enforces the calling player's own permission check) — see §6k |
| `SeizeItems` | `(targetId) -> bool` | **Not authoritative**, same caveat — see §6k |
| `GetJailTime` | `(targetId?) -> number` | `targetId` omitted = the local player — see §6k |
| `StartMinigame` | `(name) -> bool` | Blocks until the minigame resolves; `true` if completed — see §6l |
| `StartMinigameAsync` | `(name, callback)` | `callback(success)` instead of blocking — see §6l |
| `IsMinigameActive` | `(name) -> bool` | |
| `CancelMinigame` | `(name) -> bool` | |
| `GetXP` | `(category) -> number` | Local read-only cache, **not authoritative** — see §6m |
| `GetLevel` | `(category) -> number` | See §6m |
| `GetXPData` | `() -> table` | `{ [category] = { label, xp, level, level_xp } }` — see §6m |
| `GetPlayerGang` | `() -> { name, label, grade = { level, name, isboss } }\|nil` | Local player's own gang, **not authoritative** — see §6n |

### Server only

| Function | Signature | Notes |
|---|---|---|
| `GetPlayerData` | `(source) -> table\|nil` | |
| `GetPlayerMetadata` | `(source, key?) -> any` | Character metadata (ESX meta / QB `PlayerData.metadata`); `key = nil` returns the whole table |
| `SetPlayerMetadata` | `(source, key, value) -> bool` | Saved with the character; standalone keeps it in memory only. Event `rps_lib:server:playerLoaded (source)` fires when a character loads |
| `GetIdentifier` | `(source) -> string\|nil` | citizenid / esx identifier / license |
| `Notify` | `(source, message, type?)` | |
| `AddMoney` / `RemoveMoney` | `(source, amount, account?)` | `account`: `'bank'\|'cash'`, default `'bank'` |
| `GetMoney` | `(source, account?) -> number\|nil` | |
| `GetPlayerVehicles` | `(identifier, cb)` | `cb({ { plate, vehicle, stored, garage? }, ... })` |
| `IsVehicleStored` | `(plate, cb)` | `cb(bool)` |
| `SetVehicleStored` | `(plate, stored, cb?)` | `cb(success)` |
| `ServerProgressBar` | `(source, options, cb?)` | Asks that client to run a bar, `cb(completed)` |
| `RegisterServerCallback` | `(name, handler)` | `handler(source, ...)` must return the result |
| `TriggerClientCallback` | `(source, name, cb, ...)` | Ask a specific client for data — see §7 |
| `IsPlayerDead` | `(source) -> bool` | That player's dead/downed state — see §6b |
| `RevivePlayer` | `(source)` | Asks that client to revive itself |
| `ShowNotification` | `(source, options)` | Rich notification (ox_lib shape) — see §6c |
| `HasItem` | `(source, item, count?) -> bool` | Count defaults to 1 — see §6d |
| `GetItemCount` | `(source, item) -> number` | See §6d |
| `AddItem` / `RemoveItem` | `(source, item, count?, metadata?)` | Count defaults to 1, metadata optional — see §6d |
| `GetInventory` | `(source) -> { { slot, name, count, metadata }, ... }` | Every item that player is carrying |
| `GetSlot` | `(source, slot) -> { slot, name, count, metadata }\|nil` | One slot of the player's own inventory |
| `SetItemMetadata` | `(source, slot, metadata) -> bool` | Replaces that item's whole metadata (ox metadata / QBCore `info`) |
| `RemoveItemFromSlot` | `(source, item, count, slot) -> bool` | Removes from that exact slot / item instance |
| `HasStashSupport` | `() -> bool` | `true` on ox_inventory / tgiann-inventory — the stash functions below only work there |
| `IsInventoryReady` | `() -> bool` | Inventory detection finished |
| `GetStashItems` | `(id) -> { { slot, name, count, metadata }, ... }` | Contents of a registered stash |
| `GetStashSlot` | `(id, slot) -> table\|nil` | One stash slot |
| `AddStashItem` / `RemoveStashItem` | `(id, item, count, metadata?, slot?)` / `(id, item, count, slot?)` | Edit a stash |
| `SetStashItemMetadata` | `(id, slot, metadata) -> bool` | Replace a stash item's metadata |
| `ForceOpenStash` | `(source, id, label?, slots?, maxWeight?) -> bool` | Open a registered stash for a player from the server |
| `RegisterSwapHook` / `RemoveHook` | `(handler) -> hookId` / `(hookId)` | `handler(payload)` before every item move, `return false` cancels |
| `ClearInventory` | `(source, keep?) -> bool` | `keep` (array of item names) only honored by `ox_inventory`/`tgiann-inventory` — see §6d |
| `CanCarryItem` | `(source, item, count?) -> bool` | Only actually validates on `ox_inventory`/`tgiann-inventory`, always `true` elsewhere — see §6d |
| `GetItemDefinition` | `(item) -> table\|nil` | Item catalog entry, or `nil` if unknown/unavailable — see §6d |
| `GetItemCatalog` | `() -> table` | Full item catalog (name -> definition), `{}` if unavailable |
| `SetPlayerJob` | `(source, jobData) -> bool` | Full custom job write (name/label/payment/type/isboss/grade) — see §6f |
| `SetJob` | `(source, jobName, grade) -> bool` | Plain name+grade assignment, no custom-field overlay — see §6f |
| `HasPermission` | `(source, permission) -> bool` | ACE check on QBCore/Qbox, admin/superadmin group on ESX — see §6f |
| `CreateUseableItem` | `(item, handler)` | Registers `handler(source, itemName, itemData?)` for using an item — `itemData = { slot, metadata }` when known — see §6f |
| `SendPhoneMessage` | `(senderNumber, receiverNumber, message)` | SMS, addressed by number not `source` — see §6g |
| `StartPhoneCall` | `(callerNumber, receiveeNumber)` | See §6g |
| `AddPhoneTweet` | `(identifier, message, image?)` | `identifier` = same shape as `GetIdentifier(source)` — see §6g |
| `SendPhoneBankingNotification` | `(identifier, title, message, amount)` | See §6g |
| `GetAccountBalance` | `(accountName) -> number` | See §6h for what `accountName` means per integration |
| `AddAccountMoney` / `RemoveAccountMoney` | `(accountName, amount, reason?) -> bool` | See §6h |
| `TransferAccountMoney` | `(fromAccount, toAccount, amount, reason?) -> bool` | See §6h |
| `DispatchAlert` | `(options) -> bool` | `options = { title?, message?, code?, coords?, jobs?, priority?, blip? }`, `blip.radius` draws a search circle on every integration — see §6i |
| `GiveKeys` / `RemoveKeys` | `(source, plate, model?) -> bool` | See §6j |
| `HasKeys` | `(source, plateOrNetId) -> bool` | `plateOrNetId`: a plate (string) or a vehicle's network id (number) — see §6j |
| `GetKeys` | `(source) -> table` | Shape varies by integration, passthrough — see §6j |
| `UnlockVehicle` | `(source, plate, model?) -> bool` | Server-side action — the player needs no key or proximity — see §6j |
| `SetVehicleLocked` | `(vehicle, locked) -> bool` | `vehicle` is a server-side entity id, not a plate — see §6j |
| `JailPlayer` | `(targetId, minutes?, jailType?, cellIndex?, teleport?, notes?) -> bool` | Authoritative, unchecked — `minutes` omitted = no end; `jailType`: `'jail'\|'lockup'` — see §6k |
| `UnjailPlayer` | `(targetId, teleport?) -> bool` | No-op if the player has no sentence |
| `GetJailTime` | `(targetId) -> number` | Minutes left, or `0` if not jailed **or** jailed with no end — see `IsJailed` |
| `IsJailed` | `(targetId) -> bool` | Cross-references the jailed-players list by identifier — see §6k |
| `GetJailedPlayers` | `(includeOffline?) -> table` | Passthrough, shape varies by integration |
| `HasUpgrade` | `(labId, upgradeKey) -> bool` | Keyed by `labId`, not `source` — see §6l |
| `GetPurchasedUpgrades` | `(labId) -> table` | Contents not normalized, passthrough |
| `GetUpgradeConfig` | `(upgradeKey) -> table\|nil, string\|nil` | Returns TWO values: config, categoryKey — see §6l |
| `GetCategoryUpgrades` | `(categoryKey) -> table` | Contents not normalized, passthrough |
| `IsUpgradeAvailable` | `(labId, upgradeKey) -> bool` | |
| `GetLabBonuses` | `(labId, bonusType, drugType?) -> number` | |
| `GetAllLabBonuses` | `(labId) -> table` | Default keys: `fasterTime`, `moreItems`, `fasterGrowth`, `lessPolice` |
| `SeizeItems` | `(targetId) -> bool` | |
| `RemoveSentence` | `(targetId, minutes) -> bool` | Shortens a timed sentence; can't shorten one with no end |
| `GetXP` | `(source, category) -> number` | See §6m |
| `GetLevel` | `(source, category) -> number` | See §6m |
| `GetXPData` | `(source) -> table` | `{ [category] = { label, xp, level, level_xp } }` — see §6m |
| `AddXP` / `RemoveXP` | `(source, category, amount) -> bool` | Clamped to the category's curve (`0` to the max-level threshold) — see §6m |
| `SetXP` | `(source, category, amount) -> bool` | Same clamp as `AddXP`/`RemoveXP` |
| `RegisterXPCategory` | `(name, label, xpStart, xpFactor, maxLevel)` | Adds a category at runtime and broadcasts it to every connected client — see §6m |
| `GetGangs` | `() -> table` | Framework's gang-definition table, passthrough; `{}` on rcore (no static definitions) — see §6n |
| `GetPlayerGang` | `(source) -> { name, label, grade = { level, name, isboss } }\|nil` | Normalized across providers — see §6n |
| `SetGang` | `(source, gangName, grade?) -> bool` | Assigns/joins a gang — see §6n |
| `RemovePlayerGang` | `(source) -> bool` | Clears/leaves the player's current gang — see §6n |

## 5. Worked example: a full resource using `rps_lib`

A small "vehicle repair" resource — client opens a garage-style menu, runs a progress bar, and the server verifies + pays out. This exercises money, garage, progress bar, and the callback bridge together.

**`your_resource/fxmanifest.lua`**
```lua
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

dependency 'rps_lib'

client_scripts { 'client.lua' }
server_scripts { 'server.lua' }
```

**`your_resource/client.lua`**
```lua
RegisterCommand('repairjob', function()
    local completed = exports.rps_lib:ProgressBar({
        duration = 8000,
        label = 'Repairing vehicle...',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
    })

    if not completed then
        exports.rps_lib:Notify('Repair cancelled.', 'error')
        return
    end

    -- Ask the server to verify + pay out (never trust the client for the reward itself)
    exports.rps_lib:TriggerServerCallback('your_resource:finishRepair', function(paid)
        if paid then
            exports.rps_lib:Notify('Repair complete, paid out.', 'success')
        else
            exports.rps_lib:Notify('Repair finished, but payout failed.', 'error')
        end
    end)
end, false)

RegisterCommand('opengarage', function()
    exports.rps_lib:OpenGarage('downtown')
end, false)
```

**`your_resource/server.lua`**
```lua
exports.rps_lib:RegisterServerCallback('your_resource:finishRepair', function(source)
    local ok = exports.rps_lib:AddMoney(source, 250, 'bank')
    return ok
end)

-- Example: server-initiated progress bar (e.g. from an admin command or a
-- scheduled event, not the player's own request)
RegisterCommand('forcerepair', function(source, args)
    local target = tonumber(args[1])
    if not target then return end

    exports.rps_lib:ServerProgressBar(target, {
        duration = 5000,
        label = 'Vehicle being serviced remotely...',
    }, function(completed)
        if completed then
            exports.rps_lib:AddMoney(target, 100, 'bank')
        end
    end)
end, true)

-- Example: server-side vehicle lookup
RegisterCommand('myvehicles', function(source)
    local identifier = exports.rps_lib:GetIdentifier(source)
    exports.rps_lib:GetPlayerVehicles(identifier, function(vehicles)
        for _, v in ipairs(vehicles) do
            print(v.plate, v.stored)
        end
    end)
end, false)
```

## 6. Garage module notes for integrators

`OpenGarage(garageName)` behavior depends entirely on which garage script is actually installed and detected — `rps_lib` doesn't ship a garage UI itself, it only bridges to one:

- On `qb-garage`, it fires the standard `qb-garages:openGarage` event, which works immediately against qb-garages and most forks.
- On `qbox-garage` and `esx-garage`, there's no universal "open menu" event across forks, so the stub just logs a reminder via `lib.print` — you're expected to either edit `integrations/garages/<name>/client.lua` inside `rps_lib` directly, or just skip `OpenGarage` and hook your own UI into whatever target/zone system you already use, and use `exports.rps_lib:GetPlayerVehicles`/`SetVehicleStored` from your own resource for the data side.

Don't assume `OpenGarage` "just works" for every setup — check `exports.rps_lib:GetGarageName()` first if you need to branch on it.

## 6a. 3D text (client) — DrawText3D/DrawText3DSimple exported, the rest is not

`lib.drawText3D`/`lib.drawText3DSimple` (see `client/3dtext.lua`) draw camera-facing world-space text and have no framework/integration dependency. Unlike the `lib.*`-namespaced helpers in the README's "Shared helpers" section, these two specifically **are** exported — call them as `exports.rps_lib:DrawText3D(coords, text, options)` / `exports.rps_lib:DrawText3DSimple(coords, text, color)` (capitalized, matching the export name, not the internal `lib.drawText3D` field name). `lib.addText3D`/`lib.removeText3D`/`lib.hasText3D` (the persistent-point API below) are **not** exported yet — ask for them to be added if you need them from another resource, or copy the approach in `client/3dtext.lua`.

`DrawText3D` is the one-shot primitive — call it every frame yourself (typically from a `CreateThread` loop gated on proximity, same pattern as everywhere else in this guide) — and it also supports:
- `bob` / `bobAmplitude` / `bobSpeed` — a gentle sine-wave float on the text's Z position, purely cosmetic, off by default.
- `marker` / `markerColor` — a small pulsing ground marker (`DrawMarker` type 1) drawn beneath the text, off by default; defaults to the text's own colour if `markerColor` isn't given.
- `fancy` / `accentColor` — opt-in "premium card" look, off by default: a breathing glow halo behind the plate, a thin accent-coloured border frame around it, and two-tone text where the first line (or the whole text, if single-line) is drawn slightly larger and tinted in `accentColor` as a "title", with any remaining lines in the normal `color` as the "subtitle". `accentColor` defaults to gold (`{255, 205, 70}`). Purely cosmetic — combines freely with `bob`/`marker`.

```lua
-- Client
local completed = exports.rps_lib:DrawText3D(vector3(123.4, 456.7, 79.5), 'Mechanic Shop\nPress ~g~E~w~ to interact', {
    marker = true,
    bob = true,
    fancy = true,
})
```

For the common case of a text label that should just always be visible near a fixed point, `lib.addText3D(id, coords, text, options)` is the "advanced" alternative (internal-only, see above): register it once (any code path, not necessarily a loop) and a single shared internal thread redraws it every frame using `lib.drawText3D` under the hood, so it gets every option above for free. That shared thread only ticks at `Wait(0)` while at least one registered point is actually being drawn (in range, not culled) — otherwise it backs off to `Wait(500)`, so registering points scattered across the map doesn't cost meaningfully more than one. `lib.removeText3D(id)` unregisters (safe to call on an id that was never registered), and `lib.hasText3D(id)` checks registration state. Calling `lib.addText3D` again with the same `id` replaces that point's coords/text/options in place.

## 6b. Ambulance job (dead/downed state + revive)

`IsPlayerDead`/`RevivePlayer` bridge to whichever ambulance/EMS job is detected (`ak47_ambulancejob`, `esx_ambulancejob`, `qb-ambulancejob`, `qbx_ambulancejob`, or the native-ped-death `none` fallback). The `esx_ambulancejob` integration was verified against an installed copy (`isDead` statebag, `esx_ambulancejob:revive` event); `qb-ambulancejob`/`qbx_ambulancejob` are **best-effort against the common convention, not verified against an installed copy** — same spirit as the garage module's DB-schema assumptions. Check `integrations/ambulancejob/<name>/*.lua` and verify against your installed job if death/revive behaves unexpectedly.

`ak47_ambulancejob` is signature-confirmed against its real docs, but with one real gap: it documents **no server-side** death/down check at all (`IsPlayerDown`/`IsPlayerDead` are client-only exports). Server `IsPlayerDead(source)` under this integration is reactive, not a live query — it listens for `ak47_ambulancejob:onPlayerDown`/`onPlayerDeath`/`onPlayerRevive` triggers and tracks state from those, so it only reflects a player's status from the moment this resource started observing those events onward (a player already down/dead beforehand won't show as such until the next relevant trigger fires for them).

```lua
-- Client: gate an action on the player being alive
if not exports.rps_lib:IsPlayerDead() then
    exports.rps_lib:ProgressBar({ duration = 3000, label = 'Bandaging wound...' })
end

-- Server: revive a player as an admin action, then notify them
RegisterCommand('revive', function(source, args)
    local target = tonumber(args[1])
    if target and exports.rps_lib:IsPlayerDead(target) then
        exports.rps_lib:RevivePlayer(target)
        exports.rps_lib:Notify(target, 'You have been revived.', 'success')
    end
end, true)
```

## 6c. Rich notifications

`ShowNotification` is a separate, optional upgrade over the plain `Notify` — it takes ox_lib's richer options shape (`title`, `description`, `type`, `duration`, `icon`, `position`, ...) and degrades automatically depending on what's detected (`ox_lib` → full shape, `codem` → `type`/`description`/`duration` via [codem-supreme-notification](https://codem.gitbook.io/codem-documentation/supreme-series/essentials/notification/usage)'s own export, `none` → plain `Notify`) so you never have to branch on `GetNotificationModuleName()` yourself:

```lua
-- Client
exports.rps_lib:ShowNotification({
    title = 'Vehicle repaired',
    description = 'Your car is ready for pickup.',
    type = 'success',
    duration = 6000,
})

-- Server — e.g. after ServerProgressBar's callback confirms completion
exports.rps_lib:ShowNotification(source, {
    title = 'Payment received',
    description = ('$%d added to your bank.'):format(250),
    type = 'success',
})
```

Only `title`/`description`/`type` survive the `codem`/`none` fallbacks (folded into a single message string, plus `duration` for `codem`) — don't rely on `icon`/`position`/etc. actually doing anything unless you know ox_lib is active (`GetNotificationModuleName() == 'ox_lib'`).

## 6d. Inventory

`HasItem`/`GetItemCount`/`AddItem`/`RemoveItem` bridge to whichever inventory is detected (`ox_inventory`, `tgiann-inventory`, `ak47_inventory`, `qb-inventory`, `ps-inventory`, `lj-inventory`, or `none`). `ox_inventory`, `tgiann-inventory` and `ak47_inventory` all have real, complete server exports for everything this module needs (including actual `CanCarryItem`/`ClearInventory`/stash support). The three QBCore-family integrations are genuinely identical under the hood — none of them replace QBCore's own `Player.Functions` item API, they only change the UI/stash layer, so `rps_lib` calls the exact same `Player.Functions.AddItem`/`RemoveItem`/`GetItemByName` regardless of which one is actually installed.

`ak47_inventory` caveats: its own docs never define the field names inside the raw item tables `GetInventory`/`GetSlot` return (only the recurring, undefined phrase "item data table") — `rps_lib` normalizes defensively across the field names every other integration here uses (`name`, `count`/`amount`, `metadata`/`info`, `slot`), not a confirmed shape. `ClearInventory`'s `keep` parameter has no effect under it — its own `ClearInventory` always wipes everything. No pre-move hook is documented on its exports pages, so `RegisterSwapHook`/`RemoveHook` simply aren't available under it (calling them returns `nil`/does nothing, the same as any integration lacking hook support).

**Client-side `HasItem`/`GetItemCount` are not authoritative** — a client can freely lie about its own state, so only use them for UI gating (show/hide a prompt, grey out a button). Always re-verify with the server-side versions before actually granting anything:

```lua
-- Client: gate a UI prompt only
if exports.rps_lib:HasItem('lockpick') then
    -- show a "pick the lock" interact prompt
end

-- Server: the actual authoritative check + consume, inside whatever
-- server callback/event handles the interact
if exports.rps_lib:HasItem(source, 'lockpick') then
    exports.rps_lib:RemoveItem(source, 'lockpick', 1)
    -- ... do the lockpicking
else
    exports.rps_lib:Notify(source, 'You need a lockpick.', 'error')
end
```

`metadata` on `AddItem`/`RemoveItem` is optional and passed straight through to whichever inventory is active — its shape isn't portable across inventories (ox_inventory's metadata table vs. QBCore's item `info` table are different shapes), so don't build metadata you expect to work unchanged if the server ever switches inventories.

`GetInventory`/`ClearInventory`/`CanCarryItem` round out the module:

```lua
-- Dump everything a player is carrying (e.g. for an admin panel or a death-drop system)
for _, item in ipairs(exports.rps_lib:GetInventory(source)) do
    print(item.name, item.count)
end

-- Check capacity before an item-giving flow bothers doing anything else
-- (only meaningful on ox_inventory/tgiann-inventory/ak47_inventory — always
-- true on the QBCore-family integrations, so treat a `false` here as UX
-- specific to those three, not something to depend on for QBCore setups)
if exports.rps_lib:CanCarryItem(source, 'heavy_crate', 1) then
    exports.rps_lib:AddItem(source, 'heavy_crate', 1)
end

-- Wipe a player's inventory on death, keeping their ID card
-- (ox_inventory/tgiann-inventory only — ak47_inventory and the QBCore-family
-- integrations still clear everything regardless of `keep`)
exports.rps_lib:ClearInventory(source, { 'id_card' })
```

## 6e. Target / third-eye — client-only

Unlike every other module in this guide, `AddBoxZone`/`AddEntityTarget`/`AddModelTarget`/`RemoveZone`/`RemoveEntityTarget`/`GetTargetName` exist **only** as client exports — there is no server-side piece to `rps_lib`'s target module at all, since there's no real "server asks a client to add a target zone" use case the way there is for progress bars or notifications.

`options` is one canonical shape regardless of which integration (`ox_target`/`tgiann-target`/`qb-target`/`none`) is active — an array of `{ name, icon, label, distance?, canInteract?(entity, distance, coords, name), onSelect?(data) }`. `ox_target` and `tgiann-target` both get this passed straight through (it matches both of their native shapes closely enough to need no translation — `tgiann-target` just needs entity handles converted to network ids internally, which `AddEntityTarget`/`RemoveEntityTarget` do transparently); `qb-target` gets each option translated into its own `icon`/`label`/`action`/`canInteract` shape internally.

```lua
-- Client only
local zoneId = exports.rps_lib:AddBoxZone('shop_counter', vector3(123.4, 456.7, 78.9), 1.5, 1.5, 0.0, {
    {
        name = 'shop_buy',
        icon = 'fas fa-shopping-cart',
        label = 'Browse shop',
        onSelect = function(data)
            TriggerEvent('myresource:openShop')
        end,
    },
}, 2.0)

-- later, e.g. when the shop resource stops
exports.rps_lib:RemoveZone(zoneId)
```

Since it's a canonical shape rather than a direct pass-through of ox_target's or qb-target's own documentation, double check `integrations/target/qb-target/client.lua` if you're targeting a qb-target fork that predates its `action`-callback support — you'd need to adjust the translation there to the older event+type style instead.

## 6f. Jobs, permissions, and useable items

`GetJobs`/`SetPlayerJob`/`SetJob`/`HasPermission`/`CreateUseableItem` round out the server API for resources (like a boss/job-management menu) that need to read the shared job table, write a player's job, gate an action behind admin/permission checks, or hook a "use item" handler — all without touching ESX/QBCore/Qbox directly:

```lua
-- Server: look up the shared job table (shape varies by framework — passthrough, not normalized)
local jobs = exports.rps_lib:GetJobs()
if jobs['police'] then print(jobs['police'].label) end

-- Server: full custom job write — applies name/grade.level via the framework's
-- own job-assignment call, then (QBCore/Qbox only) overlays the rest of the
-- table (payment/isboss/grade.name/...) the same way those frameworks' own
-- job objects already support. ESX only applies name/grade.level — see the
-- caveat in framework/esx/server.lua.
exports.rps_lib:SetPlayerJob(target, {
    name = 'police', label = 'Police', payment = 500, type = 'leo',
    isboss = true, grade = { name = 'Chief', level = 4 },
})

-- Server: plain job/grade assignment only, no custom-field overlay
exports.rps_lib:SetJob(target, 'unemployed', 0)

-- Server: gate an admin action
RegisterCommand('forcerevive', function(source, args)
    if not exports.rps_lib:HasPermission(source, 'admin') then return end
    exports.rps_lib:RevivePlayer(tonumber(args[1]))
end, true)

-- Server: hook a "use item" handler
exports.rps_lib:CreateUseableItem('lockpick', function(source, itemName)
    exports.rps_lib:Notify(source, 'You used a ' .. itemName, 'info')
end)
```

`HasPermission`'s `permission` string is checked as a real ACE permission on QBCore/Qbox (via their own `HasPermission`); ESX has no equivalent per-permission-string system, so it's ignored there and the check just falls back to admin/superadmin group membership. `CreateUseableItem`'s `handler` receives `(source, itemName, itemData)`. `itemData = { slot, metadata }` is the exact copy that was used where the framework passes it through (QBCore/Qbox always; ESX when the inventory forwards it via `ESX.UseItem` — ox_inventory does, for items with no `server.export`/`consume`), otherwise `nil` — fall back to `GetInventory(source)` (entries include `slot`) and then `GetSlot`/`SetItemMetadata`/`RemoveItemFromSlot` to work on one specific item instance.

**`CreateUseableItem` is the one function in this whole API that's safe to call at the very top level of your resource's server script** (i.e. outside any event handler, command, or thread) — which matters, because that's the conventional place every framework registers useable items. Every other framework-delegating function (`GetJobs`, `AddMoney`, `HasPermission`, ...) reads `lib.framework.impl` directly and **will error if called before `rps_lib`'s async framework detection finishes** (usually within a tick of resource start, but not guaranteed to have happened yet at your own resource's top level). `CreateUseableItem` specifically queues a too-early call and flushes it once detection completes, so it doesn't have that restriction — don't assume the same safety for the others; call those from inside a command/event/callback handler, which by definition runs well after startup.

## 6g. Phone

`lb_phone`, `qb_phone`, `none`. Unlike the other integration modules, phone actions are addressed by phone number (SMS/calls) or by identifier (tweets/banking alerts — the same shape `GetIdentifier(source)` returns, i.e. citizenid on QBCore/Qbox), not by `source`, because that's how the underlying phone resource itself addresses them.

**`lb_phone` identifier caveat:** lb-phone addresses everything by phone number — it has no concept of citizenid/license at all. So for `AddPhoneTweet`/`SendPhoneBankingNotification` specifically, when `lb_phone` is the active integration, `identifier` must actually be that player's **phone number**, not the value `GetIdentifier(source)` returns. This only matters if your resource needs to support switching between phone integrations; if you're only ever running one, just pass whatever that one expects. See `integrations/phone/lb_phone/server.lua` for the full caveat.

```lua
-- Client: open the phone, optionally to a specific app
exports.rps_lib:OpenPhone('messages')

-- Client: an in-phone alert (distinct from Notify/ShowNotification — this
-- shows inside the phone UI itself, not as a screen toast)
exports.rps_lib:PhoneNotification({ app = 'messages', title = 'New Message', text = 'Hey!', timeout = 5000 })

-- Client: contacts / own number
exports.rps_lib:AddPhoneContact('John Doe', '555-0123')
local myNumber = exports.rps_lib:GetPhoneNumber()

-- Server: SMS, calls, tweets, banking alerts
exports.rps_lib:SendPhoneMessage('555-0123', '555-0456', 'On my way')
exports.rps_lib:StartPhoneCall('555-0123', '555-0456')
exports.rps_lib:AddPhoneTweet(exports.rps_lib:GetIdentifier(source), 'Spotted a cop!', nil)
exports.rps_lib:SendPhoneBankingNotification(exports.rps_lib:GetIdentifier(source), 'Purchase', '-$500 at the pawn shop', -500)
```

`Config.Phone` picks the integration the same way `Config.Inventory`/`Config.Target` do (`'auto'` detects `qb-phone`, else falls back to `'none'`, whose calls are safe no-ops). Only `qb_phone` is implemented — if you're running a different phone resource (`lb-phone`, `qs-smartphone`, ...), ask for it to be added or copy the shape in `integrations/phone/qb_phone/`.

## 6h. Bank

`qb-banking`, `renewed-banking`, `qbox`, `none`. Accounts are addressed by a single `accountName` string, not `source` — what that string actually means depends on the active integration:

- **`qb-banking`**: `accountName` is a citizenid (personal accounts) or a job/gang name (shared accounts) — whatever qb-banking itself uses to key that account. `Config.Bank = 'auto'` picks this whenever the `qb-banking` resource is running, regardless of framework.
- **`renewed-banking`**: `accountName` is a job name, citizenid, or custom account name — same "one name, no separate account number" shape. Checked in `'auto'` mode right after `qb-banking`. Its export list (`https://renewed.dev/banking/exports`) is server-only, so `OpenBank` is a no-op here rather than an error.
- **`qbox`**: Qbox has no dedicated banking resource — "bank account" is just `qbx_core`'s own `'bank'` money type on a player, so `accountName` must be a player identifier (`source` or citizenid), **not** a job/gang name — Qbox has no shared-account concept at all. Only picked as a fallback when the detected framework is `qbox` and neither `qb-banking` nor `Renewed-Banking` is running.
- **`none`**: every call is a safe no-op/`0`/`false`.

```lua
-- Client: open the banking UI (no-op on integrations with no UI of their own, e.g. qbox)
exports.rps_lib:OpenBank('personal')

-- Server
local balance = exports.rps_lib:GetAccountBalance(citizenid)
exports.rps_lib:AddAccountMoney(citizenid, 500, 'Paycheck')
exports.rps_lib:RemoveAccountMoney(citizenid, 200, 'Rent')
exports.rps_lib:TransferAccountMoney(citizenid, 'police', 1000, 'Fine payment')
```

Explicit account creation (qb-banking's `CreatePlayerAccount`/`CreateJobAccount`/`CreateGangAccount`) is **not** exposed here — its exact export signature differs between documented versions of qb-banking, and the resource auto-creates personal/job/gang accounts on first use anyway, so wiring to the wrong signature would silently misbehave rather than error. Call the matching export on your installed copy directly if you need it.

## 6i. Dispatch

`qb` (qb-dispatch), `qbx` (y_dispatch), `esx` (native, no dependency), `ox` (origen_police), `ps` (ps-dispatch), `tk` (tk_dispatch), `none`. Server-only, one function:

```lua
-- Server
exports.rps_lib:DispatchAlert({
    title = 'Bank Robbery',
    message = 'A robbery is in progress',
    code = '10-90',
    coords = vector3(123.4, 456.7, 79.5),
    jobs = { 'police' },
    priority = 2,
})
```

`blip = { sprite?, color?, scale?, duration?, radius?, radiusAlpha? }` — `radius` (metres) adds a search-area circle and works on **every** integration: `esx` draws it natively, and for `qb`/`qbx`/`ox`/`ps`/`tk` `rps_lib` sends the circle itself (`tk` included on purpose — tk_dispatch drops its sprite blip when given a radius, so the integration never passes one) to every online player whose job name (or job type, e.g. `leo`) is in `jobs`, alongside that resource's own alert. `duration` is in seconds (default 30). Example: `blip = { radius = 120.0, radiusAlpha = 100, duration = 60 }`.

`jobs` defaults to `{ 'police' }` (`{ 'leo' }` on `ps`). `esx` has no dedicated third-party resource the way the others do, so it's a native implementation — broadcasts directly to every online player with a matching job, each client drawing its own notification + temporary blip, same philosophy as `esx-garage`. `qbx` (y_dispatch) is the one integration split across both sides: its real alert export only exists client-side, so the server resolves matching players and asks each client to fire it locally. `qb`'s `dispatchcodename` needs a matching entry in qb-dispatch's own `sv_dispatchcodes.lua` for a custom blip/sound style — without one it still fires, just without that styling. `ps`'s exact field names are inferred (its `CustomAlert` export is confirmed to exist, but its fields come from a sibling export's confirmed shape, not from reading `CustomAlert` itself) — verify against your installed copy if something doesn't land right.

## 6j. Vehicle keys

`ak47` (ak47_vehiclekeys), `jg` (jg-vehiclekeys), `qbx` (qbx_vehiclekeys), `qb` (qb-vehiclekeys), `none`.

```lua
-- Server
exports.rps_lib:GiveKeys(source, plate)
local keyed = exports.rps_lib:HasKeys(source, plate)
exports.rps_lib:UnlockVehicle(source, plate) -- no key/proximity check, server-side action
exports.rps_lib:SetVehicleLocked(vehicleServerEntity, true)

-- Client — convenience only, not authoritative (same caveat as HasItem)
local keyed = exports.rps_lib:HasKeys(plate)
```

`plateOrNetId` (on `HasKeys`) accepts either a plate (string) or a vehicle's network id (number) on `ak47`/`jg`/`qbx`; `qb` (qb-vehiclekeys) only accepts a plate. `SetVehicleLocked`'s `vehicle` is a server-side entity id, not a plate, on every integration.

**Per-integration differences:**
- **`jg`** — the fullest API; `GetKeys` returns jg-vehiclekeys' own array of key tables as-is (`keyId`, `vehicleId`, `plate`, `model`, `valid`, `expiresAt`, ...) — always check each entry's `valid` field.
- **`ak47`** (ak47_vehiclekeys) addresses everything by plate only (no model, no native network-id support — a net id passed to `HasKeys` is resolved to a plate via a currently-spawned vehicle first). `GiveKeys`/`RemoveKeys` use its *virtual* key functions, not its physical-item ones, so no inventory item is involved. No server-side lock/unlock export and no "list this player's keys" export exist at all, so `UnlockVehicle`/`SetVehicleLocked` call `SetVehicleDoorsLocked` directly (same as `qb`/`qbx` below) and `GetKeys` always returns `{}`.
- **`qbx`** (qbx_vehiclekeys — **not** qbx_core, which has no vehicle-key exports at all) and **`qb`** (qb-vehiclekeys) both lack a "list this player's keys" API, so `GetKeys` always returns `{}` under either. Neither exposes a plate-based unlock/lock export either, so `UnlockVehicle`/`SetVehicleLocked` call `SetVehicleDoorsLocked` directly for both rather than going through the third-party resource. `qbx_vehiclekeys` addresses vehicles by live entity, so a plate is resolved to a currently-spawned vehicle first — this only works for vehicles that are actually spawned/networked right now, the same limitation every entity-based key system here has.
- **`qb`** has no confirmed client-side export of its own, so `HasKeys`/`GetKeys` are no-ops (`false`/`{}`) on the client specifically for this integration.

jg-vehiclekeys is a much larger API than what's exposed here — GPS vehicle tracking, Ghost immobiliser PINs, ownership-transfer and parking-policy hooks, and keyring/lockpicking item-use handlers all exist on the real resource but aren't wired into this module. There's no second provider yet to generalize a shape against, and several of those (PIN changes, ownership transfer) carry security/consistency requirements specific to jg-vehiclekeys' own policy engine. Call `exports['jg-vehiclekeys']` directly for those; ask for them to be added here if you need a provider-agnostic wrapper.

## 6k. Jail

`tk` (tk_jail), `none`. Unlike most categories here, the client and server halves are genuinely different, not just two sides of the same data:

```lua
-- Server — authoritative, unchecked (caller's job to gate who can use it)
exports.rps_lib:JailPlayer(targetId, 20, 'lockup', 2) -- 20 minutes, lockup cell 2
exports.rps_lib:UnjailPlayer(targetId)
local minutesLeft = exports.rps_lib:GetJailTime(targetId)
local jailed = exports.rps_lib:IsJailed(targetId)

-- Client — goes through tk_jail's own client export, which enforces the
-- calling (local) player's own job/admin-group permission check and caps
-- (a time limit, a shorter notes length, a 10m proximity requirement on
-- SeizeItems) — NOT authoritative, same caveat as HasItem
exports.rps_lib:JailPlayer(targetId, 20) -- only works if the local player has a suitable job/admin group
local minutesLeft = exports.rps_lib:GetJailTime() -- targetId omitted = the local player
```

There's no client `UnjailPlayer` — tk_jail's own client unjail export does nothing (its docs say to use the server export instead), so it isn't wired up on that side at all.

`JailPlayer` calling an already-jailed player starts a new sentence with the new time (tk_jail's own behavior, both sides). `jail`/`unjail`/`seizeItems`/`removeSentence` don't document a return value at all (confirmed by reading the full page twice), so they're treated as fire-and-forget (always `true` once called) rather than assuming a success signal that was never shown. Only `getSentence`/`getJailedPlayers` have a confirmed return shape (both single-value).

`IsJailed` (server-only) exists because tk_jail itself has no equivalent — `getSentence` returns `0` for both "not jailed" and "jailed with no end time", so it can't tell those apart. `IsJailed` instead resolves `targetId` to its identifier (via `GetIdentifier`) and checks whether it appears in `GetJailedPlayers(true)` (includes offline players) — the only reliable signal tk_jail actually exposes for this. Caveat: `getJailedPlayers` appears to read from tk_jail's own storage rather than reflecting a jail call instantly, so calling `IsJailed` immediately after `JailPlayer` in the same tick may still report `false` — not confirmed against an installed copy, but worth knowing before relying on it for a same-tick check.

## 6l. Drugs

`rcore` (rcore_drugs), `none`. **This isn't a "plant/harvest/sell" module** — rcore_drugs' real public API (confirmed against its own docs) has no exports or events for planting, harvesting, processing, NPC selling, addiction/overdose, or police detection at all. What it actually exposes is a generic minigame runner (client, used by its own processing minigames) and a lab-upgrade/bonus query system (server, keyed by `labId`):

```lua
-- Client — runs one of rcore_drugs' own configured minigames by name
local completed = exports.rps_lib:StartMinigame('meth_reaction_tank')

-- or non-blocking:
exports.rps_lib:StartMinigameAsync('weed_packaging', function(success)
    -- ...
end)

-- Server — keyed by labId, not source
local hasUpgrade = exports.rps_lib:HasUpgrade(labId, 'fasterTime')
local bonus = exports.rps_lib:GetLabBonuses(labId, 'fasterTime', 'meth')
local config, categoryKey = exports.rps_lib:GetUpgradeConfig('someUpgradeKey')
```

`GetUpgradeConfig` returns **two** values (`config`, `categoryKey`), confirmed via rcore_drugs' own two-variable usage example — capture both, not just the first. The internal fields of `GetPurchasedUpgrades`/`GetCategoryUpgrades`'s returned tables and `GetUpgradeConfig`'s config table aren't documented by rcore_drugs itself, so they're passed through as-is. `GetAllLabBonuses`'s default keys (`fasterTime`, `moreItems`, `fasterGrowth`, `lessPolice`) are from rcore_drugs' own example — other keys may exist and aren't documented either way.

rcore_drugs also fires `rcore_drugs:api:client:onDealSuccess(selectedDrugs, totalPrice)` and `rcore_drugs:api:server:onDealSuccess(playerId, selectedDrugs, totalPrice)` when a deal completes. These are plain FiveM events, not exports — there's no cross-provider variance to abstract over with only one provider, so just `RegisterNetEvent`/`AddEventHandler` them directly instead of going through `rps_lib`.

## 6m. XP

A generic, config-driven XP/leveling system — not an integration with any third-party resource (there's no `GetXPName`/provider to detect). Ported from the standalone `pickle_xp` resource and rebuilt on `rps_lib`'s own `GetPlayerMetadata`/`SetPlayerMetadata` instead of its original oxmysql table, so it persists with the character on ESX/QBCore/Qbox and is session-only on standalone (same caveat as every other metadata-backed feature — see §9).

Categories are defined in `configs/config_xp.lua` -> `Config.XP.Categories`:

```lua
Config.XP.Categories = {
    ['firefighter'] = { label = 'Firefighter', xpStart = 1000, xpFactor = 0.2, maxLevel = 10 },
}
```

```lua
-- Server
exports.rps_lib:AddXP(source, 'firefighter', 100)
exports.rps_lib:RemoveXP(source, 'firefighter', 50)
exports.rps_lib:SetXP(source, 'firefighter', 1000)
local level = exports.rps_lib:GetLevel(source, 'firefighter')
local data = exports.rps_lib:GetXPData(source) -- { firefighter = { label, xp, level, level_xp }, ... }

-- Register a category at runtime instead of editing config_xp.lua
exports.rps_lib:RegisterXPCategory('mining', 'Mining', 500, 0.3, 15)

-- Client — local cache only, NOT authoritative (same caveat as HasItem/GetItemCount, §6d)
local level = exports.rps_lib:GetLevel('firefighter')

-- Shared (either side) — pure curve math, no player involved
local threshold = exports.rps_lib:GetLevelXP('firefighter', 2)
```

**The curve, traced exactly (not re-derived from the README's simplified description):** `xpStart` is the XP threshold for level 1 — below it, level is 1. Each level after that multiplies the *previous* level's threshold by `(1 + xpFactor)`, up to `maxLevel` (the threshold stops increasing once `maxLevel` is reached). This means `GetLevelXP(category, 2)` is `xpStart` already grown by one factor step, **not** `xpStart` itself — a quirk of the original algorithm, carried over as-is rather than "fixed" into something that doesn't match what was actually ported.

**`level_xp`** (in `GetXPData`'s per-category table) is the threshold for the **current** level, not the next one — the same quirk shows up here. The built-in `/xpdisplay` menu (ox_lib context menu, `Config.XP.MenuCommand`) caps the displayed XP to `level_xp` purely so its progress percentage never shows over 100%, not because that's "XP needed for next level."

**Client sync:** the client's `GetXP`/`GetLevel`/`GetXPData` read a local cache kept in sync by the server over three events — `rps_lib:client:xpCategories` (category table), `rps_lib:client:xpInit` (the player's full XP data), `rps_lib:client:xpUpdate` (one category after a change) — pushed automatically on `rps_lib:server:playerLoaded` (ESX/QBCore/Qbox) and once more on resource start via `rps_lib:server:xpInit` (the standalone fallback, since there's no `playerLoaded` event there). You don't need to listen to any of these yourself — they only exist to keep the client-side cache current.

A real bug from the original `pickle_xp` source was **not** carried over: its server-side `GetPlayerXPData(source, name)` called `GetPlayerXP(k)` without `source` inside the per-category loop (it passed the category key where `source` belonged, so every category read the same, wrong player's XP). `GetXPData` here calls `GetXP(source, name)` correctly for each category.

## 6n. Gang

Hybrid detection like §6h (Bank): `rcore_gangs` is a specific resource (dynamic, player-created organizations — leader, members, named rank, balance, vehicles, garage/storage points), checked first regardless of framework. qb-core and qbx_core each have their own NATIVE gang system (a static `Shared.Gangs`-style definition table assigned to a player like a job — nothing like rcore_gangs' real orgs), so those are only picked as framework-based fallbacks. `Config.Gang` in `config.lua` controls it (`'auto'` / `'rcore'` / `'qbox'` / `'qb'` / `'none'`).

All three providers' signatures were confirmed against real sources before wrapping: qb-core's own installed `server/player.lua` (`Player:SetGang(gang, grade)`, `PlayerData.gang = { name, label, grade = { name, level, isboss } }` — `isboss` nested **inside** `grade`), qbx_core's real docs (`exports/server`, `exports/shared`, `types/player`, `events/client`+`events/server` — `PlayerGang` type is `{ name, label, isboss, grade = { name, level } }`, note `isboss` is **top-level** here, not nested — the two frameworks' shapes genuinely differ), and rcore_gangs' real docs (`api/api-client`, `api/api-server`).

```lua
-- Server
local gangs = exports.rps_lib:GetGangs() -- framework's gang-definition table, passthrough ({} on rcore)
local gang = exports.rps_lib:GetPlayerGang(source) -- { name, label, grade = { level, name, isboss } } | nil
exports.rps_lib:SetGang(source, 'ballas', 2) -- grade is optional
exports.rps_lib:RemovePlayerGang(source)

-- Client — local read-only cache, NOT authoritative (same caveat as HasItem/GetItemCount, §6d)
local myGang = exports.rps_lib:GetPlayerGang()
```

**Normalization across providers:** qb/qbox both return a numeric `grade.level` from their static gang-definition tables. rcore_gangs has no numeric rank index documented anywhere — ranks are strings defined in its own `Config.GangRanks` — so `grade.level` is always `nil` when rcore_gangs is active; read `grade.name` instead. `grade.isboss` on rcore means "privileged rank" (its documented `access` flag), not specifically "is the gang leader" (that's the separate `superaccess` flag, not exposed here).

`SetGang`/`RemovePlayerGang` on rcore_gangs are a best-effort mapping onto a genuinely different concept: rcore_gangs has no "assign to a predefined gang type" idea the way qb/qbox do, so `gangName` is treated as an *existing* rcore gang's tag/name, `SetGang` calls its `AddMember` (+ `SetMemberRank` if `grade` is given), and `RemovePlayerGang` resolves the player's current gang first, then calls `LeaveGang`.

**Deliberately NOT wrapped:** rcore_gangs' deeper organization-management surface — `CreateGang`/`DeleteGang`/`KickMember`/`SetMemberLeader`/`AddCheckpoint`/`RemoveCheckpoint`/`AddVehicle`/`RemoveVehicle`/`AddBalance`/`RemoveBalance`, and its `rcore_gangs:server:increase_loyalty`/`decrease_loyalty` events. None of qb/qbox has an equivalent (gangs there aren't player-created), so there's no cross-provider shape to normalize — call `exports['rcore_gangs']:...` directly from your own resource for these.

## 7. The callback bridge, explained

`rps_lib` includes a lightweight promise-style callback system (same shape as ox_lib's callbacks) so you don't need to hand-roll `TriggerServerEvent`/`RegisterNetEvent` pairs for simple request/response patterns:

- **Client asks server for something:** `RegisterServerCallback` (server) + `TriggerServerCallback` (client). `lib.awaitCallback` is the sync-style wrapper `rps_lib` uses internally around the same mechanism, but it isn't exported, so from another resource you always use the async callback style shown in §5.
- **Server asks a specific client for something:** `RegisterClientCallback` (client) + `TriggerClientCallback` (server).

Both directions are independent — you can use one without the other. IDs are generated per-call and aren't reused, so concurrent in-flight callbacks with the same name are safe.

## 8. Debugging

- Set `Config.Debug = true` in `rps_lib`'s own `config.lua` to see `lib.print(...)` output (framework detection details, missing-callback warnings, etc.) — this is a resource-wide setting, not per-consumer.
- Regardless of `Config.Debug`, `rps_lib` always prints a boxed banner on startup showing which framework, garage, progress-bar, ambulance-job, notification, inventory, and target module got selected — check this first if something isn't behaving as expected. This only prints in `rps_lib`'s own console output, not your consuming resource's. The target banner only prints client-side, since target detection never runs server-side.
- Force a framework at runtime without editing `config.lua`: `setr rps_lib:forceFramework "qb"` (or `"esx"`, `"qbox"`, `"standalone"`, `"auto"`).

## 9. Gotchas

- Money/job helpers silently return `nil`/`false` on `standalone` — always check the return value if you support servers without a framework.
- `lib.awaitCallback` and the persistent-point 3D text API (`lib.addText3D`/`lib.removeText3D`/`lib.hasText3D`) are used internally by `rps_lib` but aren't in the exports list — see §6a and §7 for what that means for you. (`DrawText3D`/`DrawText3DSimple` *are* exported — see §6a.)
- If you're editing `rps_lib`'s own source (not just consuming it): don't reassign `lib.table`, `lib.string`, `lib.math`, or `lib.print` anywhere that runs in the same script context as `ox_lib` — both populate a global literally named `lib`, and these four fields exist on both. See the main README's "Notes" section for the full explanation of load order and why `rps_lib`'s own versions win. This doesn't affect your consuming resource, which has its own separate `lib` global (if it uses one at all).

## 10. Extending `rps_lib` itself

If you need a new framework, garage script, or progress bar library supported, that's a change to `rps_lib` itself, not to your consuming resource — see the "To add support for..." sections at the bottom of the main [README](README.md).
