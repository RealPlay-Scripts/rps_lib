# Changelog

All notable changes to `rps_lib` are documented here.

## v3.3.0 — XP module & gang integration

### Added

- **New XP/leveling module** (`xp/shared.lua`, `xp/server.lua`, `xp/client.lua`, `configs/config_xp.lua`), ported from the standalone `pickle_xp` resource and rebuilt on `rps_lib`'s own framework abstraction instead of its original oxmysql + per-framework bridge — persistence goes through the existing `GetPlayerMetadata`/`SetPlayerMetadata` (saved with the character on ESX/QBCore/Qbox, in-memory only on standalone), so no new database table or oxmysql dependency was introduced.
- Config-driven categories (`Config.XP.Categories`, each with `label`/`xpStart`/`xpFactor`/`maxLevel`) plus `RegisterXPCategory` to add one at runtime from another resource.
- Server: `AddXP`/`RemoveXP`/`SetXP`/`GetXP`/`GetLevel`/`GetXPData` (all `source`-first). Client: `GetXP`/`GetLevel`/`GetXPData` (local read-only cache, synced from the server — **not authoritative**, same caveat as `HasItem`/`GetItemCount`) plus an ox_lib context menu on `Config.XP.MenuCommand` (default `/xpdisplay`). Shared: `GetLevelXP`/`GetCategoryLevel` (pure curve math, usable from either side).
- Fixed a real bug from the original source during the port: its `GetPlayerXPData(source, name)` called `GetPlayerXP(k)` without `source` inside the per-category loop (passed the category key where `source` belonged) — `GetXPData` here correctly calls `GetXP(source, name)`.
- See `INTEGRATION_GUIDE.md` §6m for full usage, the event names used to sync the client cache, and the `level_xp` = "threshold for the CURRENT level, not the next one" caveat carried over from the original curve math.
- **New gang integration module** (`integrations/gang/`), supporting `rcore_gangs` (checked first, same hybrid-detection pattern as `integrations/bank/`), plus qb-core's and qbx_core's own native gang systems as framework-based fallbacks. Signatures confirmed against rcore_gangs' real docs (api-client/api-server) and qbx_core's (exports/shared, exports/server, types/player, events/client+server) — not guessed.
- `GetGangName`/`GetGangs`/`GetPlayerGang`/`SetGang`/`RemovePlayerGang` (server), `GetPlayerGang` (client, local-cache read). rcore_gangs' gang object (dynamic, player-created organizations — members/rank/balance/vehicles/garage+storage points) is normalized down to the same `{ name, label, grade = { level, name, isboss } }` shape qb/qbox use for their static gang-definition tables — rcore's rank is a name string, not a numeric level, so `grade.level` is left `nil` there rather than guessed at.
- rcore_gangs' deeper organization-management surface (create/disband gang, kick/promote members, balance, vehicles, checkpoints) is intentionally NOT wrapped — call `exports['rcore_gangs']:...` directly for those; see `integrations/gang/rcore/server.lua`.
- `Config.Gang` in `config.lua` (`'auto'` / `'rcore'` / `'qbox'` / `'qb'` / `'none'`). See `INTEGRATION_GUIDE.md` §6n.

## v3.2.10 — performance & update check

### Added
- **Update check.** On start the server console tells you when a newer version is out (`rps_version.lua`, compares the fxmanifest `version`). It stays quiet when the check service can't be reached. Delete the file to turn it off.

### Performance
- **`GetPlayerData()` (ESX client) is cached for up to 1 second** and cleared on every ESX player-data, job, money, load and logout event. Every rps resource that calls it each frame (3D text, `canInteract` checks) gets cheaper.
- **`DrawText3D`** caches split text lines (up to 256 entries) and reuses one table for line heights, so it allocates less memory per frame.

## v3.2.9 — item tooltip metadata

### Added

- **`DisplayItemMetadata(item, fields)`** (client) — shows item metadata values in that item's tooltip, `fields = { metadataKey = "Label", ... }`. Implemented for `tgiann-inventory` via its documented client export `DisplayItemMetadata(itemName, table<key, label>)` (same as its `/invadmin` > Item info, without editing `data/metadata.json`); returns `false` on inventories without tooltip metadata. Safe to call at resource start: calls made before inventory detection finishes are queued and run once it has.

### Changed

- `tgiann-inventory` metadata warnings no longer only say "set `hasMetadata = true` in items.lua": current tgiann versions (`/invadmin`, `data/items.json`) keep metadata on every item, so the message now points at the item missing from `/invadmin` first and mentions `hasMetadata` for older `items/items.lua` versions.

## v3.2.8 — tgiann-inventory verified against real docs

### Changed

- Audited every `tgiann-inventory` export this module calls (player + stash operations, metadata, swap hook) against its real documentation (`tgiann.gitbook.io/tgiann/scripts/tgiann-inventory`) — all signatures and shapes already matched, including the swap hook's `fromSlot` (full item-data table) vs `toSlot` (plain destination-cell number), and the camelCase `maxWeight` (server) vs lowercase `maxweight` (client) split. No functional changes — only removed the stale "not verified against an installed copy" comment on the stash section.

## v3.2.7 — ak47_vehiclekeys support

### Added

- **`ak47_vehiclekeys` vehicle-key integration** (multi-framework, same author as ak47_inventory/ak47_ambulancejob), alongside jg-vehiclekeys/qbx_vehiclekeys/qb-vehiclekeys. `Config.Key` now also accepts `'ak47'`; `'auto'` checks for it first (same priority as the other multi-framework providers). Signatures confirmed against its real documented API (`docs.menanak47.com/multi-framework/ak47_vehiclekeys/exports/{client,server}`).
- `GiveKeys`/`RemoveKeys` use ak47_vehiclekeys' **virtual** key functions (`GiveVirtualKey`/`RemoveVirtualKey`), not its physical-item ones (`GiveKey`/`RemoveKey`) — the physical variant hands over an actual key item, which this interface has no item/slot concept for. Neither virtual function documents a return value, so both are fire-and-forget. `HasKeys` (client and server) uses its documented `HasKey(plate)` export, a plain boolean.
- ak47_vehiclekeys addresses everything by **plate only** — no model parameter, no network-id variant. `model` is accepted on `GiveKeys`/`RemoveKeys`/`UnlockVehicle` for signature parity with the other providers but unused; `HasKeys`' `plateOrNetId` resolves a network id to a plate via a currently-spawned vehicle first (same resolve-to-entity pattern already used for qbx_vehiclekeys).
- No server-side lock/unlock export exists at all for this resource (`ToggleLock`/`LockVehicle`/`UnlockVehicle` are client-only) — `UnlockVehicle`/`SetVehicleLocked` fall back to the `SetVehicleDoorsLocked` native directly, same approach already used for qb-/qbx_vehiclekeys where no server-side lock export exists either. No "list this player's keys" export exists either — `GetKeys` is always `{}`.

## v3.2.6 — ak47_ambulancejob false-negative fix

### Fixed

- Client `IsPlayerDead()` under `ak47_ambulancejob` was reporting `false` for a player confirmed incapacitated in-game (reproduced live: ak47_ambulancejob's own INCAPACITATED screen was showing, yet the check still said not dead). The docs state `IsPlayerDown(id)`/`IsPlayerDead(id)`'s `id` is optional and defaults to the local player — that default wasn't reliable against the installed copy. Now passes `GetPlayerServerId(PlayerId())` explicitly instead of omitting it, and wraps each export call in `pcall` (failing safe to "not dead" plus a one-time console warning, rather than silently erroring out) in case the export throws for any other reason.

## v3.2.5 — ak47_ambulancejob support

### Added

- **`ak47_ambulancejob` ambulance/EMS job integration** (multi-framework, same author as ak47_inventory), alongside esx_ambulancejob/qb-ambulancejob/qbx_ambulancejob. `Config.Ambulance` now also accepts `'ak47_ambulancejob'`; `'auto'` checks for it first (via `GetResourceState`, same priority approach as the multi-framework inventories) before falling back to the framework-based pick for esx/qb/qbox. Signatures confirmed against its real documented API (`docs.menanak47.com/multi-framework/ak47_ambulancejob/{triggers,exports}`).
- Client `IsPlayerDead()` uses ak47_ambulancejob's own documented exports — `IsPlayerDown()` (incapacitated, not yet dead) and `IsPlayerDead()` (fully dead/bled out), both checked for parity with qb-ambulancejob's isdead/inlaststand distinction. `RevivePlayer()` fires its documented `ak47_ambulancejob:revive` client event.
- Server `IsPlayerDead(source)` has no documented equivalent — ak47_ambulancejob exposes no server-side death/down export or statebag at all (`IsPlayerDown`/`IsPlayerDead` are client-only exports, which can't be called from server code in FiveM regardless). Rather than guess a query that doesn't exist, this listens for the resource's own documented triggers (`ak47_ambulancejob:onPlayerDown`/`onPlayerDeath`/`onPlayerRevive`, fired via `TriggerServerEvent` so the player's `source` is available implicitly) and tracks state itself — best-effort: a player already dead/down before this resource started tracking won't be reflected until the next relevant trigger fires for them. Server `RevivePlayer(source)` tells that client to self-revive via `TriggerClientEvent('ak47_ambulancejob:revive', source)`, the same technique the esx/qb providers use for their own revive events.

## v3.2.4 — ak47_inventory registry key fix

### Fixed

- **`ak47_inventory` was never actually wired up.** Its `client.lua`/`server.lua` registered themselves under `lib.inventories.ak47`, but `integrations/inventory/init.lua` looks providers up by the full resource name (`lib.inventories[lib.inventory.name]`, where `lib.inventory.name` is `'ak47_inventory'`) — every other provider (`ox_inventory`, `tgiann-inventory`, `qb-inventory`, `ps-inventory`, `lj-inventory`) registers under that full name, so this one silently missed the lookup and fell back to the `none` no-op provider. The console banner still printed `Inventory : ak47_inventory` (that label comes from `lib.inventory.name`, set independently of the registry lookup), masking the fact that every actual call — `HasItem`, `AddItem`, `GetInventory`, stash functions, all of it — was hitting no-ops instead of `ak47_inventory`. Fixed by registering under `lib.inventories.ak47_inventory` to match.

## v3.2.3 — ak47_inventory support

### Added

- **`ak47_inventory` inventory integration** (multi-framework), alongside ox_inventory/tgiann-inventory/qb-inventory/ps-inventory/lj-inventory. Supports the full inventory interface — `HasItem`/`GetItemCount`/`AddItem`/`RemoveItem`, `GetInventory`/`GetSlot`/`SetItemMetadata`/`RemoveItemFromSlot`, `ClearInventory`, `CanCarryItem`, `GetItemDefinition`/`GetItemCatalog`, and stash contents (`RegisterStash`/`OpenStash`/`GetStashItems`/`GetStashSlot`/`AddStashItem`/`RemoveStashItem`/`SetStashItemMetadata`/`ForceOpenStash`). `Config.Inventory` now also accepts `'ak47_inventory'`, checked in `'auto'` alongside the other multi-framework inventories. Signatures confirmed against its real documented client/server API (`docs.menanak47.com/multi-framework/ak47_inventory/exports/{client,server}`).
- No `RegisterSwapHook`/`RemoveHook` under this integration — no pre-move/swap hook is documented anywhere on ak47_inventory's exports pages, so rather than fake one, those two are left undefined; the shared dispatch layer already treats a missing hook function as "unsupported" and returns a safe fallback. `ClearInventory`'s `keep` parameter is also unsupported here — ak47_inventory's own `ClearInventory` always wipes everything. Field names inside the raw item tables `GetInventory`/`GetSlot` return are never documented by ak47_inventory itself (only the phrase "item data table", never defined) — normalized defensively across the field names every other inventory integration in this library already uses, flagged clearly in the code as best-effort rather than confirmed.
- Fixed `fxmanifest.lua`'s `server_exports` metadata list, which was missing several functions that were already correctly registered via real `exports()` calls in `server/server.lua` (`GetSlot`, `SetItemMetadata`, `RemoveItemFromSlot`, `IsInventoryReady`, `HasStashSupport`, `GetStashItems`, `GetStashSlot`, `AddStashItem`, `RemoveStashItem`, `SetStashItemMetadata`, `ForceOpenStash`, `RegisterSwapHook`, `RemoveHook`) — a documentation gap only, not a functional bug (that list is informational metadata, not what actually registers an export).

## v3.2.2 — inventory upgrades, vehicle keys, jail, drugs modules, drug use tracking

### Added

- **Slot-level inventory access** — `GetSlot(source, slot)` → `{ slot, name, count, metadata }` or `nil`. `SetItemMetadata(source, slot, metadata)` → `bool` — replaces the whole metadata table of the item in that slot (ox metadata / tgiann metadata / QBCore item `info`; QBCore-family writes `PlayerData.items[slot].info` and saves via `Player.Functions.SetInventory`). `RemoveItemFromSlot(source, item, count, slot)` → `bool` — takes from one specific slot/item instance, unlike `RemoveItem`. `GetInventory` entries now include `slot` (additive). `CreateUseableItem` handlers get a third argument `itemData = { slot, metadata }` where the framework provides it (QBCore/Qbox always; ESX when the inventory forwards it through `ESX.UseItem`, which ox_inventory does for items with no `server.export`/`consume`) — `nil` otherwise, existing two-argument handlers unaffected.
  - Fixed (tgiann-inventory): `GetSlot` now uses tgiann's documented `GetItemBySlot(src, slot)`; `GetInventory`/`GetSlot` read `info` first (tgiann's primary field, `metadata` is only an ox-compat copy) and fall back to the `GetPlayerItems` table key when an entry has no `slot`. `SetItemMetadata` re-reads after `UpdateItemMetadata` and reports `false` (with a one-time warning) when tgiann didn't actually keep the data — happens for items without `hasMetadata = true` under `config.checkItemHasMetadata`. ESX `CreateUseableItem`'s `itemData.metadata` also falls back to `info`.
  - Notes: ox_inventory and the ESX path were checked against installed copies; tgiann-inventory's `SetItemMetadata`/`RemoveItemFromSlot` and the qb/ps/lj `Player.Functions` paths are best-effort, not verified live.

- **Stash contents + move hooks** — `GetStashItems(id)`, `GetStashSlot(id, slot)`, `AddStashItem(id, item, count, metadata, slot)`, `RemoveStashItem(id, item, count, slot)`, `SetStashItemMetadata(id, slot, metadata)`, `ForceOpenStash(source, id, label, slots, maxWeight)` — read/edit a registered stash from a script and open it for a player from the server. `HasStashSupport()`/`IsInventoryReady()`. `RegisterSwapHook(handler)` → hook id, `RemoveHook(id)` — `handler(payload)` runs before every item move and can `return false` to cancel; payload normalized across inventories (`source, action, count, fromInventory, toInventory, fromType, toType, fromSlot = { slot, name, count, metadata }, toSlot`). Implemented for **ox_inventory** (checked against the installed copy) and **tgiann-inventory** (its documented `GetSecondaryInventoryItems`, `Add/RemoveItemFromSecondInventory`, `GetSlot`/`SetMetadata` with a stash name, `ForceOpenInventory`, `RegisterHook('swapItems')` — not verified against an installed copy). qb/ps/lj have no script access to stash contents: `HasStashSupport()` is `false`, functions return `{}`/`nil`/`false`.

- **Player metadata + loaded event** — `GetPlayerMetadata(source, key?)` → value (or the whole table when `key` is `nil`), `SetPlayerMetadata(source, key, value)` → `bool` (ESX `xPlayer.getMeta/setMeta`, QBCore `PlayerData.metadata`/`Functions.SetMetaData`, Qbox `PlayerData.metadata`/`exports.qbx_core:SetMetadata`, standalone in-memory only). Server `GetPlayerData` now also returns `sex` (ESX `sex`, QB/Qbox `charinfo.gender`), `nationality` (QB/Qbox), `height` (ESX) — additive. New server event `rps_lib:server:playerLoaded(source)` (`esx:playerLoaded`/`QBCore:Server:PlayerLoaded` under the hood; not fired on standalone).

- **Vehicle key module** — `jg` (jg-vehiclekeys), `qbx` (qbx_vehiclekeys), `qb` (qb-vehiclekeys), `none`. `GetKeyName`. Server: `GiveKeys`, `RemoveKeys`, `HasKeys`, `GetKeys`, `UnlockVehicle`, `SetVehicleLocked`. Client: `HasKeys`, `GetKeys` (convenience checks only — not authoritative, same caveat as `HasItem`). `Config.Key` picks the integration (`'auto'`/`'jg'`/`'qbx'`/`'qb'`/`'none'`), same convention as `Config.Phone`/`Config.Bank`. Signatures confirmed against each resource's real documented/source-read API — jg-vehiclekeys' docs (`docs.jgscripts.com/vehicle-keys/api`), qbx_vehiclekeys' docs (`docs.qbox.re/resources/qbx_vehiclekeys` — **not** qbx_core, which has no key-related exports at all despite jg-vehiclekeys' own docs mentioning "Qbox's server GiveKeys"), and qb-vehiclekeys' real source (`github.com/qbcore-fivem/qb-vehiclekeys`). Its richer features (GPS tracking, Ghost immobiliser PINs, ownership-transfer/parking-policy hooks, keyrings/lockpicking item-use handlers — all jg-vehiclekeys-only) are deliberately not exposed here — no cross-provider equivalent exists, so they're left to calling `exports['jg-vehiclekeys']` directly.
  - `qbx`/`qb` address vehicles by live entity (`qbx_vehiclekeys`) or plate only (`qb-vehiclekeys`), unlike jg-vehiclekeys' plate-or-netid flexibility — both resolve a plate to a currently-spawned vehicle themselves where the real resource needs an entity, which only works for vehicles that are actually spawned/networked right now. Neither resource exposes a "list this player's keys" API, so `GetKeys` is always `{}` under `qb`/`qbx`. Neither has a plate-based unlock/lock export of its own either, so `UnlockVehicle`/`SetVehicleLocked` call `SetVehicleDoorsLocked` directly under both rather than going through either resource.
  - Fixed: `GiveKeys`/`RemoveKeys`/`UnlockVehicle` read `result.success` from jg-vehiclekeys' own single-table return value (`{ success, code, data }`), not `exports[...] == true` — the latter always evaluates false against a table, so those three would have silently always reported failure regardless of the real outcome. `HasKeys`/`GetKeys` were unaffected — jg-vehiclekeys documents those two as returning a plain boolean/array, not a wrapped table.

- **Jail module** — `tk` (tk_jail), `none`. `GetJailName` (shared). Server (authoritative, unchecked — caller's job to gate who can use it, same as `HasPermission`/`CreateUseableItem`): `JailPlayer`, `UnjailPlayer`, `GetJailTime`, `IsJailed`, `GetJailedPlayers`, `SeizeItems`, `RemoveSentence`. Client (goes through tk_jail's own client exports, which enforce the calling player's own job/admin-group permission check and caps instead — not authoritative): `JailPlayer`, `SeizeItems`, `GetJailTime`. No client `UnjailPlayer` — tk_jail's own client unjail export does nothing. `Config.Jail` picks the integration (`'auto'`/`'tk'`/`'none'`). Signatures confirmed against tk_jail's real documented client/server API, cross-checked twice against the full page content. Only `getSentence`/`getJailedPlayers` document a return value at all (both single-value) — `jail`/`unjail`/`seizeItems`/`removeSentence` aren't documented as returning anything, so those are fire-and-forget rather than assuming a success signal that was never shown.
  - `IsJailed` has no equivalent export on tk_jail — its own `getSentence` returns `0` for both "not jailed" and "jailed with no end time", so it can't tell those apart. Implemented instead by cross-referencing `getJailedPlayers` by identifier — caveat: that list may not reflect a jail call from the same tick, since it appears to read from tk_jail's own storage.

- **Drugs module** — `rcore` (rcore_drugs), `none`. `GetDrugsName` (shared). rcore_drugs' real public API isn't a "plant/harvest/sell" surface at all — it has no exports or events for planting, harvesting, processing, NPC selling, addiction/overdose, or police detection. What it actually exposes: a generic minigame runner (client) used by its own processing minigames — `StartMinigame`, `StartMinigameAsync`, `IsMinigameActive`, `CancelMinigame` — and a lab-upgrade/bonus query system (server, keyed by `labId`, not `source`) — `HasUpgrade`, `GetPurchasedUpgrades`, `GetUpgradeConfig` (returns **two** values: `config`, `categoryKey` — confirmed via rcore_drugs' own two-variable usage example), `GetCategoryUpgrades`, `IsUpgradeAvailable`, `GetLabBonuses`, `GetAllLabBonuses`. `Config.Drugs` picks the integration (`'auto'`/`'rcore'`/`'none'`). Its `rcore_drugs:api:client:onDealSuccess`/`rcore_drugs:api:server:onDealSuccess` events are plain FiveM events, not exports, so they aren't wrapped — `RegisterNetEvent`/`AddEventHandler` them directly if needed.

- **Drug use tracking** — independent of the drugs module above; not tied to any specific drug script, so any number of them can report uses through one shared system. Server: `MarkDrugUse(src, drug, hours?, origin?)` → `bool`, `GetActiveDrugs(src)` → `{ [drug] = secondsLeft }`, `IsOnDrug(src, drug)` → `bool`, `ClearDrugUse(src, drug?)`, `GetDrugForItem(itemName)`, `RegisterDrugEvent(def)` — registers a net event from a drug script (server- or client-side) that this system listens for and translates into a `MarkDrugUse` call. Client: `ReportDrugUse(drug, hours?, origin?)`. Configured by the new `Config.DrugUse` in `configs/config_drugs.lua`: `Events` (net events to listen for, with field paths to pull a drug/source out of their arguments), `Presets` (pre-built event defs per known drug-script resource, only wired up if that resource is actually running), and `Items` (item name → drug type map — auto-hooked into `ox_inventory`'s `usingItem` hook when present, so items are detected on use with no edits to the drug script itself). Fires `rps_lib:drugs:used(src, drug, hours, origin)`/`rps_lib:drugs:cleared(src, drug)` server events for anything else (e.g. applying player effects) to react to.

### Changed

- `config.lua` moved to `configs/config.lua` (settings unchanged, just relocated) alongside the new `configs/config_drugs.lua`. `escrow_ignore` updated to `configs/*.lua` to match.

## v3.2.1 — dispatch refinements: verified tk_dispatch, search-radius support

### Added

- **`blip.radius` search-area circle** on `DispatchAlert`'s `blip` option — works on every dispatch integration, not just the ones that draw it themselves. `esx` draws it natively (its own client already renders the alert); for every other integration, `DispatchAlert` now broadcasts `rps_lib:dispatch:radius` to each online player whose job (or job type, e.g. `ps-dispatch`'s `'leo'`) matches, and their client draws the circle via a new shared `lib.dispatch.drawRadius` helper — so `qb`/`qbx`/`ox`/`ps`/`tk` all get it without needing their own per-integration radius code. `radiusAlpha` and `duration` (seconds, default 30) are configurable; see `integrations/dispatch/init.lua`'s `lib.dispatch.NATIVE_RADIUS` table for which integrations draw it themselves.

### Fixed

- `integrations/dispatch/tk/server.lua` (`tk` → tk_dispatch) was rebuilt against tk_dispatch's actual documented export shape (`https://tk-scripts.gitbook.io/docs/tk_dispatch/exports/server`) and its real built-in alerts — several fields in the original best-effort version were wrong in ways that silently hid the sprite blip rather than erroring: `color` (not `colour`), `blip.display` is a numeric display id (not a boolean, now omitted), `priority` is a string (`'Priority 1'`...) not a number, `removeTime` is in milliseconds. Also confirmed tk_dispatch drops its sprite blip entirely when given a `radius`, so this integration deliberately never passes one — `rps_lib` draws the search-area circle itself instead (see the `blip.radius` feature above).
- `esx` dispatch's client-side notification call is now `pcall`-wrapped, so a failing/misconfigured notification integration can no longer prevent the incident blip itself from being drawn.

### Added

- **Dispatch module** — `qb` (qb-dispatch), `qbx` (y_dispatch), `esx` (native broadcast, no dependency — same philosophy as `esx-garage`), `ox` (origen_police), `ps` (ps-dispatch), `tk` (tk_dispatch), `none`. `GetDispatchName`, `DispatchAlert(options)` — `options = { title?, message?, code?, coords?, jobs?, priority?, blip? }`. `Config.Dispatch` picks the integration: `'auto'` checks each real resource (qb-dispatch, y_dispatch, origen_police, ps-dispatch, tk_dispatch) in that order, falls back to the native `esx` implementation if that's the detected framework, else `none`.
- `qb`/`ox`/`ps`/`tk` call their resource's real server-side alert API directly. `qbx` (y_dispatch) is the exception — its generic alert export is client-only, so the server resolves which online players hold a matching job and asks each client to fire it locally (see `integrations/dispatch/qbx/`), including a defensive `sound` table to avoid a real crash in that resource's own code when it's omitted.
- `ps` (ps-dispatch)'s field mapping is best-effort — its `CustomAlert` export is confirmed to exist, but its exact field names are inferred from the sibling `SendTargetedAlert` export's confirmed shape and its own tutorial examples, not read directly from source. `qb` (qb-dispatch)'s `dispatchcodename` needs a matching entry in its own `sv_dispatchcodes.lua` for a custom blip/sound style — without one it still fires but with no custom blip.

## v3.1.3 — production bug fixes

### Fixed

- `tgiann-inventory`'s own `GetItemCount`/`HasItem`/`AddItem`/`RemoveItem`/`CanCarryItem`/`Items` exports throw (not return false/0/nil) when given an item name that isn't registered in its own `items.lua` catalog — a real failure hit in production (a consumer resource referencing an item it forgot to add there), not a hypothetical one. Every one of `integrations/inventory/tgiann-inventory/server.lua`'s calls into those exports is now wrapped in `pcall`, so a bad/unregistered item name fails safe and logs a clear message instead of throwing back through `rps_lib` and crashing whichever resource called it.
- `GetPlayerData` could throw `attempt to index a nil value (field 'charinfo')` on QBCore/Qbox (client and server) — `PlayerData.charinfo`/`PlayerData.job.grade` can still be unset for a moment right after connect, before the framework finishes loading that player's actual character data. All four implementations (`framework/qb/client.lua`, `framework/qb/server.lua`, `framework/qbox/client.lua`, `framework/qbox/server.lua`) now guard against that window instead of assuming it's always populated.

## v3.1.2 — phone module, bank module, 3D text centering fix

### Added

- **Phone module** — `lb_phone`, `qb_phone`, `none`. `GetPhoneName`. Client: `OpenPhone`, `PhoneNotification`, `AddPhoneContact`, `GetPhoneNumber`. Server: `SendPhoneMessage`, `StartPhoneCall`, `AddPhoneTweet`, `SendPhoneBankingNotification` — addressed by phone number (SMS/calls) or identifier (tweets/banking alerts), matching how the underlying phone resource addresses those actions itself, not by `source` like the rest of this library. `Config.Phone` picks the integration (`'auto'` checks `lb-phone` before `qb-phone`, else `'lb_phone'`/`'qb_phone'`/`'none'`), same convention as `Config.Inventory`/`Config.Target`. Signatures confirmed against each resource's real docs — `docs.lbscripts.com` for lb-phone (its own `exports.lua` files are precompiled; cross-checked against real call sites in the installed copy where possible, e.g. `ToggleOpen(true/false)` as an explicit open/close) and qbcore.net for qb-phone.
- **Bank module** — `qb-banking`, `renewed-banking`, `qbox`, `none`. `GetBankName`. Client: `OpenBank`. Server: `GetAccountBalance`, `AddAccountMoney`, `RemoveAccountMoney`, `TransferAccountMoney` — addressed by `accountName`, not `source` (a citizenid or job/gang name on `qb-banking`/`renewed-banking`; a player identifier only on `qbox`, which has no job/gang account concept — see the caveat in `integrations/bank/qbox/server.lua`). `Config.Bank` picks the integration: `'auto'` prefers `qb-banking`, then `renewed-banking`, else falls back to `qbox` if that's the detected framework, else `none`. `renewed-banking` targets `getAccountMoney`/`addAccountMoney`/`removeAccountMoney` (confirmed against `renewed.dev/banking/exports`); `OpenBank` is a no-op under it since that resource's documented export list is server-only. Account creation (`CreatePlayerAccount`/`CreateJobAccount`/`CreateGangAccount`) is deliberately not exposed — qb-banking auto-creates accounts on first use, and its documented creation export signature varies between versions of that resource; call it directly on your installed copy if you need it explicitly.

### Fixed/Caveats

- `lib.drawText3D` only centered the first line of multi-line text — every line after it silently fell back to left-aligned. `SetTextFont`/`SetTextProportional`/`SetTextCentre`/outline were only being set once before the line-drawing loop, but the game resets that formatting state after every `EndTextCommandDisplayText` call, so it only applied to the first `EndTextCommandDisplayText` in the loop. They're now re-applied for every line, right before its own `EndTextCommandDisplayText`.
- lb-phone addresses everything by phone number, with no concept of citizenid/license — so for `AddPhoneTweet`/`SendPhoneBankingNotification`, `identifier` means that player's phone number under `lb_phone`, not the value `GetIdentifier(source)` returns like it does under `qb_phone`. Documented in `integrations/phone/lb_phone/server.lua` and INTEGRATION_GUIDE.md §6g.

## v3.1.0 — advanced 3D text

### Added

- `lib.drawText3D` gained two new opt-in options: `bob`/`bobAmplitude`/`bobSpeed` (a gentle sine-wave float on the text's Z position) and `marker`/`markerColor` (a small pulsing ground marker drawn beneath the text). Both default to off — existing calls are unaffected.
- `lib.addText3D(id, coords, text, options)` / `lib.removeText3D(id)` / `lib.hasText3D(id)` — a persistent alternative to calling `lib.drawText3D` in your own `CreateThread` loop every frame. Register a point once and a single shared internal thread redraws it from then on, using `lib.drawText3D` itself under the hood (so it gets every option, including the new `bob`/`marker`, for free). That shared thread only runs at `Wait(0)` while at least one registered point is actually being drawn (in range, not culled) and backs off to `Wait(500)` otherwise, so idle points cost almost nothing. Calling `lib.addText3D` again with the same `id` replaces that point in place.
- `DrawText3D`/`DrawText3DSimple` added to `fxmanifest.lua`'s client exports, so `lib.drawText3D`/`lib.drawText3DSimple` are now reachable from other resources via `exports.rps_lib:DrawText3D(...)`/`exports.rps_lib:DrawText3DSimple(...)` (capitalized, matching the export name) — previously internal-only.
- `lib.drawText3D` gained a `fancy` / `accentColor` opt-in "premium card" style: a breathing glow halo behind the plate, a thin accent-coloured border frame, and two-tone title/subtitle text (first line drawn larger in `accentColor`, defaulting to gold). Off by default — existing calls are unaffected — and stacks with `bob`/`marker`.

### Fixed

- `DrawText3D`/`DrawText3DSimple` being listed in `fxmanifest.lua`'s `exports` block didn't actually register them — that block is just a name list, not the registration itself. `client/3dtext.lua` now has the matching `exports('DrawText3D', ...)`/`exports('DrawText3DSimple', ...)` calls, so `exports.rps_lib:DrawText3D(...)` from another resource no longer fails with "No such export."

## v3.0.0 — the rewrite

### Breaking changes

- **Removed the `@rps_lib/init.lua` "quick include."** The old architecture dynamically loaded every module file at runtime via `LoadResourceFile` + `load()`, the same trick ox_lib uses — but it turned out to be unreliable in practice (intermittent "could not load module" failures on some setups). Every file is now declared directly in `fxmanifest.lua`'s `shared_scripts`/`client_scripts`/`server_scripts`, which is far more robust. **Exports (`exports.rps_lib:FunctionName(...)`) are now the only supported way to consume this resource** — `init.lua` no longer pulls the rest of the library into another resource's environment as plain globals.
- `init.lua` is no longer the resource's loader — it's reduced to the one thing that still has to run first: pre-seeding this resource's own `lib.*` registries so they don't collide with ox_lib's lazy-loading metatable (see below).

### Added

- `dependency 'ox_lib'` + `@ox_lib/init.lua` inclusion, sharing the `lib` global with ox_lib itself. This surfaced a real bug (ox_lib's metatable poisoning any of this resource's own registries on first read) which is fixed with a documented `rawset` pre-seed in `init.lua`.
- **Garage module** — `qb-garage`, `qbox-garage`, `esx-garage`, `none`. `GetGarageName`, `OpenGarage`, `GetPlayerVehicles`, `IsVehicleStored`, `SetVehicleStored`.
- **Progress bar module** — `ox_lib`, `none`. `GetProgressBarName`, `ProgressBar` (client), `ServerProgressBar` (server-initiated).
- **3D text** (client-only) — `lib.drawText3D` / `lib.drawText3DSimple`, distance-faded camera-facing world text with an outline and background plate.
- **Ambulance job module** — `esx_ambulancejob`, `qb-ambulancejob`, `qbx_ambulancejob`, `none`. `GetAmbulanceJobName`, `IsPlayerDead`, `RevivePlayer`.
- **Rich notifications module** — `ox_lib`, `codem-supreme-notification`, `none`. `GetNotificationModuleName`, `ShowNotification` — a richer, optional upgrade over the plain `Notify`.
- **Inventory module** — `ox_inventory`, `tgiann-inventory`, `qb-inventory`, `ps-inventory` (Project Sloth), `lj-inventory`, `none`. `GetInventoryName`, `HasItem`, `GetItemCount`, `AddItem`, `RemoveItem`, `GetInventory`, `ClearInventory`, `CanCarryItem`, `GetItemDefinition`, `GetItemCatalog`.
- **Target module** (client-only) — `ox_target`, `tgiann-target`, `qb-target`, `none`. `GetTargetName`, `AddBoxZone`, `AddEntityTarget`, `AddModelTarget`, `RemoveZone`, `RemoveEntityTarget`, with one canonical options shape across every integration.
- **Framework layer additions** — `GetJobs`, `SetPlayerJob`, `SetJob`, `HasPermission`, `CreateUseableItem`.
- **Offline / bulk player queries** (DB-backed, work regardless of online status) — `GetOfflinePlayer`, `GetEmployeesByJob`, `GetAllCharacters`, `SetOfflinePlayerJob`, `AddOfflinePlayerMoney`.
- `INTEGRATION_GUIDE.md` — full API reference tables and worked examples for resources consuming `rps_lib`.

### Fixed

- `CreateUseableItem` no longer errors when called at the very top level of a resource's server script (the conventional place to register useable items) before framework detection finishes — a too-early call is now queued and flushed automatically instead of hitting a nil `lib.framework.impl`.
- The server and client callback dispatchers (`RegisterServerCallback`/`TriggerServerCallback`, `RegisterClientCallback`/`TriggerClientCallback`) now isolate a misbehaving registered handler with `pcall` and print a clear diagnostic, instead of letting one buggy consumer crash the shared event handler for every other resource using it.
- Notification auto-detection now checks `codem-supreme-notification` *before* `ox_lib`. `ox_lib` is a hard dependency of this resource for unrelated reasons (always installed), so checking it first meant a server that installed `codem-supreme-notification` specifically for notifications would never actually get it.
- `esx_ambulancejob`'s `IsPlayerDead` now reads the `isDead` statebag (confirmed against an installed copy of the job) — it previously read a `dead` statebag that this job never actually sets.

## v1.0.0 — initial release

Framework-agnostic core: auto-detects ESX / QBCore / QBox / standalone. `GetFrameworkName`, `GetPlayerData`, `Notify`, `AddMoney`/`RemoveMoney`/`GetMoney`, `GetIdentifier`, plus the client↔server callback bridge (`RegisterServerCallback`/`TriggerServerCallback`, `RegisterClientCallback`/`TriggerClientCallback`) and the `lib.table`/`lib.string`/`lib.math`/`lib.print` shared helpers. Consumed via the `@rps_lib/init.lua` quick-include or classic `exports.rps_lib:` calls.
