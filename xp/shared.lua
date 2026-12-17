--[[
    xp/shared.lua
    Pure level/XP-curve math for the XP module (client + server). Ported
    mechanically from pickle_xp's shared.lua (github.com/.../pickle_xp-main),
    reading Config.XP.Categories directly instead of a separate mutable
    `Categories` copy — the algorithm itself is unchanged, just traced and
    documented here rather than re-derived:

    `xpStart` is the XP threshold for level 1 (below it, level is 1). Each
    level after that multiplies the PREVIOUS level's threshold by
    (1 + xpFactor), up to `maxLevel` (the threshold stops increasing once
    maxLevel is reached) — so GetLevelXP(cat, 2) is xpStart already grown by
    one factor step, not xpStart itself.
]]

--- XP threshold for `level` in `category` (the amount of XP that level starts at).
function GetLevelXP(category, level)
    local cfg = Config.XP.Categories[category]
    if not cfg then return 0 end
    local currentLevel = 1
    local required = cfg.xpStart
    if level > 1 then
        repeat
            currentLevel = currentLevel + 1
            if cfg.maxLevel == currentLevel - 1 then break end
            required = required + (required * cfg.xpFactor)
        until currentLevel == level
    end
    return math.ceil(required)
end

--- Level reached with `xp` XP in `category`.
function GetCategoryLevel(category, xp)
    local cfg = Config.XP.Categories[category]
    if not cfg then return 0 end
    local currentLevel = 1
    local lastLevel = 1
    local required = cfg.xpStart
    if required <= xp then
        repeat
            lastLevel = currentLevel
            currentLevel = currentLevel + 1
            required = required + (required * cfg.xpFactor)
            if cfg.maxLevel == lastLevel then
                currentLevel = lastLevel
                break
            end
        until required > xp
    end
    return math.ceil(currentLevel)
end

exports('GetLevelXP', GetLevelXP)
exports('GetCategoryLevel', GetCategoryLevel)
