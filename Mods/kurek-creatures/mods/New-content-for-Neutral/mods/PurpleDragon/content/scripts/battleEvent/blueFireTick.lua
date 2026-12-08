local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local SOURCE = "new-monsters-pack.kurek-creatures.new-content-for-neutral.purpledragon:bluefire"
local TIMER = "new-monsters-pack.kurek-creatures.new-content-for-neutral.purpledragon:blueFireTick"
local DAMAGE = "new-monsters-pack.kurek-creatures.new-content-for-neutral.purpledragon:bluefiredamageeffect"

-- N_TURNS is decremented before onRoundStart. The spell installs a timer of 3;
-- the two subsequent starts observe 2 and 1. Remove only this spell's bonuses
-- on the second tick. Reapplication uses the ordinary non-cumulative timed effect.
function Script:onRoundStart(server, battle, unit, other, payload)
    if not unit:isAlive() then return end
    local effects = unit:getBonuses({}):filter(function(b)
        return b:getSource() == ENUM.BonusSource.spellEffect and b:getSourceID() == SOURCE
    end)
    local timer = nil
    for i = 1, effects:size() do
        local b = effects:getBonus(i)
        -- The pinned engine can expose an empty type name for this trigger.
        if b:getSubtype() == TIMER then
            timer = b
            break
        end
    end
    if not timer then return end
    local remaining = timer:getTurnsRemain()
    if remaining ~= 1 and remaining ~= 2 then return end
    local spell = LIBRARY:getSpellByName(DAMAGE)
    if not spell then return end
    local value = timer:getVal()
    -- Remove before damage: a lethal final tick must not retain the healing block.
    if remaining == 1 then
        server:removeUnitBonuses(battle, unit, effects)
    end
    -- Passive cast keeps native fire resistance, animations and battle log.
    -- Explicit effectValue is independent of the victim's stack size/spell power.
    server:castSpell(battle, unit, spell, {unit}, value)
end
return Script
