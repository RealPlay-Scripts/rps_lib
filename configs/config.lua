
--[[
    configs/config.lua
    Central configuration for the lib resource. Edit these values directly —
    no convars required, no fxmanifest changes needed.
]]

Config = {}

--- Which framework module to use.
---   'auto'       - auto-detect ESX / QBCore / QBox / standalone at startup (recommended)
---   'esx'        - force framework/esx
---   'qb'         - force framework/qb (QBCore)
---   'qbox'       - force framework/qbox
---   'standalone' - force framework/standalone (no framework)
Config.Framework = 'auto'

--- Which garage integration to use.
---   'auto'        - pick automatically based on the detected framework (recommended)
---   'qb-garage'   - force integrations/garages/qb-garage (player_vehicles table)
---   'qbox-garage' - force integrations/garages/qbox-garage (qbx_vehicles/qbx_garages exports)
---   'esx-garage'  - force integrations/garages/esx-garage (owned_vehicles table)
---   'none'        - no garage integration
Config.Garage = 'auto'

--- Which progress bar integration to use.
---   'auto'   - auto-detect ox_lib, else none (recommended)
---   'ox_lib' - force integrations/progressbar/ox_lib (requires ox_lib)
---   'none'   - no progress bar; calls resolve instantly with no UI
Config.ProgressBar = 'auto'

--- Which ambulance/EMS job integration to use.
---   'auto'               - pick automatically — checks for ak47_ambulancejob
---                          first, else based on the detected framework (recommended)
---   'ak47_ambulancejob'  - force integrations/ambulancejob/ak47_ambulancejob
---   'esx_ambulancejob'   - force integrations/ambulancejob/esx_ambulancejob
---   'qb-ambulancejob'    - force integrations/ambulancejob/qb-ambulancejob
---   'qbx_ambulancejob'   - force integrations/ambulancejob/qbx_ambulancejob
---   'none'               - no ambulance job integration
Config.Ambulance = 'auto'

--- Which rich-notification integration to use (separate from the plain,
--- always-available Notify/Notify(source, ...)).
---   'auto'   - auto-detect codem-supreme-notification, then ox_lib, else none (recommended)
---   'ox_lib' - force integrations/notifications/ox_lib (requires ox_lib)
---   'codem'  - force integrations/notifications/codem (requires codem-supreme-notification)
---   'none'   - falls back to the plain framework Notify
Config.Notifications = 'auto'

--- Which inventory integration to use.
---   'auto'             - auto-detect ox_inventory, tgiann-inventory, ak47_inventory, qb-inventory, ps-inventory, lj-inventory, else none (recommended)
---   'ox_inventory'     - force integrations/inventory/ox_inventory
---   'tgiann-inventory' - force integrations/inventory/tgiann-inventory
---   'ak47_inventory'   - force integrations/inventory/ak47_inventory
---   'qb-inventory'     - force integrations/inventory/qb-inventory
---   'ps-inventory'     - force integrations/inventory/ps-inventory (Project Sloth)
---   'lj-inventory'     - force integrations/inventory/lj-inventory
---   'none'             - no inventory integration
Config.Inventory = 'auto'

--- Which targeting ("third-eye") integration to use. Client-only.
---   'auto'           - auto-detect ox_target, then tgiann-target, then qb-target, else none (recommended)
---   'ox_target'      - force integrations/target/ox_target
---   'tgiann-target'  - force integrations/target/tgiann-target
---   'qb-target'      - force integrations/target/qb-target
---   'none'           - no targeting integration
Config.Target = 'auto'

--- Which phone integration to use.
---   'auto'     - auto-detect lb-phone, then qb-phone, else none (recommended)
---   'lb_phone' - force integrations/phone/lb_phone
---   'qb_phone' - force integrations/phone/qb_phone
---   'none'     - no phone integration
Config.Phone = 'auto'

--- Which bank integration to use.
---   'auto'             - auto-detect qb-banking, then Renewed-Banking, else qbox
---                        (if that's the detected framework), else none (recommended)
---   'qb-banking'       - force integrations/bank/qb-banking (named personal/job/gang accounts)
---   'renewed-banking'  - force integrations/bank/renewed-banking (named personal/job/custom accounts)
---   'qbox'             - force integrations/bank/qbox (qbx_core's own 'bank' money type — per-player only)
---   'none'             - no bank integration
Config.Bank = 'auto'

--- Which gang integration to use. rcore_gangs is a dynamic, player-created
--- organization system (leader/members/rank/balance/vehicles/garage+storage
--- points) — nothing like it exists on qb-core/qbx_core, whose own native
--- gang systems are just a static Shared.Gangs-style definition table
--- assigned to a player like a job. See INTEGRATION_GUIDE.md §6n.
---   'auto'  - auto-detect rcore_gangs, else qb/qbox (whichever is the
---             detected framework), else none (recommended)
---   'rcore' - force integrations/gang/rcore (rcore_gangs)
---   'qbox'  - force integrations/gang/qbox (qbx_core native gangs)
---   'qb'    - force integrations/gang/qb   (qb-core native gangs)
---   'none'  - no gang integration
Config.Gang = 'auto'

--- Which dispatch integration to use.
---   'auto' - auto-detect qb-dispatch, y_dispatch (Qbox), origen_police, ps-dispatch,
---            then tk_dispatch, else esx (native broadcast, if that's the detected
---            framework), else none (recommended)
---   'qb'   - force integrations/dispatch/qb   (qb-dispatch)
---   'qbx'  - force integrations/dispatch/qbx  (y_dispatch)
---   'esx'  - force integrations/dispatch/esx  (native broadcast, no dependency)
---   'ox'   - force integrations/dispatch/ox   (origen_police)
---   'ps'   - force integrations/dispatch/ps   (ps-dispatch)
---   'tk'   - force integrations/dispatch/tk   (tk_dispatch)
---   'none' - no dispatch integration
Config.Dispatch = 'tk'

--- Which vehicle-key integration to use.
---   'auto' - auto-detect ak47_vehiclekeys, jg-vehiclekeys, qbx_vehiclekeys, then qb-vehiclekeys, else none (recommended)
---   'ak47' - force integrations/key/ak47 (ak47_vehiclekeys — multi-framework)
---   'jg'   - force integrations/key/jg  (jg-vehiclekeys)
---   'qbx'  - force integrations/key/qbx (qbx_vehiclekeys — Qbox's own, NOT qbx_core)
---   'qb'   - force integrations/key/qb  (qb-vehiclekeys — QBCore community resource)
---   'none' - no vehicle-key integration
Config.Key = 'auto'

--- Which jail integration to use.
---   'auto' - auto-detect tk_jail, else none (recommended)
---   'tk'   - force integrations/jail/tk (tk_jail)
---   'none' - no jail integration
--- The server functions (JailPlayer/UnjailPlayer/GetJailTime/IsJailed/
--- GetJailedPlayers/SeizeItems/RemoveSentence) are the authoritative,
--- unchecked path. The client functions (JailPlayer/SeizeItems/GetJailTime)
--- go through tk_jail's own client exports instead, which enforce the
--- calling player's own permission check — see INTEGRATION_GUIDE.md §6k.
Config.Jail = 'auto'

--- Which drugs integration to use. rcore_drugs' real API is a generic
--- minigame runner (client) + a lab-upgrade/bonus query system (server),
--- not a "plant/harvest/sell" surface — see INTEGRATION_GUIDE.md §6l.
---   'auto'  - auto-detect rcore_drugs, else none (recommended)
---   'rcore' - force integrations/drugs/rcore (rcore_drugs)
---   'none'  - no drugs integration
Config.Drugs = 'auto'

--- Drug USE tracking (drug tests, multi drug script) is configured in
--- configs/config_drugs.lua -> Config.DrugUse (same folder)

--- Generic XP/leveling system (config-driven categories, any number of
--- consuming resources) is configured in configs/config_xp.lua -> Config.XP
--- (same folder)

--- Print debug info to console (detected framework, missing callbacks, etc.)
Config.Debug = true
