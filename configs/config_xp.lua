--[[
    configs/config_xp.lua
    Config for the rps_lib XP module: a generic, config-driven XP/leveling
    system usable by any number of other resources via
    exports.rps_lib:AddXP/RemoveXP/SetXP/GetXP/GetLevel/GetXPData (server)
    and GetXP/GetLevel/GetXPData (client, local read-only cache) — see
    INTEGRATION_GUIDE.md §6m. Ported from the standalone `pickle_xp` resource
    (github.com/.../pickle_xp-main) and rebuilt on rps_lib's own framework
    abstraction (GetPlayerMetadata/SetPlayerMetadata) instead of its original
    oxmysql + per-framework bridge — no extra database table or oxmysql
    dependency is introduced.
]]

Config = Config or {}

Config.XP = {
    Enabled = true,

    NotifyXP = true,            -- show a notification on AddXP/RemoveXP
    MenuCommand = 'xpdisplay',  -- client command that opens the XP ox_lib menu; '' / false disables it

    -- Each category's XP curve:
    --   label    - display name
    --   xpStart  - XP threshold for level 1 (below it, level is 1)
    --   xpFactor - growth rate applied to the previous level's threshold (0.2 = +20% each level)
    --   maxLevel - level cap (the threshold stops increasing once maxLevel is reached)
    Categories = {
        -- ['firefighter'] = { label = 'Firefighter', xpStart = 1000, xpFactor = 0.2, maxLevel = 10 },
    },
}
