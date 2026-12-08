local Base = require("spells/unitEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local STONE_GAZE = "core:stoneGaze"
local TURN_TO_STONE = "new-monsters-pack.kurek-creatures.new-content-for-pavilion.pavilionpharaoh:turntostone"

function Script:stoneBonuses(unit)
    return unit:getBonuses({sourceType = ENUM.BonusSource.spellEffect}):filter(function(bonus)
        if bonus:getSource() ~= ENUM.BonusSource.spellEffect then return false end
        local spell = LIBRARY:getSpellByName(bonus:getSourceID())
        if not spell then return false end
        local id = spell:getJsonKey()
        return id == STONE_GAZE or id == TURN_TO_STONE
    end)
end

function Script:isValidTarget(mechanics, unit)
    if not unit:isValidTarget(false) then return false end
    -- Neutral spells ignore smart owner filtering. Use effective controller,
    -- as other creature/hero targeting does, and preserve neutral polarity.
    if mechanics:getRangeLevel() < 2 and
        mechanics:getBattle():getUnitController(unit) ~= mechanics:getCasterColor() then
        return false
    end
    return self:stoneBonuses(unit):size() > 0
end

function Script:apply(mechanics, server, target)
    local battle = mechanics:getBattle()
    for _, dest in ipairs(target) do
        local unit = dest.unit
        if unit and self:isValidTarget(mechanics, unit) and self:isReceptive(mechanics, unit) then
            local bonuses = self:stoneBonuses(unit)
            if bonuses:size() > 0 then
                server:removeUnitBonuses(battle, unit, bonuses)
            end
        end
    end
end
return Script
